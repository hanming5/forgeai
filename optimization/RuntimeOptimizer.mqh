//+------------------------------------------------------------------+
//|                                             RuntimeOptimizer.mqh |
//|                         ForgeAI Deep Learning Framework for MQL5 |
//|                          https://github.com/ikhode/forgeai       |
//|                                          License: MIT             |
//+------------------------------------------------------------------+
#ifndef FORGEAI_RUNTIMEOPTIMIZER_MQH
#define FORGEAI_RUNTIMEOPTIMIZER_MQH

#include "../core/MathOps.mqh"
#include "../metrics/FinancialMetrics.mqh"
#include "../feedback/ChampionChallenger.mqh"

//+------------------------------------------------------------------+
//| ENUM_OPTIMIZATION_ALGORITHM — Search strategy for parameters      |
//+------------------------------------------------------------------+
enum ENUM_OPTIMIZATION_ALGORITHM
{
   OPTIM_GRID = 0,         // Exhaustive Grid Search
   OPTIM_RANDOM = 1,       // Random Monte Carlo Sampling
   OPTIM_GENETIC = 2       // Micro-Genetic Algorithm (RAM)
};

//+------------------------------------------------------------------+
//| ENUM_OPTIMIZATION_METRIC — Target fitness function to maximize   |
//+------------------------------------------------------------------+
enum ENUM_OPTIMIZATION_METRIC
{
   METRIC_SHARPE = 0,           // Annualized Sharpe Ratio
   METRIC_SORTINO = 1,          // Downside Risk Sortino Ratio
   METRIC_PROFIT_FACTOR = 2,    // Profit Factor (Gross Profit / Gross Loss)
   METRIC_RECOVERY_FACTOR = 3,  // Recovery Factor (Net Profit / Max Drawdown)
   METRIC_NET_PROFIT = 4        // Total Net PnL
};

//+------------------------------------------------------------------+
//| SParamDefinition — Definition of a single variable parameter     |
//+------------------------------------------------------------------+
struct SParamDefinition
{
   string   name;
   double   minVal;
   double   maxVal;
   double   stepVal;
   double   currentVal;
   bool     isInt;
};

//+------------------------------------------------------------------+
//| SParamSet — Candidate parameter values and evaluated fitness     |
//+------------------------------------------------------------------+
struct SParamSet
{
   double   values[];
   double   fitness;
   double   sharpe;
   double   sortino;
   double   profitFactor;
   double   maxDrawdown;
   double   netProfit;
   double   winRate;
   int      totalTrades;

   void CopyFrom(const SParamSet &src)
   {
      ArrayResize(values, ArraySize(src.values));
      ArrayCopy(values, src.values);
      fitness       = src.fitness;
      sharpe        = src.sharpe;
      sortino       = src.sortino;
      profitFactor  = src.profitFactor;
      maxDrawdown   = src.maxDrawdown;
      netProfit     = src.netProfit;
      winRate       = src.winRate;
      totalTrades   = src.totalTrades;
   }
};

//+------------------------------------------------------------------+
//| IStrategySimulator — Abstract Interface for in-memory backtest   |
//+------------------------------------------------------------------+
class IStrategySimulator
{
public:
   virtual ~IStrategySimulator() {}

   // Executes simulation over bar range [startIndex .. startIndex + count - 1]
   // Fills outTradePnLs array with individual trade net returns
   virtual bool Simulate(const SParamSet &params, const int startIndex, const int count, double &outTradePnLs[]) = 0;
};

//+------------------------------------------------------------------+
//| CRuntimeOptimizer — Real-Time Self-Optimization Engine           |
//| Runs Walk-Forward optimization directly in RAM with Champion     |
//| / Challenger rollback protection.                                 |
//+------------------------------------------------------------------+
class CRuntimeOptimizer
{
private:
   ENUM_OPTIMIZATION_ALGORITHM m_algorithm;
   ENUM_OPTIMIZATION_METRIC    m_metric;
   int                         m_inSampleBars;
   int                         m_outSampleBars;
   double                      m_minImprovementPct;

   SParamDefinition            m_paramDefs[];
   int                         m_paramCount;

