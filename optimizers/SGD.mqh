#ifndef FORGEAI_SGD_MQH
#define FORGEAI_SGD_MQH
//+------------------------------------------------------------------+
//|  SGD.mqh — Stochastic Gradient Descent optimizer                  |
//+------------------------------------------------------------------+
#include "BaseOptimizer.mqh"

class CSGD : public CBaseOptimizer {
private:
   double m_momentum;
public:
   string Name() const override { return "sgd"; }
   CSGD(double lr=0.01, double momentum=0.0) : CBaseOptimizer(lr), m_momentum(momentum) {}
   
   void Update(matrix &W, const matrix &dW, matrix &mW, matrix &vW) override {
      // mW is used as momentum velocity state for W
      if(mW.Rows() != W.Rows() || mW.Cols() != W.Cols()) {
         mW.Init(W.Rows(), W.Cols());
         mW.Fill(0.0);
      }
      mW = m_momentum * mW - m_lr * dW;
      W += mW;
   }
   
   void Update(vector &b, const vector &db, vector &mb, vector &vb) override {
      // mb is used as momentum velocity state for b
      if(mb.Size() != b.Size()) {
         mb.Init(b.Size());
         mb.Fill(0.0);
      }
      mb = m_momentum * mb - m_lr * db;
      b += mb;
   }
};

#endif
