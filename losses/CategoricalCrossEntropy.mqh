//+------------------------------------------------------------------+
//|  CategoricalCrossEntropy.mqh — multi-class cross entropy          |
//|                                                                  |
//|  Missing from v0.4.1 (only BCE/MSE/MAE existed), which made       |
//|  multi-class classification impossible to train correctly.        |
//|  Pair it with CSoftmaxLayer: the fused gradient is (p - t).       |
//+------------------------------------------------------------------+
#ifndef FORGEAI_CATEGORICALCROSSENTROPY_MQH
#define FORGEAI_CATEGORICALCROSSENTROPY_MQH
#include "BaseLoss.mqh"

class CCategoricalCrossEntropy : public CBaseLoss {
private:
   double m_eps;
public:
   CCategoricalCrossEntropy(double eps=1e-15)
      : m_eps((eps>0.0 && eps<0.5)?eps:1e-15) {}

   // Media de  -sum_i t_i * log(p_i)   sobre las clases del vector
   double Compute(const vector &pred, const vector &target) override {
      ulong n = MathMin(pred.Size(), target.Size());
      if(n == 0) return 0.0;
      double s = 0.0;
      for(ulong i=0; i<n; i++) {
         double p = MathMax(m_eps, MathMin(1.0, pred[i]));
         double t = MathMax(0.0, MathMin(1.0, target[i]));
         if(t > 0.0) s += -t * MathLog(p);
      }
      // Normaliza por el numero de clases y por la masa de las etiquetas
      double mass = 0.0;
      for(ulong i=0; i<n; i++) mass += MathMax(0.0, MathMin(1.0, target[i]));
      if(mass > 1e-12) s /= mass;
      return s;
   }

   // dL/dp (con softmax aguas arriba) = (p - t) / masa
   void Gradient(const vector &pred, const vector &target, vector &grad) override {
      ulong n = MathMin(pred.Size(), target.Size());
      grad.Init(n);
      if(n == 0) return;
      double mass = 0.0;
      for(ulong i=0; i<n; i++) mass += MathMax(0.0, MathMin(1.0, target[i]));
      double inv = (mass > 1e-12) ? 1.0 / mass : 1.0 / (double)n;
      for(ulong i=0; i<n; i++) {
         double p = MathMax(m_eps, MathMin(1.0, pred[i]));
         double t = MathMax(0.0, MathMin(1.0, target[i]));
         grad[i] = (p - t) * inv;
      }
   }
};

#endif
