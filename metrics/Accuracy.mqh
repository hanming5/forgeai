#ifndef FORGEAI_ACCURACY_MQH
#define FORGEAI_ACCURACY_MQH
//+------------------------------------------------------------------+
//|  Accuracy.mqh — accuracy metric for classification tasks         |
//|                                                                  |
//|  Comportamiento historico (sin cambios): compara cada salida      |
//|  contra el umbral 0.5. Para varias salidas equivale a la          |
//|  "binary accuracy" elemento a elemento de Keras (multi-label).    |
//|  Para clasificacion multi-clase (softmax / argmax) use            |
//|  CCategoricalAccuracy.                                            |
//+------------------------------------------------------------------+
#include "BaseMetric.mqh"

class CAccuracy : public CBaseMetric {
public:
   double Compute(const vector &p, const vector &t) override {
      ulong n = MathMin(p.Size(), t.Size());
      if(n == 0) return 0.0;
      int ok = 0;
      for(ulong i=0; i<n; i++) {
         if((p[i] >= 0.5) == (t[i] >= 0.5)) ok++;
      }
      return (double)ok / (double)n;
   }

   string Name() const override { return "accuracy"; }
};

#endif
