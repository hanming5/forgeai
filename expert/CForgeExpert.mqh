//+------------------------------------------------------------------+
//|                                                CForgeExpert.mqh |
//|                     ForgeAI Framework - Native MT5 Expert EA    |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Framework"
#property link      "https://github.com/forgeai"
#property version   "1.00"

#include <Expert/Expert.mqh>
#include <ForgeAI/expert/CForgeExpertSignal.mqh>
#include <ForgeAI/expert/CForgeExpertMoney.mqh>
#include <ForgeAI/expert/CForgeVetoManager.mqh>

class CForgeExpert : public CExpert
  {
protected:
   CForgeVetoManager *m_vetoManager;

public:
   CForgeExpert(void) : m_vetoManager(NULL)
     {
     }

   ~CForgeExpert(void)
     {
     }

   void SetVetoManager(CForgeVetoManager *veto)  { m_vetoManager = veto; }
   void SetSignal(CForgeExpertSignal *sig)        { InitSignal(sig); }
   void SetMoneyManager(CForgeExpertMoney *money) { InitMoney(money); }

   virtual bool InitExpert(CSymbolInfo *symbol, ENUM_TIMEFRAMES period, bool every_tick, ulong magic = 0)
     {
      if(symbol == NULL) return(false);
      if(!CExpert::Init(symbol.Name(), period, every_tick, magic))
         return(false);

      PrintFormat("ForgeAI (CForgeExpert): Native CExpert initialized for %s %s | Magic %I64d",
                  symbol.Name(), EnumToString(period), magic);
      return(true);
     }
  };
