//+------------------------------------------------------------------+
//|                                     KNNQLearningSignalEA.mq5     |
//|                         ForgeAI Deep Learning Framework for MQL5 |
//|               Ejemplo de EA usando Reinforcement Learning KNN    |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Framework"
#property link      "https://github.com/ikhode/forgeai"
#property version   "1.00"
#property description "EA Autónomo con Reinforcement Learning continuo (KNN Q-Learning)"

#include <ForgeAI/ForgeAI.mqh>
#include <Trade/Trade.mqh>

//--- Parámetros de Entrada
input group "=== Configuración de Q-Learning (RL) ==="
input int    InpKNeighbors        = 5;        // Número de vecinos KNN (K)
input int    InpMaxMemoryNodes    = 1000;     // Capacidad máxima de memoria de estados
input double InpAlpha             = 0.10;     // Tasa de aprendizaje (Alpha)
input double InpGamma             = 0.95;     // Factor de descuento (Gamma)
input double InpEpsilon           = 0.15;     // Tasa de exploración inicial (Epsilon)
input double InpEpsilonMin        = 0.02;     // Exploración mínima (Epsilon Min)
input double InpNoveltyThreshold  = 0.05;     // Umbral de novedad de estado

input group "=== Gestión de Operaciones ==="
input double InpLotSize           = 0.1;      // Lote fijo
input int    InpStopLossPips      = 200;      // Stop Loss en pips
input int    InpTakeProfitPips    = 400;      // Take Profit en pips
input ulong  InpMagicNumber       = 777999;   // Magic Number

//--- Variables Globales
CTrade          g_trade;
CKNNQLearning   g_rl_agent;
int             g_handle_rsi;
int             g_handle_atr;
double          g_last_state[3];
int             g_last_action = 0; // 0=HOLD, 1=BUY, 2=SELL
bool            g_has_active_state = false;
datetime        g_last_bar_time = 0;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
   g_trade.SetExpertMagicNumber(InpMagicNumber);

   // Inicializar handles de indicadores (RSI 14, ATR 14)
   g_handle_rsi = iRSI(_Symbol, _Period, 14, PRICE_CLOSE);
   g_handle_atr = iATR(_Symbol, _Period, 14);

   if(g_handle_rsi == INVALID_HANDLE || g_handle_atr == INVALID_HANDLE) {
      Print("Error al crear handles de indicadores.");
      return INIT_FAILED;
   }

   // Inicializar el agente RL con 3 características: [RSI_norm, Return_norm, ATR_norm]
   if(!g_rl_agent.Init(3, 3, InpKNeighbors, InpMaxMemoryNodes)) {
      Print("Error al inicializar agente KNN Q-Learning.");
      return INIT_FAILED;
   }

   g_rl_agent.SetAlpha(InpAlpha);
   g_rl_agent.SetGamma(InpGamma);
   g_rl_agent.SetEpsilon(InpEpsilon);
   g_rl_agent.SetEpsilonMin(InpEpsilonMin);
   g_rl_agent.SetNoveltyThreshold(InpNoveltyThreshold);

   // Intentar cargar memoria previa si existe
   string file_name = StringFormat("ForgeAI_KNNQ_%s_%s.bin", _Symbol, EnumToString(_Period));
   g_rl_agent.Load(file_name);

   PrintFormat("ForgeAI KNN Q-Learning EA iniciado | Estado Dim=3 | Nodos Memoria=%d | Epsilon=%.2f",
               g_rl_agent.GetNodeCount(), g_rl_agent.GetEpsilon());
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   string file_name = StringFormat("ForgeAI_KNNQ_%s_%s.bin", _Symbol, EnumToString(_Period));
   g_rl_agent.Save(file_name);
   PrintFormat("ForgeAI KNN Q-Learning EA finalizado | Memoria guardada (%d nodos).", g_rl_agent.GetNodeCount());
}

//+------------------------------------------------------------------+
//| Extraer vector de características del estado continuo             |
//+------------------------------------------------------------------+
bool GetCurrentState(double &state[])
{
   double rsi_val[1], atr_val[1], close_val[2];
   if(CopyBuffer(g_handle_rsi, 0, 1, 1, rsi_val) <= 0) return false;
   if(CopyBuffer(g_handle_atr, 0, 1, 1, atr_val) <= 0) return false;
   if(CopyClose(_Symbol, _Period, 1, 2, close_val) < 2) return false;

   ArrayResize(state, 3);
   // Feature 0: RSI normalizado entre [0, 1]
   state[0] = rsi_val[0] / 100.0;

   // Feature 1: Retorno porcentual de la vela anterior normalizado
   double ret = (close_val[1] - close_val[0]) / (close_val[0] + 1e-6);
   state[1] = MathMax(-0.05, MathMin(0.05, ret)) * 20.0; // Escalado [-1, 1]

   // Feature 2: ATR relativo respecto al precio normalizado
   double atr_rel = atr_val[0] / (close_val[1] + 1e-6);
   state[2] = MathMax(0.0, MathMin(0.01, atr_rel)) * 100.0;

   return true;
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   // Operar únicamente al cierre/apertura de cada vela
   datetime current_bar = iTime(_Symbol, _Period, 0);
   if(current_bar == g_last_bar_time) return;
   g_last_bar_time = current_bar;

   double current_state[];
   if(!GetCurrentState(current_state)) return;

   // 1. Si teníamos un estado y acción previa, calcular la recompensa y actualizar Bellman TD
   if(g_has_active_state) {
      double reward = 0.0;

      // Calcular beneficio/pérdida flotante o realizado como recompensa
      double close_arr[2];
      CopyClose(_Symbol, _Period, 1, 2, close_arr);
      double pips_change = (close_arr[1] - close_arr[0]) / _Point;

      if(g_last_action == 1) { // BUY
         reward = pips_change / (InpStopLossPips > 0 ? InpStopLossPips : 100.0);
      }
      else if(g_last_action == 2) { // SELL
         reward = -pips_change / (InpStopLossPips > 0 ? InpStopLossPips : 100.0);
      }
      else { // HOLD
         reward = -0.01; // Ligera penalización por inactividad
      }

      // Actualización de Bellman TD en la memoria del agente RL
      g_rl_agent.Update(g_last_state, g_last_action, reward, current_state, false);
   }

   // 2. Seleccionar nueva acción basada en el estado actual
   int action = g_rl_agent.SelectAction(current_state, RL_POLICY_EPSILON_GREEDY);

   // 3. Ejecutar acción de trading
   int total_pos = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--) {
      if(PositionGetSymbol(i) == _Symbol && PositionGetInteger(POSITION_MAGIC) == InpMagicNumber) {
         total_pos++;
      }
   }

   if(action == 1 && total_pos == 0) { // BUY
      double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      double sl = ask - InpStopLossPips * _Point;
      double tp = ask + InpTakeProfitPips * _Point;
      g_trade.Buy(InpLotSize, _Symbol, ask, sl, tp, "ForgeAI KNN-RL BUY");
   }
   else if(action == 2 && total_pos == 0) { // SELL
      double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      double sl = bid + InpStopLossPips * _Point;
      double tp = bid - InpTakeProfitPips * _Point;
      g_trade.Sell(InpLotSize, _Symbol, bid, sl, tp, "ForgeAI KNN-RL SELL");
   }

   // 4. Guardar estado actual para la siguiente transición Bellman
   ArrayCopy(g_last_state, current_state);
   g_last_action = action;
   g_has_active_state = true;
}
