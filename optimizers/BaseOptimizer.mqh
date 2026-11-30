//+------------------------------------------------------------------+
//|  BaseOptimizer.mqh — base class for all decoupled optimizers     |
//+------------------------------------------------------------------+
#ifndef FORGEAI_BASEOPTIMIZER_MQH
#define FORGEAI_BASEOPTIMIZER_MQH

class CBaseOptimizer {
protected:
   double m_lr;
public:
   CBaseOptimizer(double lr=0.001) : m_lr(lr) {}
   virtual ~CBaseOptimizer() {}

   // Se llama UNA vez por cada paso de actualizacion de parametros (por lote)
   virtual void StepStart() {}

   virtual void Update(matrix &W, const matrix &dW, matrix &mW, matrix &vW) = 0;
   virtual void Update(vector &b, const vector &db, vector &mb, vector &vb) = 0;

   // Persistencia del estado interno (contador de pasos, etc.)
   virtual string Name() const { return "base"; }
   virtual void   ResetState() {}
   virtual void   SaveState(const int fh) const {}
   virtual bool   LoadState(const int fh) { return true; }

   void   SetLR(double lr)   { m_lr = lr; }
   double GetLR()     const { return m_lr; }
};

#endif
