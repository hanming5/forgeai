//+------------------------------------------------------------------+
//|  SimpleSignalEA.mq5 — Example EA using ForgeAI for trade signals |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Example"
#property version   "1.2"
#include <ForgeAI/ForgeAI.mqh>
#include <Trade\Trade.mqh>

input group "=== MODEL CONFIG ==="
input int    InpWindowSize  = 20;
input int    InpHiddenUnits = 64;
input double InpDropout     = 0.2;
input double InpLR          = 0.001;
input int    InpEpochs      = 50;
input int    InpLookback    = 500;

input group "=== TRADING CONFIG ==="
input double InpLotSize     = 0.01;
input double InpThreshold   = 0.55;
input int    InpMagic       = 202501;

input group "=== DYNAMIC TS (CONFIDENCE BASED) ==="
input int    InpTSPoints      = 300;   // Distancia del Trailing Stop en Puntos
input double InpDropThreshold = 0.05;  // Activar TS si la confianza cae esta cantidad
input double InpRiseThreshold = 0.03;  // Retirar SL/TS si la confianza sube esta cantidad

CSequential        *gModel;
CMinMaxNormalizer   gNorm;
CTrade              gTrade;
CDatabaseManager    gDB;
bool                gTrained = false;

// Tracking state for Confidence-based TS
double gPeakConfidence = 0;
double gLastConfidence = 0;
bool   gTSActive = false;

