#ifndef FORGEAI_MAE_MQH
#define FORGEAI_MAE_MQH
//+------------------------------------------------------------------+
//|  MAE.mqh — Mean Absolute Error loss function                     |
//|  Tolera vectores vacios o de distinto tamano (usa el minimo).    |
//+------------------------------------------------------------------+
#include "BaseLoss.mqh"

class CMAE : public CBaseLoss {
public:
   double Compute(const vector &pred, const vector &target) override {
      ulong n = MathMin(pred.Size(), target.Size());
      if(n == 0) return 0.0;
      double s = 0.0;
      for(ulong i = 0; i < n; i++) s += MathAbs(pred[i] - target[i]);
      return s / (double)n;
   }

   void Gradient(const vector &pred, const vector &target, vector &grad) override {
      ulong n = MathMin(pred.Size(), target.Size());
      grad.Init(n);
      if(n == 0) return;
      for(ulong i = 0; i < n; i++) {
         double d = pred[i] - target[i];
         // En d == 0 el subgradiente es 0 (evita saltos en el punto de minimo)
         grad[i] = ((d > 0.0) ? 1.0 : ((d < 0.0) ? -1.0 : 0.0)) / (double)n;
      }
   }
};

#endif
