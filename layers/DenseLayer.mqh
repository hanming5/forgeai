//+------------------------------------------------------------------+
//|  DenseLayer.mqh — fully connected layer                          |
//+------------------------------------------------------------------+
#ifndef FORGEAI_DENSELAYER_MQH
#define FORGEAI_DENSELAYER_MQH
#include "BaseLayer.mqh"
#include "../core/Activations.mqh"
#include "../core/Initializers.mqh"
#include "../core/Serialization.mqh"
#include "../core/MathOps.mqh"

class CDenseLayer : public CBaseLayer {
private:
   int m_units, m_inputSize;
   ENUM_ACTIVATION  m_activation;
   ENUM_INITIALIZER m_initializer;
   bool m_warnedShape;   // evita repetir el aviso de dimension en cada tick
   bool m_warnedNonFinite; // evita repetir el aviso de entrada NaN/Inf
public:
   matrix m_W;
   vector m_b;
   vector m_z;
   matrix m_dW;
   vector m_db;

   // Estado del optimizador (por capa)
   matrix m_mW, m_vW;
   vector m_mb, m_vb;

   CDenseLayer(int units, ENUM_ACTIVATION act=ACTIVATION_RELU,
               ENUM_INITIALIZER init=INIT_GLOROT_UNIFORM, string name="dense")
      : CBaseLayer(name), m_units((units>0)?units:1), m_inputSize(0), m_activation(act),
        m_initializer(init), m_warnedShape(false), m_warnedNonFinite(false) {}

   void Build(int inputSize) override {
      m_inputSize = (inputSize>0)?inputSize:1;
      InitWeights(m_W, m_inputSize, m_units, m_initializer);
      m_b.Init((ulong)m_units);
      m_b.Fill(0.0);

      m_dW.Init((ulong)m_units, (ulong)m_inputSize);
      m_db.Init((ulong)m_units);

      m_mW.Init((ulong)m_units, (ulong)m_inputSize); m_mW.Fill(0.0);
      m_vW.Init((ulong)m_units, (ulong)m_inputSize); m_vW.Fill(0.0);
      m_mb.Init((ulong)m_units);                   m_mb.Fill(0.0);
      m_vb.Init((ulong)m_units);                   m_vb.Fill(0.0);

      m_z.Init((ulong)m_units);
      m_warnedShape = false;
      m_warnedNonFinite = false;
      m_built = true;
   }

   string Signature() const override {
      return StringFormat("dense:%d:%d:%d", m_units, m_inputSize, (int)m_activation);
   }

   // Entrada de tamano distinto al construido: salida a cero en lugar de
   // dejar que MatMul falle silenciosamente o genere valores basura.
   void Forward(const vector &in_data, vector &out_data, bool training=false) override {
      if(!m_built || (int)in_data.Size() != m_inputSize) {
         if(!m_warnedShape) {
            PrintFormat("[ForgeAI] %s: entrada de %d valores, se esperaban %d. Salida a cero.",
                        m_name, (int)in_data.Size(), m_inputSize);
            m_warnedShape = true;
         }
         out_data.Init((ulong)m_units);
         out_data.Fill(0.0);
         return;
      }
      m_z = m_W.MatMul(in_data) + m_b;
      // Entrada o producto interno no finito (feature NaN/Inf, overflow): se
      // neutraliza a 0.0 antes de la activacion para no propagar NaN a la
      // senal de trading. Se avisa una sola vez por capa.
      if(SanitizeVector(m_z, 0.0) && !m_warnedNonFinite) {
         PrintFormat("[ForgeAI] %s: entrada no finita (NaN/Inf); se sustituye por 0.0.", m_name);
         m_warnedNonFinite = true;
      }
      m_z.Activation(out_data, m_activation);
   }

   void Backward(const vector &in_data, const vector &grad_out, vector &grad_in) override {
      if(!m_built || (int)grad_out.Size() != m_units) {
         grad_in.Init((ulong)m_inputSize);
         grad_in.Fill(0.0);
         return;
      }
      vector derivative;
      m_z.Derivative(derivative, m_activation);
      vector delta = grad_out * derivative;
      m_dW += delta.Outer(in_data);
      m_db += delta;
      grad_in = delta.MatMul(m_W);
   }

   void UpdateWeights(CBaseOptimizer *opt) override {
      if(m_trainable && opt != NULL) {
         opt.Update(m_W, m_dW, m_mW, m_vW);
         opt.Update(m_b, m_db, m_mb, m_vb);
      }
   }

   void ZeroGrad() {
      m_dW.Fill(0.0);
      m_db.Fill(0.0);
   }

   void ClipGradValue(double maxVal) {
      if(maxVal <= 0.0) return;
      SafeClamp(m_dW, -maxVal, maxVal);
      SafeClamp(m_db, -maxVal, maxVal);
   }

   double CalculateGradNormSq() {
      double sum = 0.0;
      for(ulong r=0; r<m_dW.Rows(); r++)
         for(ulong c=0; c<m_dW.Cols(); c++)
            sum += m_dW[r][c] * m_dW[r][c];
      for(ulong i=0; i<m_db.Size(); i++)
         sum += m_db[i] * m_db[i];
      return sum;
   }

   void ApplyGradScale(double scale) {
      m_dW *= scale;
      m_db *= scale;
   }

   int OutputSize() const override { return m_units; }
   int InputSize()  const          { return m_inputSize; }
   ENUM_ACTIVATION Activation() const { return m_activation; }

   void SaveWeights(int fh) const override {
      FAI_WriteMatrix(fh, m_W);
      FAI_WriteVector(fh, m_b);
   }

   // Lee a temporales y solo asigna si todo es valido
   bool LoadWeights(int fh) override {
      if(!m_built) return false;
      matrix W; vector b;
      if(!FAI_ReadMatrix(fh, W, (ulong)m_units, (ulong)m_inputSize)) return false;
      if(!FAI_ReadVector(fh, b, (ulong)m_units)) return false;
      m_W = W;
      m_b = b;
      return true;
   }

   void SaveState(int fh) const override {
      FAI_WriteMatrix(fh, m_mW); FAI_WriteMatrix(fh, m_vW);
      FAI_WriteVector(fh, m_mb); FAI_WriteVector(fh, m_vb);
   }

   bool LoadState(int fh) override {
      if(!m_built) return false;
      matrix mW, vW; vector mb, vb;
      if(!FAI_ReadMatrix(fh, mW, (ulong)m_units, (ulong)m_inputSize)) return false;
      if(!FAI_ReadMatrix(fh, vW, (ulong)m_units, (ulong)m_inputSize)) return false;
      if(!FAI_ReadVector(fh, mb, (ulong)m_units)) return false;
      if(!FAI_ReadVector(fh, vb, (ulong)m_units)) return false;
      m_mW = mW; m_vW = vW; m_mb = mb; m_vb = vb;
      return true;
   }

   int WeightCount() { return m_units * m_inputSize; }
   int Units()       { return m_units; }
};

#endif
