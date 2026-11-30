//+------------------------------------------------------------------+
//|  LSTMLayer.mqh — Long Short-Term Memory (LSTM) Recurrent Layer   |
//|  ForgeAI Deep Learning Framework v0.5.0                           |
//+------------------------------------------------------------------+
#ifndef FORGEAI_LSTMLAYER_MQH
#define FORGEAI_LSTMLAYER_MQH
#include "BaseLayer.mqh"
#include "../core/Activations.mqh"
#include "../core/Initializers.mqh"
#include "../core/Serialization.mqh"
#include "../core/MathOps.mqh"

class CLSTMLayer : public CBaseLayer {
private:
   int  m_units;          // Number of hidden LSTM cells (H)
   int  m_timesteps;      // Sequence length (T)
   int  m_features;       // Features per timestep (F)
   int  m_inputSize;      // Total input vector size (T * F)
   bool m_returnSeq;      // Return full sequence (T * H) or last hidden state (H)
   ENUM_INITIALIZER m_initializer;

   bool m_warnedShape;
   bool m_warnedNonFinite;

   // Helper Sigmoid for gate activations
   double Sigmoid(double x) const {
      if(x > 20.0) return 1.0;
      if(x < -20.0) return 0.0;
      return 1.0 / (1.0 + MathExp(-x));
   }

public:
   // Weights: stacked [W_i; W_f; W_g; W_o] of shape (4H, H + F)
   matrix m_W;
   vector m_b;       // Bias vector of shape (4H)
   matrix m_dW;
   vector m_db;

   // Optimizer states
   matrix m_mW, m_vW;
   vector m_mb, m_vb;

   // Cache arrays for Forward/Backward pass (BPTT across T timesteps)
   matrix m_h; // (T, H)
   matrix m_c; // (T, H)
   matrix m_i; // (T, H)
   matrix m_f; // (T, H)
   matrix m_g; // (T, H)
   matrix m_o; // (T, H)
   matrix m_z; // (T, H + F) concatenated [h_{t-1}, x_t]

   CLSTMLayer(int units, int timesteps=0, int features=0, bool returnSequences=false,
              ENUM_INITIALIZER init=INIT_GLOROT_UNIFORM, string name="lstm")
      : CBaseLayer(name), m_units((units>0)?units:1), m_timesteps(timesteps),
        m_features(features), m_inputSize(0), m_returnSeq(returnSequences),
        m_initializer(init), m_warnedShape(false), m_warnedNonFinite(false) {}

   virtual void Build(int inputSize) {
      m_inputSize = (inputSize>0)?inputSize:1;
      if(m_features <= 0) m_features = 1;
      if(m_timesteps <= 0) m_timesteps = m_inputSize / m_features;
      if(m_timesteps <= 0) m_timesteps = 1;

      // Actual feature size recalculation if inputSize changed
      m_features = m_inputSize / m_timesteps;
      if(m_features <= 0) m_features = 1;

      int hf = m_units + m_features;
      int rows = 4 * m_units;

      InitWeights(m_W, hf, rows, m_initializer);
      m_b.Init((ulong)rows);
      m_b.Fill(0.0);

      // Initialize forget gate bias to 1.0 for better gradient flow in long sequences
      for(int k = m_units; k < 2 * m_units; k++) m_b[k] = 1.0;

      m_dW.Init((ulong)rows, (ulong)hf); m_dW.Fill(0.0);
      m_db.Init((ulong)rows);           m_db.Fill(0.0);

      m_mW.Init((ulong)rows, (ulong)hf); m_mW.Fill(0.0);
      m_vW.Init((ulong)rows, (ulong)hf); m_vW.Fill(0.0);
      m_mb.Init((ulong)rows);           m_mb.Fill(0.0);
      m_vb.Init((ulong)rows);           m_vb.Fill(0.0);

      // Reserve cache matrices for BPTT
      m_h.Init((ulong)m_timesteps, (ulong)m_units);
      m_c.Init((ulong)m_timesteps, (ulong)m_units);
      m_i.Init((ulong)m_timesteps, (ulong)m_units);
      m_f.Init((ulong)m_timesteps, (ulong)m_units);
      m_g.Init((ulong)m_timesteps, (ulong)m_units);
      m_o.Init((ulong)m_timesteps, (ulong)m_units);
      m_z.Init((ulong)m_timesteps, (ulong)hf);

      m_warnedShape = false;
      m_warnedNonFinite = false;
      m_built = true;
   }

