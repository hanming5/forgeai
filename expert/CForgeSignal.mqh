//+------------------------------------------------------------------+
//|                                                CForgeSignal.mqh |
//|                     ForgeAI Framework - Signal Base Module      |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Framework"
#property link      "https://github.com/forgeai"
#property version   "1.00"

#ifndef CLR_UP
#define CLR_UP      0
#define CLR_DOWN    1
#define CLR_FLAT    2
#define CLR_UNKNOWN 3
#endif

class CForgeSignal
  {
protected:
   string          m_symbol;
   ENUM_TIMEFRAMES m_timeframe;

public:
   CForgeSignal()
     {
      m_symbol    = _Symbol;
      m_timeframe = _Period;
     }

   virtual void Init(const string symbol, const ENUM_TIMEFRAMES tf)
     {
      m_symbol    = symbol;
      m_timeframe = tf;
     }

   virtual int  GetDirection(const int shift) { return(CLR_UNKNOWN); }
   virtual bool GetValues(const int shift, double &angle, double &slope, double &mainVal, double &cloudVal)
     {
      angle = 0.0; slope = 0.0; mainVal = 0.0; cloudVal = 0.0;
      return(false);
     }
  };
