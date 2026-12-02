//+------------------------------------------------------------------+
//|  Bidirectional.mqh — Bidirectional Recurrent Wrappers            |
//|  ForgeAI Deep Learning Framework v0.7.0                          |
//|                                                                  |
//|  CBidirectionalLSTM / CBidirectionalGRU envuelven dos capas      |
//|  recurrentes identicas: una recorre la secuencia en orden        |
//|  temporal (forward) y la otra en orden inverso (backward).       |
//|  No se duplica la matematica de puertas ni el BPTT: cada         |
//|  direccion reutiliza CLSTMLayer / CGRULayer tal cual, y el       |
//|  envoltorio solo se encarga de invertir la secuencia de entrada, |
//|  reordenar la salida a orden temporal y sumar los gradientes de  |
//|  la entrada de ambas direcciones.                                |
//+------------------------------------------------------------------+
#ifndef FORGEAI_BIDIRECTIONAL_MQH
#define FORGEAI_BIDIRECTIONAL_MQH
#include "BaseLayer.mqh"
#include "LSTMLayer.mqh"
#include "GRULayer.mqh"
#include "../core/Initializers.mqh"

//+------------------------------------------------------------------+
//| Base comun: contenedor de las dos direcciones                     |
//+------------------------------------------------------------------+
class CBidirectionalBase : public CBaseLayer {
protected:
   CBaseLayer *m_fwd;      // direccion forward (propiedad del objeto)
   CBaseLayer *m_bwd;      // direccion backward (propiedad del objeto)
   string      m_tag;      // "bilstm" / "bigru" para la firma de guardado

   int  m_units;           // H por direccion
   int  m_timesteps;       // T
   int  m_features;        // F por paso
   int  m_inputSize;       // T * F
   bool m_returnSeq;       // devolver secuencia (T, 2H) o ultimo estado (2H)

   bool m_warnedShape;

   // Devuelve la entrada invertida en el eje temporal:
   // rev[t*F+j] = in[(T-1-t)*F+j]
   void ReverseSequence(const vector &in_data, vector &rev) const {
      int F = m_features;
      int T = m_timesteps;
      rev.Init((ulong)m_inputSize);
      for(int t = 0; t < T; t++) {
         int src = (T - 1 - t) * F;
         int dst = t * F;
         for(int j = 0; j < F; j++) rev[dst + j] = in_data[src + j];
      }
   }

   CBidirectionalBase(string name, int units, int timesteps, int features,
                      bool returnSequences, string tag)
      : CBaseLayer(name), m_fwd(NULL), m_bwd(NULL), m_tag(tag),
        m_units((units > 0) ? units : 1), m_timesteps(timesteps),
        m_features(features), m_inputSize(0),
        m_returnSeq(returnSequences), m_warnedShape(false) {}

public:
   virtual ~CBidirectionalBase() {
      if(m_fwd != NULL && CheckPointer(m_fwd) == POINTER_DYNAMIC) { delete m_fwd; m_fwd = NULL; }
      if(m_bwd != NULL && CheckPointer(m_bwd) == POINTER_DYNAMIC) { delete m_bwd; m_bwd = NULL; }
   }

   virtual void Build(int inputSize) {
      m_inputSize = (inputSize > 0) ? inputSize : 1;
      if(m_features <= 0) m_features = 1;
      if(m_timesteps <= 0) m_timesteps = m_inputSize / m_features;
      if(m_timesteps <= 0) m_timesteps = 1;
      m_features = m_inputSize / m_timesteps;
      if(m_features <= 0) m_features = 1;

      if(m_fwd != NULL) m_fwd.Build(m_inputSize);
      if(m_bwd != NULL) m_bwd.Build(m_inputSize);

      m_warnedShape = false;
      m_built = true;
   }

   virtual string Signature() const {
      return StringFormat("%s:bidir:%d:%d:%d:%d", m_tag, m_units, m_timesteps, m_features,
                          m_returnSeq ? 1 : 0);
   }

   virtual void Forward(const vector &in_data, vector &out_data, bool training=false) {
      if(m_fwd == NULL || m_bwd == NULL || !m_built || (int)in_data.Size() != m_inputSize) {
         if(!m_warnedShape) {
            PrintFormat("[ForgeAI] %s: entrada de %d valores, se esperaban %d. Salida a cero.",
                        m_name, (int)in_data.Size(), m_inputSize);
            m_warnedShape = true;
         }
         out_data.Init((ulong)OutputSize());
         out_data.Fill(0.0);
         return;
      }

      int H = m_units;
      int F = m_features;
      int T = m_timesteps;

      vector rev;
      ReverseSequence(in_data, rev);

      vector out_f, out_b;
      m_fwd.Forward(in_data, out_f, training);
      m_bwd.Forward(rev, out_b, training);

      if(m_returnSeq) {
         // (T, 2H): [forward_t | backward_t] en orden temporal original
         out_data.Init((ulong)(T * 2 * H));
         for(int t = 0; t < T; t++) {
            int bsrc = (T - 1 - t) * H;
            for(int k = 0; k < H; k++) {
               out_data[t * 2 * H + k]     = out_f[t * H + k];
               out_data[t * 2 * H + H + k] = out_b[bsrc + k];
            }
         }
      } else {
         // Ultimo estado forward + ultimo estado de la direccion inversa
         // (que corresponde al primer paso de la secuencia original)
         out_data.Init((ulong)(2 * H));
         for(int k = 0; k < H; k++) {
            out_data[k]     = out_f[k];
            out_data[H + k] = out_b[k];
         }
      }
   }