   SParamSet                   m_championParams;
   SParamSet                   m_challengerParams;
   bool                        m_championValid;   // el Champion ya fue medido en OOS

   // Genetic algorithm hyperparameters
   int                         m_populationSize;
   int                         m_maxGenerations;
   double                      m_crossoverRate;
   double                      m_mutationRate;

   int                         m_optimizationsCount;
   int                         m_upgradesCount;

   // Metric Helper Objects
   CSharpeRatio                m_sharpeCalc;
   CSortinoRatio               m_sortinoCalc;

private:
   double ClampValue(int paramIdx, double rawVal)
   {
      if(paramIdx < 0 || paramIdx >= m_paramCount) return rawVal;
      double minV = m_paramDefs[paramIdx].minVal;
      double maxV = m_paramDefs[paramIdx].maxVal;
      double stepV = m_paramDefs[paramIdx].stepVal;

      if(rawVal < minV) rawVal = minV;
      if(rawVal > maxV) rawVal = maxV;

      if(stepV > 0.0)
      {
         double steps = MathRound((rawVal - minV) / stepV);
         rawVal = minV + steps * stepV;
      }

      if(m_paramDefs[paramIdx].isInt)
         rawVal = MathRound(rawVal);

      return rawVal;
   }

   double GenerateRandomParamValue(int paramIdx)
   {
      if(paramIdx < 0 || paramIdx >= m_paramCount) return 0.0;
      double minV = m_paramDefs[paramIdx].minVal;
      double maxV = m_paramDefs[paramIdx].maxVal;
      double randNorm = (double)MathRand() / 32767.0;
      double raw = minV + randNorm * (maxV - minV);
      return ClampValue(paramIdx, raw);
   }

   void EvaluateCandidate(IStrategySimulator *simulator, const int startIndex, const int count, SParamSet &candidate)
   {
      double tradePnLs[];
      ArrayFree(tradePnLs);

      candidate.fitness      = -1e9;
      candidate.sharpe       = 0.0;
      candidate.sortino      = 0.0;
      candidate.profitFactor = 0.0;
      candidate.maxDrawdown  = 0.0;
      candidate.netProfit    = 0.0;
      candidate.winRate      = 0.0;
      candidate.totalTrades  = 0;

      if(CheckPointer(simulator) == POINTER_INVALID) return;

      if(!simulator.Simulate(candidate, startIndex, count, tradePnLs))
         return;

      int n = ArraySize(tradePnLs);
      candidate.totalTrades = n;
      if(n == 0) return;

      double grossProfit = 0.0;
      double grossLoss   = 0.0;
      double peak        = 0.0;
      double equity      = 0.0;
      double maxDD       = 0.0;
      int wins           = 0;

      for(int i = 0; i < n; i++)
      {
         double pnl = tradePnLs[i];
         equity += pnl;
         if(equity > peak) peak = equity;
         double dd = peak - equity;
         if(dd > maxDD) maxDD = dd;

         if(pnl > 0.0)
         {
            grossProfit += pnl;
            wins++;
         }
         else
         {
            grossLoss += MathAbs(pnl);
         }
      }

      candidate.netProfit    = equity;
      candidate.maxDrawdown  = maxDD;
      candidate.winRate      = (double)wins / (double)n;
      candidate.profitFactor = (grossLoss > FORGEAI_EPSILON) ? (grossProfit / grossLoss) : grossProfit;

      vector pnlVec;
      pnlVec.Assign(tradePnLs);
      candidate.sharpe       = m_sharpeCalc.ComputeReturns(pnlVec);
      candidate.sortino      = m_sortinoCalc.ComputeReturns(pnlVec);

      switch(m_metric)
      {
         case METRIC_SHARPE:          candidate.fitness = candidate.sharpe; break;
         case METRIC_SORTINO:         candidate.fitness = candidate.sortino; break;
         case METRIC_PROFIT_FACTOR:   candidate.fitness = candidate.profitFactor; break;
         case METRIC_RECOVERY_FACTOR: candidate.fitness = (maxDD > FORGEAI_EPSILON) ? (equity / maxDD) : equity; break;
         case METRIC_NET_PROFIT:      candidate.fitness = candidate.netProfit; break;
      }
   }

