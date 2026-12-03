//+------------------------------------------------------------------+
//|                                          MultiClassLSTM_EA.mq5   |
//|                 Official ForgeAI example — MIT licence           |
//|                                https://github.com/ikhode/forgeai  |
//+------------------------------------------------------------------+
//|  The complete pipeline from the ForgeAI article, as a runnable EA:|
//|    1. bars -> 4 relative features per bar                         |
//|    2. windowed 3-class labels (BUY / SELL / HOLD)                 |
//|    3. chronological split with a purge gap (no look-ahead)        |
//|    4. z-score scaling fitted on the training segment only         |
//|    5. LSTM -> Dense -> Dense -> Softmax, trained in-terminal      |
//|    6. frozen inference on each new bar                            |
//|    7. model + scaler persisted together, reloaded on restart      |
//|                                                                  |
//|  This is a TEACHING TEMPLATE, not a strategy. It is deliberately   |
//|  simple, it takes at most one position at a time, and every order  |
//|  carries a stop loss and a take profit. A classifier that scores   |
//|  well can still lose money after spread, slippage and swap. Test   |
//|  it in the Strategy Tester before any live use.                    |
//+------------------------------------------------------------------+
#property copyright "ForgeAI"
#property link      "https://github.com/ikhode/forgeai"
#property version   "1.00"
#property description "Official ForgeAI example: LSTM 3-class classifier (BUY / SELL / HOLD)."
#property description "Trains inside the terminal, validates with a purge gap, and trades one position."
#property description "Educational template. Not a profitable strategy and not investment advice."

#include <ForgeAI/ForgeAI.mqh>
#include <Trade\Trade.mqh>

#define TIMESTEPS 10
#define FEATURES  4
#define CLASSES   3
#define HORIZON   5

//--- data -----------------------------------------------------------
input group "=== DATA ==="
input ENUM_TIMEFRAMES InpTimeframe   = PERIOD_H1;   // Working timeframe
input int             InpBars        = 5000;        // Bars to train on
input double          InpLabelThresh = 0.0008;      // Min |log return| that counts as BUY/SELL

//--- model ----------------------------------------------------------
input group "=== MODEL ==="
input int    InpLSTMUnits = 16;      // LSTM hidden units
input int    InpEpochs    = 40;      // Training epochs
input int    InpBatch     = 32;      // Batch size
input double InpLR        = 0.005;   // Learning rate
input int    InpPatience  = 6;       // Early-stopping patience

//--- trading --------------------------------------------------------
input group "=== TRADING (SL and TP are mandatory) ==="
input double InpLot           = 0.01;    // Fixed lot size
input int    InpStopPoints    = 300;     // Stop loss distance in points
input int    InpTakePoints    = 600;     // Take profit distance in points
input double InpMinConfidence = 0.60;    // Minimum class probability to trade
input int    InpMagic         = 20261203;// Magic number

//--- misc -----------------------------------------------------------
input group "=== MISC ==="
input bool InpRetrainOnStart = true;  // Retrain on every init (false = load saved model)
input bool InpVerbose        = true;  // Print training progress

//--- globals --------------------------------------------------------
CSequential        *gModel   = NULL;
CInferenceEngine    gEngine;
COutOfSampleScaler  gScaler;
CTrade              gTrade;
bool                gReady   = false;
bool                gValidated = false;   // true only if the model beat the baseline
datetime            gLastBar = 0;

#define MODEL_FILE  "ForgeAI_MC_model.bin"
#define SCALER_FILE "ForgeAI_MC_scaler.bin"

//+------------------------------------------------------------------+
//| Small helpers                                                    |
//+------------------------------------------------------------------+
double PointSize(void)      { return SymbolInfoDouble(_Symbol, SYMBOL_POINT); }
int    StopsLevelPoints(void) { return (int)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL); }

double NormalizeVolume(const double requested)
  {
   double vmin  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double vmax  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double vstep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(vstep <= 0.0) vstep = 0.01;
   double vol = MathFloor(requested / vstep) * vstep;
   if(vol < vmin) vol = vmin;
   if(vol > vmax) vol = vmax;
   return NormalizeDouble(vol, 8);
  }

