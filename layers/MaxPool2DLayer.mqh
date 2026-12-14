//+------------------------------------------------------------------+
//|  MaxPool2DLayer.mqh — 2D Spatial Max Pooling Layer               |
//|  ForgeAI Deep Learning Framework                                 |
//+------------------------------------------------------------------+
#ifndef FORGEAI_MAXPOOL2DLAYER_MQH
#define FORGEAI_MAXPOOL2DLAYER_MQH
#include "BaseLayer.mqh"
#include "../core/Serialization.mqh"

class CMaxPool2DLayer : public CBaseLayer {
private:
   int m_poolSize;
   int m_stride;
   int m_inChannels;
   int m_inHeight;
   int m_inWidth;
   int m_outHeight;
   int m_outWidth;
   int m_inputSize;
   int m_outputSize;

   // Cache para el paso Backward
   vector m_argMaxIndices;

public:
   CMaxPool2DLayer(int poolSize=2, int stride=2, int inChannels=1, int inHeight=0, int inWidth=0, string name="maxpool2d")
      : CBaseLayer(name), m_poolSize((poolSize>0)?poolSize:2), m_stride((stride>0)?stride:2),
        m_inChannels((inChannels>0)?inChannels:1), m_inHeight(inHeight), m_inWidth(inWidth),
        m_outHeight(0), m_outWidth(0), m_inputSize(0), m_outputSize(0) {}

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

      m_outHeight = (m_inHeight >= m_poolSize) ? ((m_inHeight - m_poolSize) / m_stride + 1) : 1;
      m_outWidth  = (m_inWidth  >= m_poolSize) ? ((m_inWidth  - m_poolSize) / m_stride + 1) : 1;
      m_outputSize = m_inChannels * m_outHeight * m_outWidth;

      m_argMaxIndices.Init((ulong)m_outputSize);
      m_argMaxIndices.Fill(-1.0);   // -1 = sin ruta valida; Backward la ignora
      m_built = true;
   }

   string Signature() const override {
      return StringFormat("maxpool2d:%d:%d:%d:%d:%d:%d", m_poolSize, m_stride, m_inChannels, m_inHeight, m_inWidth, m_outputSize);
   }

   int OutputSize() const override { return m_outputSize; }
   int InputSize()  const override { return m_inputSize; }

   void Forward(const vector &in_data, vector &out_data, bool training=false) override {
      if(!m_built || (int)in_data.Size() != m_inputSize) {
         out_data.Init((ulong)m_outputSize);
         out_data.Fill(0.0);
         return;
      }

      out_data.Init((ulong)m_outputSize);
      m_argMaxIndices.Init((ulong)m_outputSize);
      m_argMaxIndices.Fill(-1.0);   // -1 = sin ruta valida; Backward la ignora

      int inSpatial  = m_inHeight * m_inWidth;
      int outSpatial = m_outHeight * m_outWidth;

      for(int c = 0; c < m_inChannels; c++) {
         int cInOffset  = c * inSpatial;
         int cOutOffset = c * outSpatial;

         for(int oh = 0; oh < m_outHeight; oh++) {
            int ihStart = oh * m_stride;
            for(int ow = 0; ow < m_outWidth; ow++) {
               int iwStart = ow * m_stride;

               double maxVal = -1e30;
               int maxIdx = cInOffset + ihStart * m_inWidth + iwStart;

               for(int ph = 0; ph < m_poolSize; ph++) {
                  int ih = ihStart + ph;
                  if(ih >= m_inHeight) continue;

                  for(int pw = 0; pw < m_poolSize; pw++) {
                     int iw = iwStart + pw;
                     if(iw >= m_inWidth) continue;

                     int currIdx = cInOffset + ih * m_inWidth + iw;
                     double val = in_data[currIdx];
                     if(val > maxVal) {
                        maxVal = val;
                        maxIdx = currIdx;
                     }
                  }
               }

               int outIdx = cOutOffset + oh * m_outWidth + ow;
               out_data[outIdx] = maxVal;
               m_argMaxIndices[outIdx] = (double)maxIdx;
            }
         }
      }
   }

   void Backward(const vector &in_data, const vector &grad_out, vector &grad_in) override {
      grad_in.Init((ulong)m_inputSize);
      grad_in.Fill(0.0);

      if(!m_built || (int)grad_out.Size() != m_outputSize) return;

      for(int i = 0; i < m_outputSize; i++) {
         int maxIdx = (int)m_argMaxIndices[i];
         if(maxIdx >= 0 && maxIdx < m_inputSize) {
            grad_in[maxIdx] += grad_out[i];
         }
      }
   }

   void UpdateWeights(CBaseOptimizer *opt) override {}
   void ZeroGrad() override {}

   void SaveWeights(int fileHandle) const override {}
   bool LoadWeights(int fileHandle) override { return true; }
};

#endif