   bool OptimizeGrid(IStrategySimulator *simulator, const int isStart, const int isCount, SParamSet &bestInSample)
   {
      if(m_paramCount == 0) return false;

      // Calculate total grid size
      int stepsPerParam[];
      ArrayResize(stepsPerParam, m_paramCount);
      long totalCombinations = 1;

      for(int i = 0; i < m_paramCount; i++)
      {
         double span = m_paramDefs[i].maxVal - m_paramDefs[i].minVal;
         double step = (m_paramDefs[i].stepVal > 0.0) ? m_paramDefs[i].stepVal : 1.0;
         stepsPerParam[i] = (int)MathFloor(span / step) + 1;
         totalCombinations *= stepsPerParam[i];
      }

      // Limit grid search size to prevent excessive RAM computation
      if(totalCombinations > 100000)
         totalCombinations = 100000;

      SParamSet candidate;
      ArrayResize(candidate.values, m_paramCount);
      bestInSample.fitness = -1e9;

      int currentIndices[];
      ArrayResize(currentIndices, m_paramCount);
      ArrayInitialize(currentIndices, 0);

      for(long c = 0; c < totalCombinations; c++)
      {
         for(int p = 0; p < m_paramCount; p++)
         {
            double step = (m_paramDefs[p].stepVal > 0.0) ? m_paramDefs[p].stepVal : 1.0;
            double val = m_paramDefs[p].minVal + currentIndices[p] * step;
            candidate.values[p] = ClampValue(p, val);
         }

         EvaluateCandidate(simulator, isStart, isCount, candidate);
         if(candidate.fitness > bestInSample.fitness)
            bestInSample.CopyFrom(candidate);

         // Increment indices
         for(int p = m_paramCount - 1; p >= 0; p--)
         {
            currentIndices[p]++;
            if(currentIndices[p] < stepsPerParam[p]) break;
            currentIndices[p] = 0;
         }
      }

      return (bestInSample.totalTrades > 0);
   }

   bool OptimizeRandom(IStrategySimulator *simulator, const int isStart, const int isCount, SParamSet &bestInSample)
   {
      int maxSamples = MathMax(100, m_populationSize * m_maxGenerations);
      SParamSet candidate;
      ArrayResize(candidate.values, m_paramCount);
      bestInSample.fitness = -1e9;

      for(int s = 0; s < maxSamples; s++)
      {
         for(int p = 0; p < m_paramCount; p++)
            candidate.values[p] = GenerateRandomParamValue(p);

         EvaluateCandidate(simulator, isStart, isCount, candidate);
         if(candidate.fitness > bestInSample.fitness)
            bestInSample.CopyFrom(candidate);
      }

      return (bestInSample.totalTrades > 0);
   }

