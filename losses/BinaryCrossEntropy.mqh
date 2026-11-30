#ifndef FORGEAI_BINARYCROSSENTROPY_MQH
#define FORGEAI_BINARYCROSSENTROPY_MQH
//+------------------------------------------------------------------+
//|  BinaryCrossEntropy.mqh — BCE loss function                      |
//|  Tolera vectores vacios o de distinto tamano (usa el minimo).    |
//+------------------------------------------------------------------+
#include "BaseLoss.mqh"

class CBinaryCrossEntropy : public CBaseLoss {
private:
   double m_eps;
public:
   CBinaryCrossEntropy(double eps=1e-15) : m_eps((eps>0.0 && eps<0.5)?eps:1e-15) {}

   double Compute(const vector &pred, const vector &target) override {
      ulong n = MathMin(pred.Size(), target.Size());
      if(n == 0) return 0.0;
      double s = 0.0;
      for(ulong i=0; i<n; i++) {
         double pc = MathMax(m_eps, MathMin(1.0 - m_eps, pred[i]));
         double t  = MathMax(0.0, MathMin(1.0, target[i]));
         s += -(t * MathLog(pc) + (1.0 - t) * MathLog(1.0 - pc));
      }
      return s / (double)n;
   }

   void Gradient(const vector &pred, const vector &target, vector &grad) override {
      ulong n = MathMin(pred.Size(), target.Size());
      grad.Init(n);
      if(n == 0) return;
      for(ulong i=0; i<n; i++) {
         double pc = MathMax(m_eps, MathMin(1.0 - m_eps, pred[i]));
         double t  = MathMax(0.0, MathMin(1.0, target[i]));
         grad[i] = (-(t / pc) + (1.0 - t) / (1.0 - pc)) / (double)n;
      }
   }
};

#endif
