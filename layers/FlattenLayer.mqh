//+------------------------------------------------------------------+
//|  FlattenLayer.mqh — Flatten layer for 2D/3D to 1D transition      |
//|  ForgeAI Deep Learning Framework                                 |
//+------------------------------------------------------------------+
#ifndef FORGEAI_FLATTENLAYER_MQH
#define FORGEAI_FLATTENLAYER_MQH
#include "BaseLayer.mqh"
#include "../core/Serialization.mqh"

class CFlattenLayer : public CBaseLayer {
private:
   int m_inputSize;
   int m_inChannels;
   int m_inHeight;
   int m_inWidth;

public:
   CFlattenLayer(int inChannels=0, int inHeight=0, int inWidth=0, string name="flatten")
      : CBaseLayer(name), m_inputSize(0), m_inChannels(inChannels), m_inHeight(inHeight), m_inWidth(inWidth) {}

   void Build(int inputSize) override {
      m_inputSize = (inputSize > 0) ? inputSize : 1;
      if(m_inChannels <= 0) m_inChannels = 1;
      if(m_inHeight <= 0 || m_inWidth <= 0) {
         int spatial = m_inputSize / m_inChannels;
         if(spatial <= 0) spatial = 1;
         int side = (int)MathSqrt((double)spatial);
         if(side * side == spatial) {
            m_inHeight = side;
            m_inWidth  = side;
         } else {
            m_inHeight = 1;
            m_inWidth  = spatial;
         }
      }
      m_built = true;
   }

   string Signature() const override {
      return StringFormat("flatten:%d:%d:%d:%d", m_inputSize, m_inChannels, m_inHeight, m_inWidth);
   }

   int OutputSize() const override { return m_inputSize; }
   int InputSize()  const override { return m_inputSize; }

   void Forward(const vector &in_data, vector &out_data, bool training=false) override {
      if(!m_built || (int)in_data.Size() != m_inputSize) {
         out_data.Init((ulong)m_inputSize);
         out_data.Fill(0.0);
         return;
      }
      out_data = in_data;
   }

   void Backward(const vector &in_data, const vector &grad_out, vector &grad_in) override {
      if((int)grad_out.Size() != m_inputSize) {
         grad_in.Init((ulong)m_inputSize);
         grad_in.Fill(0.0);
         return;
      }
      grad_in = grad_out;
   }

   void UpdateWeights(CBaseOptimizer *opt) override {}
   void ZeroGrad() override {}

   void SaveWeights(int fileHandle) const override {}
   bool LoadWeights(int fileHandle) override { return true; }
};

#endif
