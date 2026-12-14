//+------------------------------------------------------------------+
//|  Conv2DLayer.mqh — 2D Convolutional Layer for Native Computer Vision|
//|  ForgeAI Deep Learning Framework v0.9.0-rc1                       |
//+------------------------------------------------------------------+
#ifndef FORGEAI_CONV2DLAYER_MQH
#define FORGEAI_CONV2DLAYER_MQH
#include "BaseLayer.mqh"
#include "../core/Activations.mqh"
#include "../core/Initializers.mqh"
#include "../core/Serialization.mqh"
#include "../core/MathOps.mqh"

class CConv2DLayer : public CBaseLayer {
private:
   int m_filters;        // Numero de filtros de salida (K)
   int m_kernelH;        // Alto del kernel de convolucion (Kh)
   int m_kernelW;        // Ancho del kernel de convolucion (Kw)
   int m_stride;         // Stride (paso)
   int m_inChannels;     // Canales de entrada (C_in)
   int m_inHeight;       // Alto de entrada (H_in)
   int m_inWidth;        // Ancho de entrada (W_in)
   int m_outHeight;      // Alto de salida (H_out)
   int m_outWidth;       // Ancho de salida (W_out)
   int m_inputSize;      // Tamano total del vector de entrada (C_in * H_in * W_in)
   int m_outputSize;     // Tamano total del vector de salida (K * H_out * W_out)
   bool m_samePadding;   // Padding automatico SAME vs VALID
   int  m_padH;           // Relleno inicial aplicado en H (SAME)
   int  m_padW;           // Relleno inicial aplicado en W (SAME)
   ENUM_ACTIVATION  m_activation;
   ENUM_INITIALIZER m_initializer;

   bool m_warnedShape;
   bool m_warnedNonFinite;

public:
   matrix m_W;  // Pesos de forma (K, C_in * Kh * Kw)
   vector m_b;  // Sesgos de forma (K)
   matrix m_dW; // Gradientes de pesos
   vector m_db; // Gradientes de sesgos

   // Estados del optimizador (Adam / AdamW / RMSProp / SGD)
   matrix m_mW, m_vW;
   vector m_mb, m_vb;

   // Cache para el paso Backward
   vector m_z;  // Activaciones lineales pre-activacion

   CConv2DLayer(int filters, int kernelSize=3, int stride=1, bool samePadding=true,
                ENUM_ACTIVATION act=ACTIVATION_RELU, int inChannels=1, int inHeight=0, int inWidth=0,
                ENUM_INITIALIZER init=INIT_GLOROT_UNIFORM, string name="conv2d")
      : CBaseLayer(name), m_filters((filters>0)?filters:1), m_kernelH((kernelSize>0)?kernelSize:3),
        m_kernelW((kernelSize>0)?kernelSize:3), m_stride((stride>0)?stride:1),
        m_inChannels((inChannels>0)?inChannels:1), m_inHeight(inHeight), m_inWidth(inWidth),
        m_samePadding(samePadding), m_activation(act), m_initializer(init),
        m_padH(0), m_padW(0),
        m_warnedShape(false), m_warnedNonFinite(false) {}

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

      // SAME estilo TensorFlow: salida = ceil(entrada / stride) y relleno total
      // (out-1)*stride + k - in repartido con pad_before = pad_total / 2; el resto
      // se omite al final (el Forward ya ignora las posiciones fuera de rango).
      if(m_samePadding) {
         m_outHeight = (m_inHeight + m_stride - 1) / m_stride;
         m_outWidth  = (m_inWidth  + m_stride - 1) / m_stride;
         int padTotalH = (m_outHeight - 1) * m_stride + m_kernelH - m_inHeight;
         int padTotalW = (m_outWidth  - 1) * m_stride + m_kernelW - m_inWidth;
         if(padTotalH < 0) padTotalH = 0;
         if(padTotalW < 0) padTotalW = 0;
         m_padH = padTotalH / 2;
         m_padW = padTotalW / 2;
      } else {
         m_padH = 0;
         m_padW = 0;
         m_outHeight = (m_inHeight >= m_kernelH) ? ((m_inHeight - m_kernelH) / m_stride + 1) : 1;
         m_outWidth  = (m_inWidth  >= m_kernelW) ? ((m_inWidth  - m_kernelW) / m_stride + 1) : 1;
      }