//+------------------------------------------------------------------+
//| Section 2 of the article: four relative features per bar          |
//+------------------------------------------------------------------+
bool BuildFeatures(const MqlRates &r[], const int i, double &f[])
  {
   if(i < 1) return false;
   if(r[i].tick_volume <= 0 || r[i - 1].tick_volume <= 0) return false;

   f[0] = MathLog(r[i].close / r[i - 1].close);
   f[1] = (r[i].high - r[i].low) / r[i].close;
   f[2] = (r[i].close - r[i].open) / r[i].close;
   f[3] = MathLog((double)r[i].tick_volume / (double)r[i - 1].tick_volume);
   return true;
  }

//+------------------------------------------------------------------+
//| Section 3: windows and labels                                    |
//+------------------------------------------------------------------+
bool BuildDataset(const string symbol, const ENUM_TIMEFRAMES tf, const int bars,
                  matrix &X, matrix &Y, datetime &stamps[])
  {
   MqlRates r[];
   if(CopyRates(symbol, tf, 0, bars, r) != bars) return false;   // r[0] = oldest

   int first = TIMESTEPS;
   int last  = bars - HORIZON - 1;
   int n     = last - first + 1;
   if(n <= 0) return false;

   X.Resize((ulong)n, TIMESTEPS * FEATURES);
   Y.Resize((ulong)n, CLASSES);
   Y.Fill(0.0);
   ArrayResize(stamps, n);

   int row = 0;
   for(int i = first; i <= last; i++)
     {
      bool ok = true;
      for(int t = 0; t < TIMESTEPS && ok; t++)
        {
         double f[FEATURES];
         ok = BuildFeatures(r, i - TIMESTEPS + 1 + t, f);
         if(ok)
            for(int k = 0; k < FEATURES; k++)
               X[row][t * FEATURES + k] = f[k];
        }
      if(!ok) continue;

      double fwd = MathLog(r[i + HORIZON].close / r[i].close);
      int cls = (fwd >  InpLabelThresh) ? 0 :
                (fwd < -InpLabelThresh) ? 1 : 2;
      Y[row][cls] = 1.0;
      stamps[row] = r[i].time;
      row++;
     }

   X.Resize((ulong)row, TIMESTEPS * FEATURES);
   Y.Resize((ulong)row, CLASSES);
   ArrayResize(stamps, row);
   return row > 0;
  }

//+------------------------------------------------------------------+
//| Section 4: chronological split with a purge gap                   |
//+------------------------------------------------------------------+
void CopyRows(const matrix &src, const int from, const int count, matrix &dst)
  {
   dst.Init((ulong)MathMax(count, 0), src.Cols());
   for(int r = 0; r < count; r++)
      dst.Row(src.Row(from + r), (ulong)r);
  }

void SplitChronological(const matrix &X, const matrix &Y,
                        matrix &Xtr, matrix &Ytr,
                        matrix &Xva, matrix &Yva,
                        matrix &Xte, matrix &Yte)
  {
   int n    = (int)X.Rows();
   int gap  = TIMESTEPS + HORIZON;
   int i_tr = (int)(n * 0.70);
   int i_va = (int)(n * 0.85);

   CopyRows(X, 0, i_tr, Xtr);
   CopyRows(Y, 0, i_tr, Ytr);

   int n_va = i_va - (i_tr + gap);
   if(n_va > 0)
     {
      CopyRows(X, i_tr + gap, n_va, Xva);
      CopyRows(Y, i_tr + gap, n_va, Yva);
     }

   int n_te = n - (i_va + gap);
   if(n_te > 0)
     {
      CopyRows(X, i_va + gap, n_te, Xte);
      CopyRows(Y, i_va + gap, n_te, Yte);
     }
  }

//+------------------------------------------------------------------+
//| Scaler persistence (mean and std must travel with the weights)    |
//+------------------------------------------------------------------+
bool SaveScaler(const string fname)
  {
   vector mean = gScaler.Mean();
   vector std  = gScaler.Std();
   if(mean.Size() == 0) return false;

   int h = FileOpen(fname, FILE_WRITE | FILE_BIN);
   if(h == INVALID_HANDLE) return false;

   int n = (int)mean.Size();
   FileWriteInteger(h, n, INT_VALUE);
   for(int i = 0; i < n; i++) FileWriteDouble(h, mean[i]);
   for(int i = 0; i < n; i++) FileWriteDouble(h, std[i]);
   FileClose(h);
   return true;
  }

