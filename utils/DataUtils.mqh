//+------------------------------------------------------------------+
//|                                                    DataUtils.mqh |
//|                         ForgeAI Deep Learning Framework for MQL5 |
//|                          https://github.com/ikhode/forgeai           |
//|                                          License: MIT             |
//+------------------------------------------------------------------+
#ifndef FORGEAI_DATAUTILS_MQH
#define FORGEAI_DATAUTILS_MQH

//+------------------------------------------------------------------+
//| Generador estandarizado y adaptable de nombres de archivo .bin  |
//| Si _Symbol o Period() están disponibles, se incluyen para evitar |
//| corrupción de contexto; si no están disponibles, se excluyen.    |
//+------------------------------------------------------------------+
inline string ForgeAI_GetBinaryFilename(const string prefix, const string symbol = "",
                                        ENUM_TIMEFRAMES tf = PERIOD_CURRENT, const ulong magic = 0) {
   string result = (prefix == "" || prefix == NULL) ? "ForgeAI_Model" : prefix;

   // 1. Determinar Simbolo (usar symbol si se paso, o _Symbol si esta disponible)
   string sym = symbol;
   if(sym == "" || sym == NULL) {
      sym = _Symbol;
   }

   if(sym != "" && sym != NULL) {
      result += "_" + sym;
   }

   // 2. Determinar Timeframe (usar tf si se paso, o Period() si esta disponible)
   ENUM_TIMEFRAMES period = tf;
   if(period == PERIOD_CURRENT) {
      period = (ENUM_TIMEFRAMES)Period();
   }

   if(period > 0) {
      string tfStr = EnumToString(period);
      if(tfStr != "" && tfStr != "PERIOD_CURRENT") {
         result += "_" + tfStr;
      }
   }

   // 3. Determinar Magic Number si aplica (> 0)
   if(magic > 0) {
      result += "_" + IntegerToString(magic);
   }

   // 4. Agregar extension .bin si no existe
   if(StringFind(result, ".bin") < 0) {
      result += ".bin";
   }

   return result;
}

void ShuffleIndices(int &idx[], int n) {
   // Un array no dimensionado provocaba "array out of range": se ajusta aqui.
   if(n < 0) n = 0;
   if(ArraySize(idx) < n) ArrayResize(idx, n);
   for(int i = n - 1; i > 0; i--) { int j = MathRand() % (i + 1); int t = idx[i]; idx[i] = idx[j]; idx[j] = t; }
}

void ArangeIndices(int &idx[], int n) {
   ArrayResize(idx, n); for(int i = 0; i < n; i++) idx[i] = i;
}

int TrainValSplit(int totalSamples, double valFraction = 0.2) {
   if(totalSamples <= 0) return 0;
   valFraction = MathMax(0.0, MathMin(0.9, valFraction));
   return (int)MathMax(1.0, MathMin((double)totalSamples, MathRound(totalSamples * (1.0 - valFraction))));
}

void CreateWindows(const double &series[], int windowSize,
                   double &X[], double &y[], int &samples) {
   int n = ArraySize(series);
   if(windowSize < 1 || n <= windowSize) { samples = 0; ArrayResize(X, 0); ArrayResize(y, 0); return; }
   samples = n - windowSize;
   ArrayResize(X, samples * windowSize); ArrayResize(y, samples);
   for(int i = 0; i < samples; i++) {
      for(int j = 0; j < windowSize; j++) X[i * windowSize + j] = series[i + j];
      y[i] = series[i + windowSize];
   }
}

#endif
