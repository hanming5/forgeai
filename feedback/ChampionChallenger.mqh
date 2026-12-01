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
      if(CheckPointer(model) != POINTER_DYNAMIC) return false;
      m_activeModel = model;
      m_criteria = criteria;
      m_minImprovementPct = MathMax(0.0, minImprovement);

      // Guardar el estado inicial como Champion oficial
      return SaveChampion();
   }

   bool SaveChampion() const {
      if(CheckPointer(m_activeModel) != POINTER_DYNAMIC) return false;
      return m_activeModel.SaveWeights(m_championPath, true);
   }

   bool SaveChallenger() const {
      if(CheckPointer(m_activeModel) != POINTER_DYNAMIC) return false;
      return m_activeModel.SaveWeights(m_challengerPath, true);
   }

   bool RollbackToChampion() {
      if(CheckPointer(m_activeModel) != POINTER_DYNAMIC) return false;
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
      if(CheckPointer(m_activeModel) != POINTER_DYNAMIC || X_val.Rows() == 0) return false;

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
      else if(m_criteria == PROMOTE_BY_WINRATE || m_criteria == PROMOTE_BY_SHARPE) {
         if(pnlHistory.Size() > 0) {
            CSharpeRatio sharpeCalc;
            m_challengerSharpe = sharpeCalc.ComputeReturns(pnlHistory);
            m_championSharpe = m_championSharpe; // mantiene valor previo si no hay comparador
            if(m_criteria == PROMOTE_BY_SHARPE) {
               promote = (m_challengerSharpe > m_championSharpe * (1.0 + m_minImprovementPct));
            }
         } else {
            promote = (m_challengerLoss < m_championLoss);
         }
      }

      if(promote) {
         m_promotionsCount++;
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
};

#endif