bool LoadScaler(const string fname)
  {
   int h = FileOpen(fname, FILE_READ | FILE_BIN);
   if(h == INVALID_HANDLE) return false;

   int n = FileReadInteger(h, INT_VALUE);
   if(n <= 0 || n != TIMESTEPS * FEATURES)
     {
      FileClose(h);
      return false;
     }

   vector mean, std;
   mean.Init((ulong)n);
   std.Init((ulong)n);
   for(int i = 0; i < n; i++) mean[i] = FileReadDouble(h);
   for(int i = 0; i < n; i++) std[i]  = FileReadDouble(h);
   FileClose(h);
   return gScaler.SetMeanStd(mean, std);
  }

//+------------------------------------------------------------------+
//| Train, evaluate on unseen bars, freeze for inference              |
//+------------------------------------------------------------------+
bool TrainModel(void)
  {
   matrix X, Y;
   datetime stamps[];
   if(!BuildDataset(_Symbol, InpTimeframe, InpBars, X, Y, stamps))
     {
      Print("ForgeAI: not enough history to build a dataset.");
      return false;
     }

   //--- refuse to train on a non-monotonic timeline
   if(!CDataPipelineUtils::AssertNoLookAheadTime(stamps))
     {
      Print("ForgeAI: timestamps are not monotonic, refusing to train.");
      return false;
     }

   matrix Xtr, Ytr, Xva, Yva, Xte, Yte;
   SplitChronological(X, Y, Xtr, Ytr, Xva, Yva, Xte, Yte);
   if(Xtr.Rows() == 0 || Xte.Rows() == 0)
     {
      Print("ForgeAI: split produced an empty segment.");
      return false;
     }

   //--- scaling fitted on the training segment ONLY
   if(!gScaler.Fit(Xtr)) return false;
   gScaler.Transform(Xtr);
   if(Xva.Rows() > 0) gScaler.Transform(Xva);
   gScaler.Transform(Xte);

   //--- model
   if(gModel != NULL) { delete gModel; gModel = NULL; }
   gModel = new CSequential();
   gModel.SetVerbose(InpVerbose);
   gModel.Add(new CLSTMLayer(InpLSTMUnits, TIMESTEPS, FEATURES, false, INIT_GLOROT_UNIFORM, "lstm1"));
   gModel.Add(new CDenseLayer(InpLSTMUnits, AF_RELU, INIT_GLOROT_UNIFORM, "dense1"));
   gModel.Add(new CDenseLayer(CLASSES, AF_LINEAR, INIT_GLOROT_UNIFORM, "logits"));
   gModel.Add(new CSoftmaxLayer("softmax"));
   gModel.Compile(new CAdam(InpLR), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());
   gModel.Build(TIMESTEPS * FEATURES);
   gModel.SetTemporalSplit(true);
   gModel.AddCallback(new CEarlyStopping(InpPatience, 1e-4));

   gModel.Fit(Xtr, Ytr, InpBatch, InpEpochs, 0.2);

   //--- honest reporting: always compare against the majority-class baseline
   double acc  = gModel.EvaluateMetric(Xte, Yte);
   double loss = gModel.EvaluateLoss(Xte, Yte);

   int counts[CLASSES];
   ArrayInitialize(counts, 0);
   for(ulong r = 0; r < Yte.Rows(); r++)
     {
      int best = 0;
      for(int c = 1; c < CLASSES; c++)
         if(Yte[r][c] > Yte[r][best]) best = c;
      counts[best]++;
     }
   int majority = MathMax(counts[0], MathMax(counts[1], counts[2]));
   double baseline = (Yte.Rows() > 0) ? (double)majority / (double)Yte.Rows() : 0.0;

   PrintFormat("ForgeAI | test loss %.4f | accuracy %.2f%% | majority-class baseline %.2f%% | edge %+.2f pp",
               loss, acc * 100.0, baseline * 100.0, (acc - baseline) * 100.0);
   PrintFormat("ForgeAI | labels: BUY=%d SELL=%d HOLD=%d (test segment)",
               counts[0], counts[1], counts[2]);

   if(acc <= baseline)
     {
      gValidated = false;
      Print("ForgeAI | WARNING: the model did not beat the majority-class baseline. "
            "Trading is DISABLED. Tune the threshold, the features or the horizon.");
     }
   else
      gValidated = true;

   //--- freeze
   if(!gEngine.Freeze(gModel))
     {
      Print("ForgeAI: Freeze() failed.");
      return false;
     }

   //--- persist weights + scaler
   if(!gModel.SaveWeights(MODEL_FILE, false))
      PrintFormat("ForgeAI: could not save %s", MODEL_FILE);
   if(!SaveScaler(SCALER_FILE))
      PrintFormat("ForgeAI: could not save %s", SCALER_FILE);

   return true;
  }