   virtual string Signature() const {
      return StringFormat("lstm:%d:%d:%d:%d", m_units, m_timesteps, m_features, m_returnSeq?1:0);
   }

   virtual void Forward(const vector &in_data, vector &out_data, bool training=false) {
      if(!m_built || (int)in_data.Size() != m_inputSize) {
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
      int HF = H + F;

      vector prev_h; prev_h.Init((ulong)H); prev_h.Fill(0.0);
      vector prev_c; prev_c.Init((ulong)H); prev_c.Fill(0.0);

      for(int t = 0; t < T; t++) {
         // Construct z_t = [h_{t-1}, x_t]
         vector z_t; z_t.Init((ulong)HF);
         for(int j = 0; j < H; j++) z_t[j] = prev_h[j];
         for(int j = 0; j < F; j++) z_t[H + j] = in_data[t * F + j];

         for(int j = 0; j < HF; j++) m_z[t][j] = z_t[j];

         // Compute raw linear activations gate_raw = W * z_t + b
         vector raw = m_W.MatMul(z_t) + m_b;

         if(SanitizeVector(raw, 0.0) && !m_warnedNonFinite) {
            PrintFormat("[ForgeAI] %s: valor no finito en paso %d; sustituido por 0.0.", m_name, t);
            m_warnedNonFinite = true;
         }

         // Split raw into gate activations (i, f, g, o)
         for(int k = 0; k < H; k++) {
            double i_val = Sigmoid(raw[k]);
            double f_val = Sigmoid(raw[H + k]);
            double g_val = MathTanh(raw[2 * H + k]);
            double o_val = Sigmoid(raw[3 * H + k]);

            m_i[t][k] = i_val;
            m_f[t][k] = f_val;
            m_g[t][k] = g_val;
            m_o[t][k] = o_val;

            // Cell state: c_t = f_t * c_{t-1} + i_t * g_t
            double c_val = f_val * prev_c[k] + i_val * g_val;
            m_c[t][k] = c_val;

            // Hidden state: h_t = o_t * tanh(c_t)
            double h_val = o_val * MathTanh(c_val);
            m_h[t][k] = h_val;

            prev_h[k] = h_val;
            prev_c[k] = c_val;
         }
      }

      // Format output vector
      if(m_returnSeq) {
         out_data.Init((ulong)(T * H));
         for(int t = 0; t < T; t++) {
            for(int k = 0; k < H; k++) {
               out_data[t * H + k] = m_h[t][k];
            }
         }
      } else {
         out_data.Init((ulong)H);
         for(int k = 0; k < H; k++) {
            out_data[k] = m_h[T - 1][k];
         }
      }
   }

   virtual void Backward(const vector &in_data, const vector &grad_out, vector &grad_in) {
      if(!m_built) {
         grad_in.Init((ulong)m_inputSize); grad_in.Fill(0.0);
         return;
      }

      int H = m_units;
      int F = m_features;
      int T = m_timesteps;
      int HF = H + F;

      grad_in.Init((ulong)m_inputSize); grad_in.Fill(0.0);

      vector dh_next; dh_next.Init((ulong)H); dh_next.Fill(0.0);
      vector dc_next; dc_next.Init((ulong)H); dc_next.Fill(0.0);

      // BPTT backward loop from t = T-1 down to 0
      for(int t = T - 1; t >= 0; t--) {
         vector dh_t; dh_t.Init((ulong)H);
         for(int k = 0; k < H; k++) {
            double g_ext = 0.0;
            if(m_returnSeq) {
               g_ext = grad_out[t * H + k];
            } else if(t == T - 1) {
               g_ext = grad_out[k];
            }
            dh_t[k] = g_ext + dh_next[k];
         }

         vector gate_deltas; gate_deltas.Init((ulong)(4 * H));

         vector z_t; z_t.Init((ulong)HF);
         for(int j = 0; j < HF; j++) z_t[j] = m_z[t][j];

         for(int k = 0; k < H; k++) {
            double i_t = m_i[t][k];
            double f_t = m_f[t][k];
            double g_t = m_g[t][k];
            double o_t = m_o[t][k];
            double c_t = m_c[t][k];
            double prev_c = (t > 0) ? m_c[t - 1][k] : 0.0;

            double tanh_c = MathTanh(c_t);
            double dc_t = dc_next[k] + dh_t[k] * o_t * (1.0 - tanh_c * tanh_c);

            // Gate deltas
            double do_t = dh_t[k] * tanh_c * o_t * (1.0 - o_t);
            double df_t = dc_t * prev_c * f_t * (1.0 - f_t);
            double di_t = dc_t * g_t * i_t * (1.0 - i_t);
            double dg_t = dc_t * i_t * (1.0 - g_t * g_t);

            gate_deltas[k]         = di_t;
            gate_deltas[H + k]     = df_t;
            gate_deltas[2 * H + k] = dg_t;
            gate_deltas[3 * H + k] = do_t;

            // Carry cell gradient to t-1
            dc_next[k] = dc_t * f_t;
         }

         // Accumulate weight & bias gradients: dW += delta.Outer(z_t), db += delta
         m_dW += gate_deltas.Outer(z_t);
         m_db += gate_deltas;

         // Delta backprop to z_t: dz_t = W^T * gate_deltas
         vector dz_t = gate_deltas.MatMul(m_W);

         // Extract dh_next (for t-1) and dx_t (for grad_in)
         for(int k = 0; k < H; k++) dh_next[k] = dz_t[k];
         for(int j = 0; j < F; j++) grad_in[t * F + j] = dz_t[H + j];
      }
   }

   virtual void UpdateWeights(CBaseOptimizer *opt) {
      if(m_trainable && opt != NULL) {
         opt.Update(m_W, m_dW, m_mW, m_vW);
         opt.Update(m_b, m_db, m_mb, m_vb);
      }
   }

   virtual void ZeroGrad() {
      m_dW.Fill(0.0);
      m_db.Fill(0.0);
   }

   virtual int OutputSize() const {
      return m_returnSeq ? (m_timesteps * m_units) : m_units;
   }
   int InputSize() const { return m_inputSize; }

   virtual void SaveWeights(int fh) const {
      FAI_WriteMatrix(fh, m_W);
      FAI_WriteVector(fh, m_b);
   }

   virtual bool LoadWeights(int fh) {
      if(!m_built) return false;
      matrix W; vector b;
      ulong rows = (ulong)(4 * m_units);
      ulong cols = (ulong)(m_units + m_features);
      if(!FAI_ReadMatrix(fh, W, rows, cols)) return false;
      if(!FAI_ReadVector(fh, b, rows)) return false;
      m_W = W; m_b = b;
      return true;
   }

   virtual void SaveState(int fh) const {
      FAI_WriteMatrix(fh, m_mW); FAI_WriteMatrix(fh, m_vW);
      FAI_WriteVector(fh, m_mb); FAI_WriteVector(fh, m_vb);
   }

   virtual bool LoadState(int fh) {
      if(!m_built) return false;
      matrix mW, vW; vector mb, vb;
      ulong rows = (ulong)(4 * m_units);
      ulong cols = (ulong)(m_units + m_features);
      if(!FAI_ReadMatrix(fh, mW, rows, cols)) return false;
      if(!FAI_ReadMatrix(fh, vW, rows, cols)) return false;
      if(!FAI_ReadVector(fh, mb, rows)) return false;
      if(!FAI_ReadVector(fh, vb, rows)) return false;
      m_mW = mW; m_vW = vW; m_mb = mb; m_vb = vb;
      return true;
   }
};

#endif