   bool OptimizeGenetic(IStrategySimulator *simulator, const int isStart, const int isCount, SParamSet &bestInSample)
   {
      if(m_paramCount == 0 || m_populationSize < 4) return false;

      SParamSet pop[];
      ArrayResize(pop, m_populationSize);

      // Initialize population randomly
      for(int i = 0; i < m_populationSize; i++)
      {
         ArrayResize(pop[i].values, m_paramCount);
         for(int p = 0; p < m_paramCount; p++)
            pop[i].values[p] = GenerateRandomParamValue(p);

         EvaluateCandidate(simulator, isStart, isCount, pop[i]);
      }

      bestInSample.fitness = -1e9;

      // Generations loop
      for(int gen = 0; gen < m_maxGenerations; gen++)
      {
         // Sort by fitness (descending)
         for(int i = 0; i < m_populationSize - 1; i++)
         {
            for(int j = i + 1; j < m_populationSize; j++)
            {
               if(pop[j].fitness > pop[i].fitness)
               {
                  SParamSet temp;
                  temp.CopyFrom(pop[i]);
                  pop[i].CopyFrom(pop[j]);
                  pop[j].CopyFrom(temp);
               }
            }
         }

         if(pop[0].fitness > bestInSample.fitness)
            bestInSample.CopyFrom(pop[0]);

         // Create next generation with elitism (keep top 2)
         SParamSet nextGen[];
         ArrayResize(nextGen, m_populationSize);
         nextGen[0].CopyFrom(pop[0]);
         nextGen[1].CopyFrom(pop[1]);

         for(int i = 2; i < m_populationSize; i++)
         {
            ArrayResize(nextGen[i].values, m_paramCount);

            // Tournament selection
            int p1 = MathRand() % (m_populationSize / 2);
            int p2 = MathRand() % (m_populationSize / 2);

            // Crossover
            bool doCrossover = ((double)MathRand() / 32767.0) < m_crossoverRate;
            int cutPoint = MathRand() % m_paramCount;

            for(int p = 0; p < m_paramCount; p++)
            {
               double gene = (doCrossover && p >= cutPoint) ? pop[p2].values[p] : pop[p1].values[p];

               // Mutation
               if(((double)MathRand() / 32767.0) < m_mutationRate)
               {
                  double step = m_paramDefs[p].stepVal;
                  double delta = ((double)MathRand() / 32767.0 - 0.5) * 2.0 * step * 3.0;
                  gene += delta;
               }

               nextGen[i].values[p] = ClampValue(p, gene);
            }

            EvaluateCandidate(simulator, isStart, isCount, nextGen[i]);
         }

         for(int i = 0; i < m_populationSize; i++)
            pop[i].CopyFrom(nextGen[i]);
      }

      return (bestInSample.totalTrades > 0);
   }

public:
   CRuntimeOptimizer()
      : m_algorithm(OPTIM_GENETIC), m_metric(METRIC_SHARPE),
        m_inSampleBars(1000), m_outSampleBars(300), m_minImprovementPct(0.05),
        m_paramCount(0), m_populationSize(30), m_maxGenerations(15),
        m_crossoverRate(0.8), m_mutationRate(0.15),
        m_optimizationsCount(0), m_upgradesCount(0), m_championValid(false)
   {
      ArrayFree(m_paramDefs);
   }

   ~CRuntimeOptimizer()
   {
      ArrayFree(m_paramDefs);
      ArrayFree(m_championParams.values);
      ArrayFree(m_challengerParams.values);
   }

   bool Init(ENUM_OPTIMIZATION_ALGORITHM algo = OPTIM_GENETIC,
             ENUM_OPTIMIZATION_METRIC metric = METRIC_SHARPE,
             int inSampleBars = 1000,
             int outSampleBars = 300,
             double minImprovementPct = 0.05)
   {
      m_algorithm          = algo;
      m_metric             = metric;
      m_inSampleBars       = MathMax(100, inSampleBars);
      m_outSampleBars      = MathMax(30, outSampleBars);
      m_minImprovementPct  = MathMax(0.0, minImprovementPct);
      m_optimizationsCount = 0;
      m_upgradesCount      = 0;
      m_championValid      = false;
      return true;
   }

   //--- Valida que la definicion de parametros sea utilizable.
   bool ValidateDefinition() const
   {
      if(m_paramCount <= 0) return false;
      for(int i = 0; i < m_paramCount; i++)
      {
         if(m_paramDefs[i].name == "" || m_paramDefs[i].name == NULL) return false;
         if(!MathIsValidNumber(m_paramDefs[i].minVal) || !MathIsValidNumber(m_paramDefs[i].maxVal)) return false;
         if(!MathIsValidNumber(m_paramDefs[i].stepVal) || !MathIsValidNumber(m_paramDefs[i].currentVal)) return false;
         if(m_paramDefs[i].minVal >= m_paramDefs[i].maxVal) return false;
         if(m_paramDefs[i].stepVal <= 0.0) return false;
      }
      return true;
   }