//+------------------------------------------------------------------+
//| Load a previously trained model and its scaler                    |
//+------------------------------------------------------------------+
bool LoadModel(void)
  {
   if(gModel != NULL) { delete gModel; gModel = NULL; }
   gModel = new CSequential();
   gModel.SetVerbose(false);
   gModel.Add(new CLSTMLayer(InpLSTMUnits, TIMESTEPS, FEATURES, false, INIT_GLOROT_UNIFORM, "lstm1"));
   gModel.Add(new CDenseLayer(InpLSTMUnits, AF_RELU, INIT_GLOROT_UNIFORM, "dense1"));
   gModel.Add(new CDenseLayer(CLASSES, AF_LINEAR, INIT_GLOROT_UNIFORM, "logits"));
   gModel.Add(new CSoftmaxLayer("softmax"));
   gModel.Compile(new CAdam(InpLR), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());
   gModel.Build(TIMESTEPS * FEATURES);

   if(!gModel.LoadWeights(MODEL_FILE)) return false;
   if(!LoadScaler(SCALER_FILE))        return false;
   if(!gEngine.Freeze(gModel))         return false;

   //--- Re-validate the loaded model on a fresh hold-out segment. A model that
   //--- cannot beat the majority class must not trade, no matter how it was
   //--- saved, and a persisted file is not proof that it was ever validated.
   matrix X, Y;
   datetime stamps[];
   if(BuildDataset(_Symbol, InpTimeframe, InpBars, X, Y, stamps))
     {
      matrix Xtr, Ytr, Xva, Yva, Xte, Yte;
      SplitChronological(X, Y, Xtr, Ytr, Xva, Yva, Xte, Yte);
      if(Xte.Rows() > 0)
        {
         gScaler.Transform(Xte);
         double acc = gModel.EvaluateMetric(Xte, Yte);

         int counts[CLASSES];
         ArrayInitialize(counts, 0);
         for(ulong r = 0; r < Yte.Rows(); r++)
           {
            int best = 0;
            for(int c = 1; c < CLASSES; c++)
               if(Yte[r][c] > Yte[r][best]) best = c;
            counts[best]++;
           }
         int majority = MathMax(counts[0], MathMax(counts[1], counts[2]));
         double baseline = (Yte.Rows() > 0) ? (double)majority / (double)Yte.Rows() : 0.0;

         gValidated = (acc > baseline);
         PrintFormat("ForgeAI | loaded model re-check: accuracy %.2f%% vs baseline %.2f%% -> trading %s",
                     acc * 100.0, baseline * 100.0, gValidated ? "ENABLED" : "DISABLED");
        }
     }

   return true;
  }

//+------------------------------------------------------------------+
//| Build the live input vector from the most recent closed bars      |
//+------------------------------------------------------------------+
bool BuildLiveVector(vector &x)
  {
   MqlRates r[];
   int need = TIMESTEPS + 1;
   if(CopyRates(_Symbol, InpTimeframe, 0, need, r) != need) return false;

   x.Init((ulong)(TIMESTEPS * FEATURES));
   for(int t = 0; t < TIMESTEPS; t++)
     {
      double f[FEATURES];
      if(!BuildFeatures(r, t + 1, f)) return false;
      for(int k = 0; k < FEATURES; k++)
         x[t * FEATURES + k] = f[k];
     }
   return true;
  }

//+------------------------------------------------------------------+
//| Position helpers, always filtered by symbol and magic             |
//+------------------------------------------------------------------+
int OwnPositionDirection(void)
  {
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      return (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) ? 1 : -1;
     }
   return 0;
  }

void CloseOwnPositions(void)
  {
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      if(!gTrade.PositionClose(ticket))
         PrintFormat("ForgeAI | close failed on #%I64u: retcode=%d %s",
                     ticket, gTrade.ResultRetcode(), gTrade.ResultComment());
     }
  }

