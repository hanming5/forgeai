#ifndef FORGEAI_BASELOSS_MQH
#define FORGEAI_BASELOSS_MQH
//+------------------------------------------------------------------+
//|  BaseLoss.mqh — base class for all ForgeAI loss functions        |
//+------------------------------------------------------------------+
class CBaseLoss {
public:
   virtual ~CBaseLoss() {}
   virtual double Compute(const vector &pred, const vector &target) = 0;
   virtual void   Gradient(const vector &pred, const vector &target, vector &grad) = 0;
};

#endif