   bool AddParam(string name, double minVal, double maxVal, double stepVal, double currentVal, bool isInt = false)
   {
      if(name == "" || name == NULL) return false;
      if(!MathIsValidNumber(minVal) || !MathIsValidNumber(maxVal)) return false;
      if(!MathIsValidNumber(stepVal) || !MathIsValidNumber(currentVal)) return false;
      if(minVal >= maxVal || stepVal <= 0.0) return false;
      for(int d = 0; d < m_paramCount; d++)  // nombres duplicados rompen el mapeo
         if(m_paramDefs[d].name == name) return false;

      m_paramCount++;
      ArrayResize(m_paramDefs, m_paramCount);

      m_paramDefs[m_paramCount - 1].name       = name;
      m_paramDefs[m_paramCount - 1].minVal     = minVal;
      m_paramDefs[m_paramCount - 1].maxVal     = maxVal;
      m_paramDefs[m_paramCount - 1].stepVal    = stepVal;
      m_paramDefs[m_paramCount - 1].currentVal = ClampValue(m_paramCount - 1, currentVal);
      m_paramDefs[m_paramCount - 1].isInt      = isInt;

      // Update active champion parameters
      ArrayResize(m_championParams.values, m_paramCount);
      m_championParams.values[m_paramCount - 1] = m_paramDefs[m_paramCount - 1].currentVal;

      return true;
   }

   void SetGeneticConfig(int popSize = 30, int maxGen = 15, double crossoverRate = 0.8, double mutationRate = 0.15)
   {
      m_populationSize = MathMax(4, popSize);
      m_maxGenerations  = MathMax(1, maxGen);
      m_crossoverRate   = MathMin(1.0, MathMax(0.1, crossoverRate));
      m_mutationRate    = MathMin(1.0, MathMax(0.01, mutationRate));
   }

   // Executed in RAM: Walk-Forward In-Sample Optimization + Out-Of-Sample Validation + Champion Rollback Safeguard
   bool Optimize(IStrategySimulator *simulator, const int totalBarsAvailable, SParamSet &bestParamsOut)
   {
      bestParamsOut.CopyFrom(m_championParams);
      if(CheckPointer(simulator) == POINTER_INVALID || m_paramCount == 0) return false;
      if(!ValidateDefinition())
      {
         PrintFormat("[ForgeAI CRuntimeOptimizer] Definicion de parametros invalida: se conserva el Champion.");
         return false;
      }
      int requiredBars = m_inSampleBars + m_outSampleBars;
      if(totalBarsAvailable < requiredBars) return false;

      m_optimizationsCount++;

      // Define In-Sample range [isStart .. isStart + m_inSampleBars - 1]
      // and Out-Of-Sample range [oosStart .. oosStart + m_outSampleBars - 1]
      int isStart  = totalBarsAvailable - requiredBars;
      int isCount  = m_inSampleBars;
      int oosStart = isStart + isCount;
      int oosCount = m_outSampleBars;

      // 1. Evaluate current Champion on Out-Of-Sample data first
      EvaluateCandidate(simulator, oosStart, oosCount, m_championParams);
      // Un Champion sin trades o con fitness no finita NO es una referencia valida:
      // tratarlo como medido impedia cualquier primera promocion.
      m_championValid = (m_championParams.totalTrades > 0 && MathIsValidNumber(m_championParams.fitness));

      // 2. Perform In-Sample search for candidate Challenger
      SParamSet candidateChallenger;
      ArrayResize(candidateChallenger.values, m_paramCount);

      bool okSearch = false;
      switch(m_algorithm)
      {
         case OPTIM_GRID:    okSearch = OptimizeGrid(simulator, isStart, isCount, candidateChallenger); break;
         case OPTIM_RANDOM:  okSearch = OptimizeRandom(simulator, isStart, isCount, candidateChallenger); break;
         case OPTIM_GENETIC: okSearch = OptimizeGenetic(simulator, isStart, isCount, candidateChallenger); break;
      }

      if(!okSearch)
      {
         bestParamsOut.CopyFrom(m_championParams);
         return false;
      }

      // 3. Evaluate candidate Challenger on Out-Of-Sample (OOS) data
      EvaluateCandidate(simulator, oosStart, oosCount, candidateChallenger);
      m_challengerParams.CopyFrom(candidateChallenger);

      // 4. Champion / Challenger Rollback Check
      bool challengerValid = (m_challengerParams.totalTrades > 0) && MathIsValidNumber(m_challengerParams.fitness);
      bool promote = false;
      double requiredMinFitness = 0.0;
      if(challengerValid)
      {
         if(!m_championValid)
            promote = true;                       // primer candidato medido en OOS
         else if(m_championParams.fitness > FORGEAI_EPSILON)
         {
            requiredMinFitness = m_championParams.fitness * (1.0 + m_minImprovementPct);
            promote = (m_challengerParams.fitness >= requiredMinFitness);
         }
         else
         {
            // Metricas <= 0 (p.ej. Sharpe negativo): multiplicar por (1+mejora)
            // las vuelve MENOS exigentes. Se exige mejora absoluta sobre el origen.
            double margin = MathMax(FORGEAI_EPSILON, MathAbs(m_championParams.fitness)) * m_minImprovementPct;
            requiredMinFitness = m_championParams.fitness + margin;
            promote = (m_challengerParams.fitness >= requiredMinFitness);
         }
      }

      if(promote)
      {
         m_championParams.CopyFrom(m_challengerParams);
         m_championValid = true;
         m_upgradesCount++;

         // Update parameter current values
         for(int p = 0; p < m_paramCount; p++)
            m_paramDefs[p].currentVal = m_championParams.values[p];

         bestParamsOut.CopyFrom(m_championParams);
         PrintFormat("[ForgeAI CRuntimeOptimizer] PROMOTION ACCEPTED (#%d)! New OOS Fitness=%.4f (Champion OOS Fitness was %.4f)",
                     m_upgradesCount, m_challengerParams.fitness, m_championParams.fitness);
         return true;
      }

      // Rollback to Champion
      bestParamsOut.CopyFrom(m_championParams);
      PrintFormat("[ForgeAI CRuntimeOptimizer] ROLLBACK TO CHAMPION. Challenger OOS Fitness=%.4f did not beat threshold %.4f",
                  m_challengerParams.fitness, requiredMinFitness);
      return false;
   }