bool OpenTrade(const int dir)
  {
   double point  = PointSize();
   int    stops  = StopsLevelPoints();
   double slDist = MathMax((double)InpStopPoints, (double)(stops + 1)) * point;
   double tpDist = MathMax((double)InpTakePoints, (double)(stops + 1)) * point;

   double ask    = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid    = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double price  = (dir > 0) ? ask : bid;
   int    digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);

   double sl = (dir > 0) ? price - slDist : price + slDist;
   double tp = (dir > 0) ? price + tpDist : price - tpDist;
   sl = NormalizeDouble(sl, digits);
   tp = NormalizeDouble(tp, digits);

   double vol = NormalizeVolume(InpLot);
   bool ok = (dir > 0) ? gTrade.Buy(vol, _Symbol, 0.0, sl, tp, "ForgeAI MC")
                       : gTrade.Sell(vol, _Symbol, 0.0, sl, tp, "ForgeAI MC");
   if(!ok)
      PrintFormat("ForgeAI | order rejected: retcode=%d %s",
                  gTrade.ResultRetcode(), gTrade.ResultComment());
   return ok;
  }

//+------------------------------------------------------------------+
//| OnInit                                                           |
//+------------------------------------------------------------------+
int OnInit(void)
  {
   if(InpBars < TIMESTEPS + HORIZON + 50)
     {
      Print("ForgeAI: InpBars is too small for the window and horizon.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpStopPoints <= 0 || InpTakePoints <= 0)
     {
      Print("ForgeAI: this example requires a stop loss and a take profit.");
      return INIT_PARAMETERS_INCORRECT;
     }

   gTrade.SetExpertMagicNumber(InpMagic);
   gTrade.SetDeviationInPoints(20);
   gTrade.SetTypeFillingBySymbol(_Symbol);

   ForgeAI_SetSeed(20261203);

   gReady = InpRetrainOnStart ? TrainModel() : LoadModel();
   if(!gReady)
     {
      Print("ForgeAI: model not ready. Set InpRetrainOnStart=true to train from scratch.");
      return INIT_FAILED;
     }

   return INIT_SUCCEEDED;
  }

//+------------------------------------------------------------------+
//| OnDeinit                                                         |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   if(gModel != NULL) { delete gModel; gModel = NULL; }
  }

//+------------------------------------------------------------------+
//| OnTick — one decision per closed bar                             |
//+------------------------------------------------------------------+
void OnTick(void)
  {
   if(!gReady) return;

   //--- The model only trades if it beat the majority-class baseline on unseen
   //--- bars. A classifier that cannot beat "always predict HOLD" has no edge.
   if(!gValidated) return;

   datetime barTime = iTime(_Symbol, InpTimeframe, 0);
   if(barTime == gLastBar) return;
   gLastBar = barTime;

   if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) || !MQLInfoInteger(MQL_TRADE_ALLOWED)) return;
   if(SymbolInfoInteger(_Symbol, SYMBOL_TRADE_MODE) != SYMBOL_TRADE_MODE_FULL) return;

   vector x;
   if(!BuildLiveVector(x)) return;
   if(!gScaler.TransformVector(x)) return;

   vector probs;
   if(!gEngine.PredictFastVector(x, probs)) return;
   if(probs.Size() != CLASSES) return;

   int best = 0;
   for(int c = 1; c < CLASSES; c++)
      if(probs[c] > probs[best]) best = c;

   int    signal = (best == 0) ? 1 : (best == 1) ? -1 : 0;
   double conf   = probs[best];
   int    current = OwnPositionDirection();

   if(InpVerbose)
      PrintFormat("ForgeAI | p(BUY)=%.3f p(SELL)=%.3f p(HOLD)=%.3f -> signal=%d conf=%.3f",
                  probs[0], probs[1], probs[2], signal, conf);

   //--- no position: open only on a confident directional call
   if(current == 0)
     {
      if(signal != 0 && conf >= InpMinConfidence)
         OpenTrade(signal);
      return;
     }

   //--- position open: close on an opposite confident call, otherwise hold.
   //--- The stop loss and take profit do the rest; this is not a grid.
   if(signal != 0 && signal != current && conf >= InpMinConfidence)
     {
      CloseOwnPositions();
      OpenTrade(signal);
     }
  }
//+------------------------------------------------------------------+