      m_outputSize = m_filters * m_outHeight * m_outWidth;

      int fan_in  = m_kernelH * m_kernelW * m_inChannels;

      InitWeights(m_W, fan_in, m_filters, m_initializer);
      m_b.Init((ulong)m_filters); m_b.Fill(0.0);

      m_dW.Init((ulong)m_filters, (ulong)fan_in); m_dW.Fill(0.0);
      m_db.Init((ulong)m_filters);               m_db.Fill(0.0);

      m_mW.Init((ulong)m_filters, (ulong)fan_in); m_mW.Fill(0.0);
      m_vW.Init((ulong)m_filters, (ulong)fan_in); m_vW.Fill(0.0);
      m_mb.Init((ulong)m_filters);               m_mb.Fill(0.0);
      m_vb.Init((ulong)m_filters);               m_vb.Fill(0.0);

      m_z.Init((ulong)m_outputSize);
      m_warnedShape = false;
      m_warnedNonFinite = false;
      m_built = true;
   }

   string Signature() const override {
      return StringFormat("conv2d:%d:%d:%d:%d:%d:%d:%d:%d",
                          m_filters, m_kernelH, m_stride, (int)m_samePadding,
                          (int)m_activation, m_inChannels, m_inHeight, m_inWidth);
   }

   int OutputSize() const override { return m_outputSize; }
   int InputSize()  const override { return m_inputSize; }

   void Forward(const vector &in_data, vector &out_data, bool training=false) override {
      if(!m_built || (int)in_data.Size() != m_inputSize) {
         if(!m_warnedShape) {
            PrintFormat("[ForgeAI] %s: entrada de %d valores, se esperaban %d. Salida a cero.",
                        m_name, (int)in_data.Size(), m_inputSize);
            m_warnedShape = true;
         }
         out_data.Init((ulong)m_outputSize);
         out_data.Fill(0.0);
         return;
      }

      int padH = m_padH;
      int padW = m_padW;


      int inSpatial  = m_inHeight * m_inWidth;
      int outSpatial = m_outHeight * m_outWidth;

      m_z.Init((ulong)m_outputSize);

      for(int k = 0; k < m_filters; k++) {
         int outOffset = k * outSpatial;
         double bias   = m_b[k];

         for(int oh = 0; oh < m_outHeight; oh++) {
            int ihStart = oh * m_stride - padH;
            for(int ow = 0; ow < m_outWidth; ow++) {
               int iwStart = ow * m_stride - padW;

               double sum = bias;
               int weightCol = 0;

               for(int c = 0; c < m_inChannels; c++) {
                  int cOffset = c * inSpatial;
                  for(int kh = 0; kh < m_kernelH; kh++) {
                     int ih = ihStart + kh;
                     for(int kw = 0; kw < m_kernelW; kw++) {
                        int iw = iwStart + kw;

                        if(ih >= 0 && ih < m_inHeight && iw >= 0 && iw < m_inWidth) {
                           sum += in_data[cOffset + ih * m_inWidth + iw] * m_W[k][weightCol];
                        }
                        weightCol++;
                     }
                  }
               }

               int outIdx = outOffset + oh * m_outWidth + ow;
               m_z[outIdx] = sum;
            }
         }
      }

      if(SanitizeVector(m_z, 0.0) && !m_warnedNonFinite) {
         PrintFormat("[ForgeAI] %s: entrada no finita en conv2d; se sustituye por 0.0.", m_name);
         m_warnedNonFinite = true;
      }

      m_z.Activation(out_data, m_activation);
   }

   void Backward(const vector &in_data, const vector &grad_out, vector &grad_in) override {
      grad_in.Init((ulong)m_inputSize);
      grad_in.Fill(0.0);

      if(!m_built || (int)grad_out.Size() != m_outputSize) return;

      vector derivative;
      m_z.Derivative(derivative, m_activation);
      vector dz = grad_out * derivative;

      int padH = m_padH;
      int padW = m_padW;


      int inSpatial  = m_inHeight * m_inWidth;
      int outSpatial = m_outHeight * m_outWidth;

      for(int k = 0; k < m_filters; k++) {
         int outOffset = k * outSpatial;

         for(int oh = 0; oh < m_outHeight; oh++) {
            int ihStart = oh * m_stride - padH;
            for(int ow = 0; ow < m_outWidth; ow++) {
               int iwStart = ow * m_stride - padW;
               int outIdx = outOffset + oh * m_outWidth + ow;
               double dL_dz = dz[outIdx];

               m_db[k] += dL_dz;
               int weightCol = 0;

               for(int c = 0; c < m_inChannels; c++) {
                  int cOffset = c * inSpatial;
                  for(int kh = 0; kh < m_kernelH; kh++) {
                     int ih = ihStart + kh;
                     for(int kw = 0; kw < m_kernelW; kw++) {
                        int iw = iwStart + kw;

                        if(ih >= 0 && ih < m_inHeight && iw >= 0 && iw < m_inWidth) {
                           int inIdx = cOffset + ih * m_inWidth + iw;
                           m_dW[k][weightCol] += dL_dz * in_data[inIdx];
                           grad_in[inIdx]     += dL_dz * m_W[k][weightCol];
                        }
                        weightCol++;
                     }
                  }
               }
            }
         }
      }
   }

   void UpdateWeights(CBaseOptimizer *opt) override {
      if(!m_trainable || opt == NULL) return;
      opt.Update(m_W, m_dW, m_mW, m_vW);
      opt.Update(m_b, m_db, m_mb, m_vb);
   }

   void ZeroGrad() override {
      m_dW.Fill(0.0);
      m_db.Fill(0.0);
   }

   void SaveWeights(int fileHandle) const override {
      FAI_WriteMatrix(fileHandle, m_W);
      FAI_WriteVector(fileHandle, m_b);
   }

   bool LoadWeights(int fileHandle) override {
      if(!m_built) return false;
      matrix W; vector b;
      ulong rows = (ulong)m_filters;
      ulong cols = (ulong)(m_kernelH * m_kernelW * m_inChannels);
      if(!FAI_ReadMatrix(fileHandle, W, rows, cols)) return false;
      if(!FAI_ReadVector(fileHandle, b, rows)) return false;
      m_W = W; m_b = b;
      return true;
   }

   void SaveState(int fileHandle) const override {
      FAI_WriteMatrix(fileHandle, m_mW); FAI_WriteMatrix(fileHandle, m_vW);
      FAI_WriteVector(fileHandle, m_mb); FAI_WriteVector(fileHandle, m_vb);
   }

   bool LoadState(int fileHandle) override {
      if(!m_built) return false;
      matrix mW, vW; vector mb, vb;
      ulong rows = (ulong)m_filters;
      ulong cols = (ulong)(m_kernelH * m_kernelW * m_inChannels);
      if(!FAI_ReadMatrix(fileHandle, mW, rows, cols)) return false;
      if(!FAI_ReadMatrix(fileHandle, vW, rows, cols)) return false;
      if(!FAI_ReadVector(fileHandle, mb, rows)) return false;
      if(!FAI_ReadVector(fileHandle, vb, rows)) return false;
      m_mW = mW; m_vW = vW; m_mb = mb; m_vb = vb;
      return true;
   }
};

#endif
