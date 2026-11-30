#ifndef FORGEAI_MSE_MQH
#define FORGEAI_MSE_MQH
//+------------------------------------------------------------------+
//|  MSE.mqh — Mean Squared Error loss function                      |
//|  Tolera vectores vacios o de distinto tamano (usa el minimo).    |
//+------------------------------------------------------------------+
#include "BaseLoss.mqh"

class CMSE : public CBaseLoss {
public:
   double Compute(const vector &pred, const vector &target) override {
      ulong n = MathMin(pred.Size(), target.Size());
      if(n == 0) return 0.0;
      double s = 0.0;
      for(ulong i = 0; i < n; i++) { double d = pred[i] - target[i]; s += d * d; }
      return s / (double)n;
   }

   void Gradient(const vector &pred, const vector &target, vector &grad) override {
      ulong n = MathMin(pred.Size(), target.Size());
      grad.Init(n);
      if(n == 0) return;
      for(ulong i = 0; i < n; i++) grad[i] = 2.0 * (pred[i] - target[i]) / (double)n;
   }
};

#endif
