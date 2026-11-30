//+------------------------------------------------------------------+
//|  DropoutLayer.mqh — inverted dropout regularisation              |
//|  En inferencia (training=false) es la identidad: determinista.   |
//+------------------------------------------------------------------+
#ifndef FORGEAI_DROPOUTLAYER_MQH
#define FORGEAI_DROPOUTLAYER_MQH
#include "BaseLayer.mqh"

class CDropoutLayer : public CBaseLayer {
private:
   double m_rate;
   int    m_size;
   vector m_mask;
   bool   m_maskValid;   // true solo si la ultima Forward fue en modo entrenamiento
public:
   CDropoutLayer(double rate=0.5, string name="dropout")
      : CBaseLayer(name), m_rate(MathMax(0.0, MathMin(0.99, rate))), m_size(0), m_maskValid(false) {}

   void Build(int inputSize) override {
      m_size = (inputSize>0)?inputSize:0;
      m_mask.Init((ulong)m_size);
      m_mask.Fill(1.0);
      m_maskValid = false;
      m_built = true;
   }

   string Signature() const override { return StringFormat("dropout:%d", m_size); }

   void Forward(const vector &in_data, vector &out_data, bool training=false) override {
      ulong sz = in_data.Size();
      if(!training || m_rate <= 0.0) {
         // Inferencia: identidad y mascara invalidada para que un Backward
         // posterior no reutilice una mascara de otra pasada.
         m_maskValid = false;
         out_data = in_data;
         return;
      }
      out_data.Init(sz);
      double scale = 1.0 / (1.0 - m_rate);
      m_mask.Init(sz);
      for(ulong i = 0; i < sz; i++) {
         m_mask[i] = ((double)MathRand() / 32768.0 >= m_rate) ? 1.0 : 0.0;
         out_data[i] = (m_mask[i] > 0.0) ? in_data[i] * scale : 0.0;
      }
      m_maskValid = true;
   }

   void Backward(const vector &in_data, const vector &grad_out, vector &grad_in) override {
      ulong sz = grad_out.Size();
      if(m_rate <= 0.0 || !m_maskValid || m_mask.Size() != sz) { grad_in = grad_out; return; }
      double scale = 1.0 / (1.0 - m_rate);
      grad_in.Init(sz);
      for(ulong i = 0; i < sz; i++)
         grad_in[i] = (m_mask[i] > 0.0) ? grad_out[i] * scale : 0.0;
   }

   void UpdateWeights(CBaseOptimizer *opt) override {}
   void ZeroGrad()                        override {}

   int  OutputSize() const                override { return m_size; }
   double Rate() const                            { return m_rate; }
   void SaveWeights(int fh) const         override {}
   bool LoadWeights(int fh)               override { return true; }
};

#endif
