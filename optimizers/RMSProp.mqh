#ifndef FORGEAI_RMSPROP_MQH
#define FORGEAI_RMSPROP_MQH
//+------------------------------------------------------------------+
//|  RMSProp.mqh — RMSProp optimizer                                 |
//+------------------------------------------------------------------+
#include "BaseOptimizer.mqh"

class CRMSProp : public CBaseOptimizer {
private:
   double m_decay, m_eps;
public:
   string Name() const override { return "rmsprop"; }
   CRMSProp(double lr=0.001, double decay=0.9, double eps=1e-8)
      : CBaseOptimizer(lr), m_decay(decay), m_eps(eps) {}
      
   void Update(matrix &W, const matrix &dW, matrix &mW, matrix &vW) override {
      // vW is used to cache exponential moving average of squared weight gradients
      if(vW.Rows() != W.Rows() || vW.Cols() != W.Cols()) {
         vW.Init(W.Rows(), W.Cols()); vW.Fill(0.0);
      }
      
      vW = m_decay * vW + (1.0 - m_decay) * (dW * dW);
      
      for(ulong r = 0; r < W.Rows(); r++) {
         for(ulong c = 0; c < W.Cols(); c++) {
            W[r][c] -= m_lr * dW[r][c] / (MathSqrt(vW[r][c]) + m_eps);
         }
      }
   }
   
   void Update(vector &b, const vector &db, vector &mb, vector &vb) override {
      // vb is used to cache exponential moving average of squared bias gradients
      if(vb.Size() != b.Size()) {
         vb.Init(b.Size()); vb.Fill(0.0);
      }
      
      vb = m_decay * vb + (1.0 - m_decay) * (db * db);
      
      for(ulong i = 0; i < b.Size(); i++) {
         b[i] -= m_lr * db[i] / (MathSqrt(vb[i]) + m_eps);
      }
   }
};

#endif