//+------------------------------------------------------------------+
//| OnInit                                                           |
//+------------------------------------------------------------------+
int OnInit() {
   gModel = new CSequential();
   gModel.Add(new CDenseLayer(InpHiddenUnits, ACTIVATION_RELU));
   gModel.Add(new CDropoutLayer(InpDropout));
   gModel.Add(new CDenseLayer(32, ACTIVATION_RELU));
   gModel.Add(new CDenseLayer(1,  ACTIVATION_SIGMOID));
   gModel.Compile(new CAdam(InpLR), new CBinaryCrossEntropy(), new CAccuracy());
   gModel.Build(InpWindowSize);
   gModel.AddCallback(new CEarlyStopping(10, 1e-4));
   
   gTrade.SetExpertMagicNumber(InpMagic);
   
   if(gDB.Init("ForgeAI_SimpleEA.db")) {
      double val;
      if(gDB.LoadState(_Symbol+"_PeakConf", val)) gPeakConfidence = val;
      if(gDB.LoadState(_Symbol+"_TSActive", val)) gTSActive = (val > 0.5);
   }
   
   TrainModel();
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| TrainModel                                                       |
//+------------------------------------------------------------------+
void TrainModel() {
   int bars = InpLookback + InpWindowSize + 1;
   double closes[];
   if(CopyClose(_Symbol, PERIOD_CURRENT, 0, bars, closes) <= 0) {
      Print("[EA] Not enough bars."); return;
   }
   ArrayReverse(closes);
   gNorm.Fit(closes, ArraySize(closes));
   double nc[]; ArrayCopy(nc, closes);
   gNorm.TransformArray(nc, ArraySize(nc));

   int samples = ArraySize(nc) - InpWindowSize - 1;
   if(samples <= 0) {
      Print("[EA] Error: Not enough data to create windows.");
      return;
   }
   
   // Declaracion de matrices MQL5 nativas
   matrix X; X.Init((ulong)samples, (ulong)InpWindowSize);
   matrix y; y.Init((ulong)samples, 1);
   
   // Poblar matrices
   for(int i=0; i<samples; i++) {
      for(int j=0; j<InpWindowSize; j++) {
         X[i][j] = nc[i + j];
      }
      y[i][0] = (nc[i + InpWindowSize] > nc[i + InpWindowSize - 1]) ? 1.0 : 0.0;
   }

   PrintFormat("[EA] Training on %d samples using native MQL5 matrix...", samples);
   gModel.Fit(X, y, 32, InpEpochs, 0.2);
   gTrained = true;
}

//+------------------------------------------------------------------+
//| GetCurrentSignal                                                 |
//+------------------------------------------------------------------+
double GetCurrentSignal() {
   double closes[];
   if(CopyClose(_Symbol, PERIOD_CURRENT, 0, InpWindowSize, closes) <= 0) return -1;
   ArrayReverse(closes);
   
   // Inferencia de alta velocidad con vector nativo
   vector features; features.Init((ulong)InpWindowSize);
   for(int i=0; i<InpWindowSize; i++) {
      features[i] = gNorm.Transform(closes[i]);
   }
   return gModel.Predict(features);
}

//+------------------------------------------------------------------+
//| OnTick                                                           |
//+------------------------------------------------------------------+
void OnTick() {
   if(!gTrained) return;
   
   // 1. Gestión dinámica de posiciones según confianza (Cada Tick)
   if(PositionSelect(_Symbol) && PositionGetInteger(POSITION_MAGIC) == InpMagic) {
      double signal = GetCurrentSignal();
      if(signal != -1) ManageConfidenceTS(signal);
   } else {
      // Reiniciar tracking si no hay posición propia
      gPeakConfidence = 0;
      gLastConfidence = 0;
      gTSActive = false;
   }
   
   // 2. Lógica de entrada (Solo en Nueva Barra)
   if(!IsNewBar()) return;
   
   if(PositionsTotal() == 0) {
      double signal = GetCurrentSignal();
      if(signal == -1) return;
      if(signal > InpThreshold) OpenTrade(ORDER_TYPE_BUY);
      else if(signal < (1.0-InpThreshold)) OpenTrade(ORDER_TYPE_SELL);
   }
}

//+------------------------------------------------------------------+
//| ManageConfidenceTS                                               |
//+------------------------------------------------------------------+
void ManageConfidenceTS(double signal) {
   ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
   double conf = (type == POSITION_TYPE_BUY) ? signal : (1.0 - signal);
   
   // Inicializar pico si es la primera vez
   if(gPeakConfidence == 0) gPeakConfidence = conf;
   else gPeakConfidence = MathMax(gPeakConfidence, conf);
   
   // A. ACTIVAR TS: Cuando la confianza disminuye notablemente
   if(!gTSActive && conf < gPeakConfidence - InpDropThreshold) {
      gTSActive = true;
      gDB.SaveState(_Symbol+"_TSActive", 1.0);
      PrintFormat("[EA] Confianza disminuyó (%.4f < %.4f). Activando Trailing Stop.", conf, gPeakConfidence);
   }
   
   // B. RETIRAR TS y SL: Cuando la confianza vuelve a subir a favor
   if(gTSActive && conf > gLastConfidence + InpRiseThreshold) {
      gTSActive = false;
      gDB.SaveState(_Symbol+"_TSActive", 0.0);
      gPeakConfidence = conf; // Resetear pico al nivel actual
      gDB.SaveState(_Symbol+"_PeakConf", gPeakConfidence);
      if(gTrade.PositionModify(_Symbol, 0, 0))
         PrintFormat("[EA] Confianza se recuperó (%.4f > %.4f). Retirando SL/TS.", conf, gLastConfidence);
   }
   
   // C. APLICAR TRAILING: Si está activo, mover el SL
   if(gTSActive) {
      ApplyTrailing(type);
   }
   
   if(gPeakConfidence != gLastConfidence) gDB.SaveState(_Symbol+"_PeakConf", gPeakConfidence);
   gLastConfidence = conf;
}

//+------------------------------------------------------------------+
//| ApplyTrailing                                                    |
//+------------------------------------------------------------------+
void ApplyTrailing(ENUM_POSITION_TYPE type) {
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double currentSL = PositionGetDouble(POSITION_SL);
   
   if(type == POSITION_TYPE_BUY) {
      double newSL = NormalizeDouble(bid - InpTSPoints * _Point, _Digits);
      if(newSL > currentSL + _Point || currentSL == 0) {
         if(!gTrade.PositionModify(_Symbol, newSL, 0))
            Print("[EA] Error modificando Buy SL: ", GetLastError());
      }
   } else {
      double newSL = NormalizeDouble(ask + InpTSPoints * _Point, _Digits);
      if(newSL < currentSL - _Point || currentSL == 0) {
         if(!gTrade.PositionModify(_Symbol, newSL, 0))
            Print("[EA] Error modificando Sell SL: ", GetLastError());
      }
   }
}

//+------------------------------------------------------------------+
//| IsNewBar                                                         |
//+------------------------------------------------------------------+
bool IsNewBar() {
   static datetime lastBar=0;
   datetime cur=iTime(_Symbol,PERIOD_CURRENT,0);
   if(cur!=lastBar){lastBar=cur;return true;} return false;
}

//+------------------------------------------------------------------+
//| OpenTrade                                                        |
//+------------------------------------------------------------------+
void OpenTrade(ENUM_ORDER_TYPE type) {
   double price = (type==ORDER_TYPE_BUY)?SymbolInfoDouble(_Symbol,SYMBOL_ASK):SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double signal = GetCurrentSignal();
   if(type == ORDER_TYPE_BUY) {
      if(gTrade.Buy(InpLotSize, _Symbol, price, 0, 0))
         gDB.LogTrade(gTrade.ResultOrder(), _Symbol, signal, price);
   } else {
      if(gTrade.Sell(InpLotSize, _Symbol, price, 0, 0))
         gDB.LogTrade(gTrade.ResultOrder(), _Symbol, 1.0 - signal, price);
   }
}

//+------------------------------------------------------------------+
//| OnDeinit                                                         |
//+------------------------------------------------------------------+
void OnDeinit(const int reason){if(gModel){delete gModel;gModel=NULL;}}
