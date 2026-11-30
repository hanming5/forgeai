#ifndef FORGEAI_BASEMETRIC_MQH
#define FORGEAI_BASEMETRIC_MQH
//+------------------------------------------------------------------+
//|  BaseMetric.mqh — base class for all evaluation metrics          |
//+------------------------------------------------------------------+
class CBaseMetric {
public:
   virtual ~CBaseMetric() {}
   virtual double Compute(const vector &pred, const vector &target) = 0;
   virtual string Name() const = 0;
};

#endif
