//+------------------------------------------------------------------+
//|                                         ChampionChallenger.mqh |
//|                         ForgeAI Deep Learning Framework for MQL5 |
//|                          https://github.com/ikhode/forgeai           |
//|                                          License: MIT             |
//+------------------------------------------------------------------+
#ifndef FORGEAI_CHAMPIONCHALLENGER_MQH
#define FORGEAI_CHAMPIONCHALLENGER_MQH

#include "../models/Sequential.mqh"
#include "../core/MathOps.mqh"
#include "../metrics/FinancialMetrics.mqh"

enum ENUM_PROMOTION_CRITERIA {
   PROMOTE_BY_LOSS = 0,         // Promocionar si la loss del Challenger es menor que la del Champion
   PROMOTE_BY_WINRATE = 1,      // Promocionar si la tasa de aciertos es superior
   PROMOTE_BY_SHARPE = 2        // Promocionar si el Sharpe Ratio es superior
};

//+------------------------------------------------------------------+
//| CChampionChallenger — Patron Champion / Challenger con Rollback  |
//| Mantiene la version de produccion (Champion) resguardada         |
//| mientras la version adaptable (Challenger) aprende en vivo.     |
//+------------------------------------------------------------------+
class CChampionChallenger {
private:
   CSequential               *m_activeModel;
   string                    m_championPath;
   string                    m_challengerPath;
   ENUM_PROMOTION_CRITERIA   m_criteria;
   double                    m_minImprovementPct;
   double                    m_championLoss;
   double                    m_challengerLoss;
   double                    m_championWinRate;
   double                    m_challengerWinRate;
   double                    m_championSharpe;
   double                    m_challengerSharpe;
   int                       m_promotionsCount;
   int                       m_rejectionsCount;

   // Fraccion de operaciones con PnL > 0. Sin muestras devuelve 0 (sin senal).
   static double WinRate(const vector &pnl) {
      ulong n = pnl.Size();
      if(n == 0) return 0.0;
      ulong wins = 0;
      for(ulong i = 0; i < n; i++) if(pnl[i] > 0.0) wins++;
      return (double)wins / (double)n;
   }

public:
   CChampionChallenger(string championPath = "ForgeAI_Champion.bin",
                       string challengerPath = "ForgeAI_Challenger.bin")
      : m_activeModel(NULL), m_championPath(championPath), m_challengerPath(challengerPath),
        m_criteria(PROMOTE_BY_LOSS), m_minImprovementPct(0.02),
        m_championLoss(DBL_MAX), m_challengerLoss(DBL_MAX),
        m_championWinRate(0.0), m_challengerWinRate(0.0),
        m_championSharpe(0.0), m_challengerSharpe(0.0),
        m_promotionsCount(0), m_rejectionsCount(0) {}

   ~CChampionChallenger() {}

   bool Init(CSequential *model, ENUM_PROMOTION_CRITERIA criteria = PROMOTE_BY_LOSS, double minImprovement = 0.02) {
      if(CheckPointer(model) == POINTER_INVALID) return false;
      m_activeModel = model;
      m_criteria = criteria;
      m_minImprovementPct = MathMax(0.0, minImprovement);

      // Guardar el estado inicial como Champion oficial
      return SaveChampion();
   }

   bool SaveChampion() const {
      if(CheckPointer(m_activeModel) == POINTER_INVALID) return false;
      return m_activeModel.SaveWeights(m_championPath, true);
   }

   bool SaveChallenger() const {
      if(CheckPointer(m_activeModel) == POINTER_INVALID) return false;
      return m_activeModel.SaveWeights(m_challengerPath, true);
   }

   bool RollbackToChampion() {
      if(CheckPointer(m_activeModel) == POINTER_INVALID) return false;
      bool ok = m_activeModel.LoadWeights(m_championPath);
      if(ok) {
         m_rejectionsCount++;
         PrintFormat("[ForgeAI ChampionChallenger] Rollback ejecutado exitosamente. Restaurado modelo Champion de '%s'", m_championPath);
      }
      return ok;
   }

