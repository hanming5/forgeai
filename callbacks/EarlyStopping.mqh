#ifndef FORGEAI_EARLYSTOPPING_MQH
#define FORGEAI_EARLYSTOPPING_MQH
#include "BaseCallback.mqh"
class CEarlyStopping : public CBaseCallback {
private:
   int m_patience,m_wait; double m_bestLoss,m_minDelta; bool m_stop;
public:
   CEarlyStopping(int patience=10,double min_delta=1e-5)
      :m_patience((patience>0)?patience:1),m_wait(0),m_bestLoss(DBL_MAX),m_minDelta(min_delta),m_stop(false){}
   // Fix: reinicia el estado en cada Fit (antes quedaba parado para siempre)
   void OnTrainBegin() override { m_wait=0; m_bestLoss=DBL_MAX; m_stop=false; }
   void OnEpochEnd(int epoch,double trainLoss,double valLoss) override {
      if(valLoss<m_bestLoss-m_minDelta){m_bestLoss=valLoss;m_wait=0;}
      else{m_wait++;if(m_wait>=m_patience){m_stop=true;}}
   }
   bool ShouldStop() const override{return m_stop;}
};
#endif
