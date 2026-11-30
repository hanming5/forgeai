//+------------------------------------------------------------------+
//|                                        FeatureImportance.mqh     |
//|                         ForgeAI Deep Learning Framework for MQL5 |
//+------------------------------------------------------------------+
#ifndef FORGEAI_FEATURE_IMPORTANCE_MQH
#define FORGEAI_FEATURE_IMPORTANCE_MQH

#include "../models/Sequential.mqh"

class CFeatureImportanceEvaluator
  {
public:
   //------------------------------------------------------------------
   // Evaluaciones de Importancia de Caracteristicas
   //------------------------------------------------------------------
   static bool Evaluate(CSequential *model,
                        const matrix &X,
                        const matrix &y,
                        vector &pctImportance,
                        int nRepeats = 3)
     {
      if(CheckPointer(model) == POINTER_INVALID || X.Rows() == 0 || X.Rows() != y.Rows()) return false;

      vector rawImportance;
      if(!model.ComputeFeatureImportance(X, y, rawImportance, nRepeats)) return false;

      ulong nFeats = rawImportance.Size();
      pctImportance.Init(nFeats);

      double sum = 0.0;
      for(ulong j = 0; j < nFeats; j++) sum += rawImportance[j];

      if(sum > 0.0)
        {
         for(ulong j = 0; j < nFeats; j++)
            pctImportance[j] = (rawImportance[j] / sum) * 100.0;
        }
      else
        {
         pctImportance.Fill(0.0);
        }

      return true;
     }

   //------------------------------------------------------------------
   // Imprime tabla ordenada en el Journal de MetaTrader 5
   //------------------------------------------------------------------
   static bool PrintReport(CSequential *model,
                           const matrix &X,
                           const matrix &y,
                           const string &featureNames[],
                           int topN = 0,
                           int nRepeats = 3)
     {
      if(CheckPointer(model) == POINTER_INVALID || X.Rows() == 0) return false;

      vector pctImportance;
      if(!Evaluate(model, X, y, pctImportance, nRepeats)) return false;

      int nFeats = (int)pctImportance.Size();
      if(nFeats <= 0) return false;

      int indices[];
      ArrayResize(indices, nFeats);
      for(int i = 0; i < nFeats; i++) indices[i] = i;

      for(int i = 0; i < nFeats - 1; i++)
        {
         for(int j = i + 1; j < nFeats; j++)
           {
            if(pctImportance[indices[j]] > pctImportance[indices[i]])
              {
               int tmp = indices[i];
               indices[i] = indices[j];
               indices[j] = tmp;
              }
           }
        }

      int limit = (topN > 0 && topN < nFeats) ? topN : nFeats;

      Print("==================================================================================");
      PrintFormat("[ForgeAI] EVALUACION DE IMPORTANCIA DE CARACTERISTICAS (Muestras: %d)", (int)X.Rows());
      Print("==================================================================================");

      for(int r = 0; r < limit; r++)
        {
         int idx = indices[r];
         double pct = pctImportance[idx];
         string name = (idx < ArraySize(featureNames)) ? featureNames[idx] : StringFormat("Feature_%d", idx);

         int barBlocks = (int)MathRound(pct / 10.0);
         barBlocks = MathMax(0, MathMin(10, barBlocks));
         string barStr = "";
         for(int b = 0; b < 10; b++)
            barStr += (b < barBlocks) ? "#" : " ";

         PrintFormat("Rank %2d | %-32s (feat %2d) | %6.2f%% [%s]",
                     r + 1, name, idx, pct, barStr);
        }

      Print("==================================================================================");
      return true;
     }
  };

#endif // FORGEAI_FEATURE_IMPORTANCE_MQH
