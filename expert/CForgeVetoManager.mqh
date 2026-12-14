//+------------------------------------------------------------------+
//|                                           CForgeVetoManager.mqh |
//|                     ForgeAI Framework - Veto Manager Module     |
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

struct STickSignature
  {
   ulong  hash;
   double tickPriceDelta;
   double tickVelocity;
   double tickBuyRatio;
   double tickVariance;
  };

class CForgeVetoManager
  {
private:
   string          m_symbol;
   ENUM_TIMEFRAMES m_timeframe;
   bool            m_useAdaptiveVeto;
   double          m_adverseVetoPoints;
   double          m_vetoStepAngle;
   double          m_vetoStepSlope;
   double          m_maxVetoAngle;
   double          m_maxVetoSlope;
   bool            m_useCloudMacroFilter;
   bool            m_verbose;

   double          m_vetoAngle[2];
   double          m_vetoSlope[2];
   double          m_entryAngle[2];
   double          m_entrySlope[2];

   ulong           m_vetoedTickets[];
   STickSignature  m_vetoSignaturesBuy[];
   STickSignature  m_vetoSignaturesSell[];

public:
   CForgeVetoManager()
     {
      m_symbol              = _Symbol;
      m_timeframe           = _Period;
      m_useAdaptiveVeto     = true;
      m_adverseVetoPoints   = 100.0;
      m_vetoStepAngle       = 0.5;
      m_vetoStepSlope       = 0.02;
      m_maxVetoAngle        = 15.0;
      m_maxVetoSlope        = 0.30;
      m_useCloudMacroFilter = false;
      m_verbose             = true;

      m_vetoAngle[0] = 0.0; m_vetoAngle[1] = 0.0;
      m_vetoSlope[0] = 0.0; m_vetoSlope[1] = 0.0;
      m_entryAngle[0]= 0.0; m_entryAngle[1]= 0.0;
      m_entrySlope[0]= 0.0; m_entrySlope[1]= 0.0;
     }

   void Init(const string symbol, const ENUM_TIMEFRAMES tf,
             const bool useAdaptive = true, const double adversePts = 100.0,
             const double stepAngle = 0.5, const double stepSlope = 0.02,
             const double maxAngle = 15.0, const double maxSlope = 0.30,
             const bool useCloudMacro = false, const bool verbose = true)
     {
      m_symbol              = symbol;
      m_timeframe           = tf;
      m_useAdaptiveVeto     = useAdaptive;
      m_adverseVetoPoints   = adversePts;
      m_vetoStepAngle       = stepAngle;
      m_vetoStepSlope       = stepSlope;
      m_maxVetoAngle        = maxAngle;
      m_maxVetoSlope        = maxSlope;
      m_useCloudMacroFilter = useCloudMacro;
      m_verbose             = verbose;
     }

   void ClearAllVetoes()
     {
      ArrayFree(m_vetoedTickets);
      ArrayFree(m_vetoSignaturesBuy);
      ArrayFree(m_vetoSignaturesSell);

      m_vetoAngle[0]  = 0.0; m_vetoAngle[1]  = 0.0;
      m_vetoSlope[0]  = 0.0; m_vetoSlope[1]  = 0.0;
      m_entryAngle[0] = 0.0; m_entryAngle[1] = 0.0;
      m_entrySlope[0] = 0.0; m_entrySlope[1] = 0.0;

      if(m_verbose)
         Print("ForgeAI (CForgeVetoManager): LISTA DE VETOS LIMPIADA Y REINICIADA POR COMPLETO (TABULA RASA)");
     }

   void RecordEntryState(const int dir, const double angle, const double slope)
     {
      if(dir >= 0 && dir <= 1)
        {
         m_entryAngle[dir] = angle;
         m_entrySlope[dir] = slope;
        }
     }

   void RaiseVeto(const int dir)
     {
      if(dir < 0 || dir > 1) return;
      const double s = (dir == CLR_UP) ? 1.0 : -1.0;
      m_vetoAngle[dir] = s * MathMin(m_maxVetoAngle, MathMax(s * m_vetoAngle[dir], MathAbs(m_entryAngle[dir]) + m_vetoStepAngle));
      m_vetoSlope[dir] = s * MathMin(m_maxVetoSlope, MathMax(s * m_vetoSlope[dir], MathAbs(m_entrySlope[dir]) + m_vetoStepSlope));
     }

   void RelaxVeto(const int dir)
     {
      if(dir < 0 || dir > 1) return;
      const double s = (dir == CLR_UP) ? 1.0 : -1.0;
      m_vetoAngle[dir] = s * MathMax(0.0, s * m_vetoAngle[dir] - m_vetoStepAngle * 0.5);
      m_vetoSlope[dir] = s * MathMax(0.0, s * m_vetoSlope[dir] - m_vetoStepSlope * 0.5);
     }

   bool IsVetoedByAngleSlope(const int dir, const double angle, const double slope)
     {
      if(!m_useAdaptiveVeto || dir < 0 || dir > 1) return(false);
      const double s = (dir == CLR_UP) ? 1.0 : -1.0;
      return(s * angle < s * m_vetoAngle[dir] || s * slope < s * m_vetoSlope[dir]);
     }

   bool IsTicketVetoed(const ulong ticket)
     {
      const int total = ArraySize(m_vetoedTickets);
      for(int i = 0; i < total; i++)
         if(m_vetoedTickets[i] == ticket) return(true);
      return(false);
     }

   void MarkTicketVetoed(const ulong ticket)
     {
      if(IsTicketVetoed(ticket)) return;
      const int total = ArraySize(m_vetoedTickets);
      ArrayResize(m_vetoedTickets, total + 1);
      m_vetoedTickets[total] = ticket;
     }

   bool Compute300TickSignature(STickSignature &sig)
     {
      MqlTick ticks[300];
      const int count = CopyTicks(m_symbol, ticks, COPY_TICKS_ALL, 0, 300);
      if(count < 50) return(false);

      const double firstPrice = ticks[0].bid;
      const double lastPrice  = ticks[count-1].bid;
      // Normalizacion Universal por Basis Points (BPS - 1/100 de 1%) para escalabilidad universal en BTC, XAU, EURUSD, Indices
      sig.tickPriceDelta = (lastPrice > 0.0) ? (lastPrice - firstPrice) / lastPrice * 10000.0 : 0.0;

      const double timeSpanSec = MathMax(1.0, (double)(ticks[count-1].time_msc - ticks[0].time_msc) / 1000.0);
      sig.tickVelocity = (double)count / timeSpanSec;

      int buyCount = 0;
      double sumSqDiff = 0.0;
      double meanPrice = 0.0;

      for(int i = 0; i < count; i++) meanPrice += ticks[i].bid;
      meanPrice /= (double)count;

      for(int i = 0; i < count; i++)
        {
         if(i > 0 && ticks[i].bid >= ticks[i-1].bid) buyCount++;
         const double diff = ticks[i].bid - meanPrice;
         sumSqDiff += diff * diff;
        }

      sig.tickBuyRatio = (double)buyCount / (double)count;
      sig.tickVariance = (lastPrice > 0.0) ? (sumSqDiff / (double)count) / (lastPrice * lastPrice) * 1e8 : 0.0;

      const ulong hDelta = (ulong)MathAbs((long)MathRound(sig.tickPriceDelta * 100.0));
      const ulong hVel   = (ulong)MathAbs((long)MathRound(sig.tickVelocity * 1000.0));
      const ulong hBuy   = (ulong)MathAbs((long)MathRound(sig.tickBuyRatio * 10000.0));
      const ulong hVar   = (ulong)MathAbs((long)MathRound(sig.tickVariance * 100.0));

      sig.hash = (hDelta * 73856093) ^ (hVel * 19349663) ^ (hBuy * 83492791) ^ (hVar * 29381711);
      return(true);
     }

   void Save300TickVetoSignature(const int dir)
     {
      STickSignature sig;
      if(!Compute300TickSignature(sig)) return;

      if(dir == CLR_UP)
        {
         const int sz = ArraySize(m_vetoSignaturesBuy);
         ArrayResize(m_vetoSignaturesBuy, sz + 1);
         m_vetoSignaturesBuy[sz] = sig;
         if(m_verbose)
            PrintFormat("ForgeAI (CForgeVetoManager): Guardada firma 300 ticks VETADA COMPRA #%I64u", sig.hash);
        }
      else if(dir == CLR_DOWN)
        {
         const int sz = ArraySize(m_vetoSignaturesSell);
         ArrayResize(m_vetoSignaturesSell, sz + 1);
         m_vetoSignaturesSell[sz] = sig;
         if(m_verbose)
            PrintFormat("ForgeAI (CForgeVetoManager): Guardada firma 300 ticks VETADA VENTA #%I64u", sig.hash);
        }
     }

   bool Matches300TickVeto(const int dir, ulong &matchedHash)
     {
      STickSignature curSig;
      if(!Compute300TickSignature(curSig)) return(false);

      const int total = (dir == CLR_UP) ? ArraySize(m_vetoSignaturesBuy) : ArraySize(m_vetoSignaturesSell);
      for(int i = 0; i < total; i++)
        {
         const STickSignature ref = (dir == CLR_UP) ? m_vetoSignaturesBuy[i] : m_vetoSignaturesSell[i];
         if(curSig.hash == ref.hash)
           {
            matchedHash = ref.hash;
            return(true);
           }
         const double diffDelta = MathAbs(curSig.tickPriceDelta - ref.tickPriceDelta);
         const double diffVel   = MathAbs(curSig.tickVelocity - ref.tickVelocity);
         const double diffBuy   = MathAbs(curSig.tickBuyRatio - ref.tickBuyRatio);

         if(diffDelta <= 15.0 && diffVel <= 2.0 && diffBuy <= 0.08)
           {
            matchedHash = ref.hash;
            return(true);
           }
        }
      return(false);
     }

   string GetVetoStatusText()
     {
      if(!m_useAdaptiveVeto) return("DESACTIVADO");
      return(StringFormat("BUY(Ang>=%.1f°, Pend>=%.3f) | SELL(Ang<=%.1f°, Pend<=%.3f)",
                          m_vetoAngle[0], m_vetoSlope[0], m_vetoAngle[1], m_vetoSlope[1]));
     }
  };