   // Accessors
   int GetParamCount() const { return m_paramCount; }
   int GetOptimizationsCount() const { return m_optimizationsCount; }
   int GetUpgradesCount() const { return m_upgradesCount; }

   bool IsChampionMeasured() const { return m_championValid; }

   bool GetChampionParams(SParamSet &outParams) const
   {
      if(m_paramCount <= 0) return false;
      outParams.CopyFrom(m_championParams);
      return true;
   }

   bool GetChallengerParams(SParamSet &outParams) const
   {
      if(m_paramCount <= 0 || ArraySize(m_challengerParams.values) == 0) return false;
      outParams.CopyFrom(m_challengerParams);
      return true;
   }

   //--- Reinicia el estado walk-forward (Champion = valores configurados).
   //--- Reinicia el estado walk-forward. El Champion vuelve a los valores
   //    ACEPTADOS actualmente (m_paramDefs[].currentVal): una promocion los
   //    actualiza a proposito, asi que Reset() limpia la MEDICION y los
   //    contadores, no deshace la promocion. Para volver a los valores
   //    iniciales hay que redefinir los parametros.
   void Reset()
   {
      m_optimizationsCount = 0;
      m_upgradesCount      = 0;
      m_championValid      = false;
      ArrayResize(m_championParams.values, m_paramCount);
      for(int i = 0; i < m_paramCount; i++)
         m_championParams.values[i] = m_paramDefs[i].currentVal;
      m_championParams.fitness     = 0.0;
      m_championParams.sharpe      = 0.0;
      m_championParams.sortino     = 0.0;
      m_championParams.profitFactor= 0.0;
      m_championParams.maxDrawdown = 0.0;
      m_championParams.netProfit   = 0.0;
      m_championParams.winRate     = 0.0;
      m_championParams.totalTrades = 0;
      ArrayFree(m_challengerParams.values);
   }

   void GetParamDefinition(int idx, SParamDefinition &outDef) const
   {
      if(idx >= 0 && idx < m_paramCount)
         outDef = m_paramDefs[idx];
   }

};

#endif // FORGEAI_RUNTIMEOPTIMIZER_MQH
