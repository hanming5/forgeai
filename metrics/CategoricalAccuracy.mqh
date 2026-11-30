#ifndef FORGEAI_CATEGORICALACCURACY_MQH
#define FORGEAI_CATEGORICALACCURACY_MQH
//+------------------------------------------------------------------+
//|  CategoricalAccuracy.mqh — multi-class accuracy (argmax)          |
//|                                                                  |
//|  Nueva en 0.4.2. CAccuracy se deja intacta (elemento a elemento)  |
//|  para no romper codigo existente. Esta metrica compara la clase   |
//|  mas probable de la prediccion con la del target, que es la       |
//|  definicion correcta para cabezas softmax y one-vs-rest.          |
//+------------------------------------------------------------------+
#include "BaseMetric.mqh"

class CCategoricalAccuracy : public CBaseMetric {
public:
   double Compute(const vector &p, const vector &t) override {
      ulong n = MathMin(p.Size(), t.Size());
      if(n == 0) return 0.0;
      // Una sola salida: se mantiene la regla binaria de 0.5
      if(n == 1) return ((p[0] >= 0.5) == (t[0] >= 0.5)) ? 1.0 : 0.0;

      ulong bestP = 0, bestT = 0;
      for(ulong i = 1; i < n; i++) {
         if(p[i] > p[bestP]) bestP = i;
         if(t[i] > t[bestT]) bestT = i;
      }
      return (bestP == bestT) ? 1.0 : 0.0;
   }

   string Name() const override { return "categorical_accuracy"; }
};

#endif
