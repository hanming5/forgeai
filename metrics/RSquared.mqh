#ifndef FORGEAI_RSQUARED_MQH
#define FORGEAI_RSQUARED_MQH
//+------------------------------------------------------------------+
//|  RSquared.mqh — R-Squared metric for regression tasks            |
//|  Con menos de 2 muestras o varianza nula devuelve 0.0.           |
//+------------------------------------------------------------------+
#include "BaseMetric.mqh"
#include "../core/MathOps.mqh"

class CRSquared : public CBaseMetric {
public:
   double Compute(const vector &p, const vector &t) override {
      ulong n = MathMin(p.Size(), t.Size());
      if(n < 2) return 0.0;

      double mean = 0.0;
      for(ulong i = 0; i < n; i++) mean += t[i];
      mean /= (double)n;

      double ssTot = 0.0, ssRes = 0.0;
      for(ulong i = 0; i < n; i++) {
         double dt = t[i] - mean;
         double dr = p[i] - t[i];
         ssTot += dt * dt;
         ssRes += dr * dr;
      }
      if(ssTot <= FORGEAI_EPSILON) return 0.0;   // objetivo constante: R2 no definido
      return 1.0 - ssRes / ssTot;
   }

   string Name() const override { return "r_squared"; }
};

#endif