   virtual void Backward(const vector &in_data, const vector &grad_out, vector &grad_in) {
      grad_in.Init((ulong)m_inputSize);
      grad_in.Fill(0.0);
      if(m_fwd == NULL || m_bwd == NULL || !m_built) return;

      int H = m_units;
      int F = m_features;
      int T = m_timesteps;

      vector grad_f, grad_b;
      if(m_returnSeq) {
         grad_f.Init((ulong)(T * H));
         grad_b.Init((ulong)(T * H));
         for(int t = 0; t < T; t++) {
            int bdst = (T - 1 - t) * H;
            for(int k = 0; k < H; k++) {
               grad_f[t * H + k] = grad_out[t * 2 * H + k];
               grad_b[bdst + k]  = grad_out[t * 2 * H + H + k];
            }
         }
      } else {
         grad_f.Init((ulong)H);
         grad_b.Init((ulong)H);
         for(int k = 0; k < H; k++) {
            grad_f[k] = grad_out[k];
            grad_b[k] = grad_out[H + k];
         }
      }

      vector rev;
      ReverseSequence(in_data, rev);

      vector gin_f, gin_b_rev;
      m_fwd.Backward(in_data, grad_f, gin_f);
      m_bwd.Backward(rev, grad_b, gin_b_rev);

      // Ambas direcciones consumen la misma entrada: los gradientes se suman.
      for(int t = 0; t < T; t++) {
         int bsrc = (T - 1 - t) * F;
         int bdst = t * F;
         for(int j = 0; j < F; j++)
            grad_in[bdst + j] = gin_f[bdst + j] + gin_b_rev[bsrc + j];
      }
   }

   virtual void UpdateWeights(CBaseOptimizer *opt) {
      if(!m_trainable || opt == NULL) return;
      if(m_fwd != NULL) m_fwd.UpdateWeights(opt);
      if(m_bwd != NULL) m_bwd.UpdateWeights(opt);
   }

   virtual void ZeroGrad() {
      if(m_fwd != NULL) m_fwd.ZeroGrad();
      if(m_bwd != NULL) m_bwd.ZeroGrad();
   }

   virtual int OutputSize() const {
      return m_returnSeq ? (m_timesteps * 2 * m_units) : (2 * m_units);
   }
   virtual int InputSize() const { return m_inputSize; }

   virtual void SaveWeights(int fh) const {
      if(m_fwd != NULL) m_fwd.SaveWeights(fh);
      if(m_bwd != NULL) m_bwd.SaveWeights(fh);
   }

   virtual bool LoadWeights(int fh) {
      if(!m_built || m_fwd == NULL || m_bwd == NULL) return false;
      if(!m_fwd.LoadWeights(fh)) return false;
      return m_bwd.LoadWeights(fh);
   }

   virtual void SaveState(int fh) const {
      if(m_fwd != NULL) m_fwd.SaveState(fh);
      if(m_bwd != NULL) m_bwd.SaveState(fh);
   }

   virtual bool LoadState(int fh) {
      if(!m_built || m_fwd == NULL || m_bwd == NULL) return false;
      if(!m_fwd.LoadState(fh)) return false;
      return m_bwd.LoadState(fh);
   }

   //--- Accesos de solo lectura para auditoria / inspeccion
   int  Units()      const { return m_units; }
   int  Timesteps()  const { return m_timesteps; }
   int  Features()   const { return m_features; }
   bool ReturnSeq()  const { return m_returnSeq; }
   CBaseLayer *ForwardLayer()  const { return m_fwd; }
   CBaseLayer *BackwardLayer() const { return m_bwd; }
};

//+------------------------------------------------------------------+
//| LSTM bidireccional                                               |
//+------------------------------------------------------------------+
class CBidirectionalLSTM : public CBidirectionalBase {
public:
   CBidirectionalLSTM(int units, int timesteps=0, int features=0, bool returnSequences=false,
                      ENUM_INITIALIZER init=INIT_GLOROT_UNIFORM, string name="bilstm")
      : CBidirectionalBase(name, units, timesteps, features, returnSequences, "bilstm") {
      m_fwd = new CLSTMLayer(m_units, m_timesteps, m_features, m_returnSeq, init, name + "_fwd");
      m_bwd = new CLSTMLayer(m_units, m_timesteps, m_features, m_returnSeq, init, name + "_bwd");
   }
};

//+------------------------------------------------------------------+
//| GRU bidireccional                                                |
//+------------------------------------------------------------------+
class CBidirectionalGRU : public CBidirectionalBase {
public:
   CBidirectionalGRU(int units, int timesteps=0, int features=0, bool returnSequences=false,
                     ENUM_INITIALIZER init=INIT_GLOROT_UNIFORM, string name="bigru")
      : CBidirectionalBase(name, units, timesteps, features, returnSequences, "bigru") {
      m_fwd = new CGRULayer(m_units, m_timesteps, m_features, m_returnSeq, init, name + "_fwd");
      m_bwd = new CGRULayer(m_units, m_timesteps, m_features, m_returnSeq, init, name + "_bwd");
   }
};

#endif
