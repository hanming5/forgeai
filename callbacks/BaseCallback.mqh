#ifndef FORGEAI_BASECALLBACK_MQH
#define FORGEAI_BASECALLBACK_MQH
class CBaseCallback {
public:
   virtual ~CBaseCallback(){}
   virtual void OnTrainBegin(){}                       // se llama al inicio de cada Fit()
   virtual void OnEpochEnd(int epoch,double trainLoss,double valLoss)=0;
   virtual bool ShouldStop() const=0;
   virtual bool   ShouldCheckpoint() const { return false; }   // Sequential guarda pesos si true
   virtual string CheckpointPath()   const { return ""; }
};
#endif
