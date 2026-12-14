//+------------------------------------------------------------------+
//|                                         CForgeExpertSignal.mqh  |
//|                     ForgeAI Framework - Native MT5 ExpertSignal |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Framework"
#property link      "https://github.com/forgeai"
#property version   "1.00"

#include <Expert/ExpertSignal.mqh>
#include <ForgeAI/expert/CForgeVetoManager.mqh>

class CForgeExpertSignal : public CExpertSignal
  {
protected:
   CForgeVetoManager *m_vetoManager;
   bool               m_useAIPrediction;

public:
   CForgeExpertSignal(void) : m_vetoManager(NULL), m_useAIPrediction(false)
     {
     }

   ~CForgeExpertSignal(void)
     {
     }

   void SetVetoManager(CForgeVetoManager *veto)  { m_vetoManager = veto; }
   void SetAIPredictionFlag(const bool flag)     { m_useAIPrediction = flag; }

   virtual double Direction(void)
     {
      return(0.0);
     }

   virtual bool CheckOpenLong(double &price, double &sl, double &tp, datetime &expiration)
     {
      sl = 0.0; tp = 0.0;
      price = m_symbol.Ask();

      if(m_vetoManager != NULL)
        {
         ulong matchedHash = 0;
         if(m_vetoManager.Matches300TickVeto(0, matchedHash)) return(false);
        }

      return(true);
     }

   virtual bool CheckOpenShort(double &price, double &sl, double &tp, datetime &expiration)
     {
      sl = 0.0; tp = 0.0;
      price = m_symbol.Bid();

      if(m_vetoManager != NULL)
        {
         ulong matchedHash = 0;
         if(m_vetoManager.Matches300TickVeto(1, matchedHash)) return(false);
        }

      return(true);
     }
  };