   bool EvaluateAndPromote(const matrix &X_val, const matrix &y_val) {
      vector emptyPnL;
      emptyPnL.Init(0);
      return EvaluateAndPromote(X_val, y_val, emptyPnL);
   }

   bool EvaluateAndPromote(const matrix &X_val, const matrix &y_val, const vector &pnlHistory) {
      if(CheckPointer(m_activeModel) == POINTER_INVALID || X_val.Rows() == 0) return false;

      // 1. Guardar pesos del Challenger actual
      SaveChallenger();
      m_challengerLoss = m_activeModel.EvaluateLoss(X_val, y_val);

      // 2. Cargar Champion para medir su loss actual en la misma muestra
      m_activeModel.LoadWeights(m_championPath);
      m_championLoss = m_activeModel.EvaluateLoss(X_val, y_val);

      // 3. Restaurar Challenger para decidir promocion
      m_activeModel.LoadWeights(m_challengerPath);

      bool promote = false;

      if(m_criteria == PROMOTE_BY_LOSS) {
         if(m_championLoss == DBL_MAX) {
            promote = true;
         } else {
            double reqLoss = m_championLoss * (1.0 - m_minImprovementPct);
            promote = (m_challengerLoss <= reqLoss);
         }
      }
      else if(m_criteria == PROMOTE_BY_WINRATE) {
         // Sin historial de PnL no hay win-rate comparable: se decide por loss.
         if(pnlHistory.Size() > 0) {
            m_challengerWinRate = WinRate(pnlHistory);
            // m_championWinRate <= 0 = champion aun sin medir (primera evaluacion).
            promote = (m_championWinRate <= 0.0)
                      ? true
                      : (m_challengerWinRate > m_championWinRate * (1.0 + m_minImprovementPct));
         } else {
            promote = (m_challengerLoss < m_championLoss);
         }
      }
      else if(m_criteria == PROMOTE_BY_SHARPE) {
         if(pnlHistory.Size() > 0) {
            CSharpeRatio sharpeCalc;
            m_challengerSharpe = sharpeCalc.ComputeReturns(pnlHistory);
            promote = (m_championSharpe <= 0.0)
                      ? true
                      : (m_challengerSharpe > m_championSharpe * (1.0 + m_minImprovementPct));
         } else {
            promote = (m_challengerLoss < m_championLoss);
         }
      }

      if(promote) {
         m_promotionsCount++;
         // El challenger pasa a ser el nuevo Champion: sus metricas son la referencia.
         m_championLoss    = m_challengerLoss;
         m_championWinRate = m_challengerWinRate;
         m_championSharpe  = m_challengerSharpe;
         SaveChampion(); // El Challenger se convierte oficialmente en Champion
         PrintFormat("[ForgeAI ChampionChallenger] PROMOCION APROBADA #%d: Challenger (Loss: %.5f) supero a Champion (Loss: %.5f)",
                     m_promotionsCount, m_challengerLoss, m_championLoss);
         return true;
      } else {
         RollbackToChampion(); // Descartar Challenger y volver a Champion
         PrintFormat("[ForgeAI ChampionChallenger] PROMOCION RECHAZADA #%d: Challenger (Loss: %.5f) NO supero la mejora requerida sobre Champion (Loss: %.5f)",
                     m_rejectionsCount, m_challengerLoss, m_championLoss);
         return false;
      }
   }

   int GetPromotionsCount() const { return m_promotionsCount; }
   int GetRejectionsCount() const { return m_rejectionsCount; }
   double GetChampionLoss() const { return m_championLoss; }
   double GetChallengerLoss() const { return m_challengerLoss; }
   double GetChampionWinRate()   const { return m_championWinRate; }
   double GetChallengerWinRate() const { return m_challengerWinRate; }
   double GetChampionSharpe()    const { return m_championSharpe; }
   double GetChallengerSharpe()  const { return m_challengerSharpe; }
};

#endif
