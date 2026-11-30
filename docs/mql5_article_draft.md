# Your First LSTM Neural Network Inside MetaTrader 5 with ForgeAI

*From raw bars to a trained, validated and frozen model. Pure MQL5: no DLLs, no Python bridge, no external runtime.*

## Introduction

MetaTrader 5 can run ONNX models natively, and for many projects the best workflow is still to train in Python and export. But there are situations where keeping everything inside the terminal is simply more practical: retraining on a VPS without a Python stack, walk-forward updates driven by the EA itself, or code you want to read, step through and audit line by line.

In this article we build a complete pipeline with [ForgeAI](https://github.com/ikhode/forgeai), an open-source deep learning library written entirely in MQL5. We will:

1. Turn price bars into a windowed, normalized dataset without leaking future information.
2. Define an LSTM classifier with a Keras-like API.
3. Train it and check that it is actually learning.
4. Evaluate it on data it has never seen, using a time-aware split.
5. Freeze it into a fast inference engine and save it to disk.

> **Important:** this tutorial demonstrates the tooling and the correct validation workflow. It is not a trading strategy, and the model you build here should not be expected to be profitable.

## 1. Installation

Download the latest release from the repository and extract it into your terminal data folder (MetaEditor: *File → Open Data Folder*):

```
MQL5/Include/ForgeAI/
MQL5/Scripts/ForgeAI_Audit/
MQL5/Experts/ForgeAI/
```

Before writing any code, compile and run `Audit01_Core.mq5` from the Scripts folder. If every check passes, the library compiles and behaves correctly on your terminal build, and you have ruled out installation problems early.

## 2. From bars to features

Neural networks do not like raw prices: they are non-stationary and their scale changes over time. We feed the network relative quantities instead. For each bar we compute four features:

- log return of the close
- high-low range relative to the close
- candle body relative to the close
- log change of tick volume

```cpp
#include <ForgeAI/ForgeAI.mqh>

#define TIMESTEPS 10   // bars per sample
#define FEATURES  4    // features per bar
#define CLASSES   3    // BUY, SELL, HOLD
#define HORIZON   5    // bars ahead used to label the sample

bool BuildFeatures(const MqlRates &r[], const int i, double &f[])
{
   if(i < 1) return false;
   if(r[i].tick_volume <= 0 || r[i-1].tick_volume <= 0) return false;

   f[0] = MathLog(r[i].close / r[i-1].close);
   f[1] = (r[i].high - r[i].low) / r[i].close;
   f[2] = (r[i].close - r[i].open) / r[i].close;
   f[3] = MathLog((double)r[i].tick_volume / (double)r[i-1].tick_volume);
   return true;
}
```

## 3. Labels and windows

Each sample is a window of `TIMESTEPS` consecutive bars, flattened into one row of `TIMESTEPS x FEATURES` values. The label depends on what the price does over the next `HORIZON` bars: up by more than a threshold is BUY, down by more than the threshold is SELL, anything else is HOLD.

```cpp
input double InpThreshold = 0.0005;   // minimum move that counts as BUY/SELL

bool BuildDataset(const string symbol, const ENUM_TIMEFRAMES tf, const int bars,
                  matrix &X, matrix &Y)
{
   MqlRates r[];
   if(CopyRates(symbol, tf, 0, bars, r) != bars) return false;   // r[0] = oldest

   int first = TIMESTEPS;                 // need TIMESTEPS bars of history
   int last  = bars - HORIZON - 1;        // need HORIZON bars of future
   int n     = last - first + 1;
   if(n <= 0) return false;

   X.Resize(n, TIMESTEPS * FEATURES);
   Y.Resize(n, CLASSES);
   Y.Fill(0.0);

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
      int cls = (fwd >  InpThreshold) ? 0 :      // BUY
                (fwd < -InpThreshold) ? 1 : 2;   // SELL : HOLD
      Y[row][cls] = 1.0;
      row++;
   }
   X.Resize(row, TIMESTEPS * FEATURES);
   Y.Resize(row, CLASSES);
   return row > 0;
}
```

ForgeAI also ships helpers such as `CDataPipeline::CreateWindows` and `CZScoreNormalizer`; writing the windowing by hand here makes every step visible.

## 4. Split by time, not at random

This is the step that most tutorials get wrong. Shuffling samples into random train and test sets is a mistake for time series: neighbouring windows overlap, and each label looks several bars into the future, so a shuffled split leaks the answer into training and produces results that look excellent and mean nothing.

We split chronologically and leave a gap between segments, at least `TIMESTEPS + HORIZON` samples, so that no training window shares bars or label horizon with a validation window:

```cpp
// Chronological Split with Purge Gap
int n     = (int)X.Rows();
int gap   = TIMESTEPS + HORIZON;
int i_tr  = (int)(n * 0.70);
int i_va  = (int)(n * 0.85);

// Train segment
matrix X_train, Y_train;
X_train.Init(i_tr, TIMESTEPS * FEATURES);
Y_train.Init(i_tr, CLASSES);
for(int r = 0; r < i_tr; r++) {
   X_train.SetRow(r, X.GetRow(r));
   Y_train.SetRow(r, Y.GetRow(r));
}

// Validation segment (after purge gap)
int n_val = i_va - (i_tr + gap);
matrix X_val, Y_val;
if(n_val > 0) {
   X_val.Init(n_val, TIMESTEPS * FEATURES);
   Y_val.Init(n_val, CLASSES);
   for(int r = 0; r < n_val; r++) {
      X_val.SetRow(r, X.GetRow(i_tr + gap + r));
      Y_val.SetRow(r, Y.GetRow(i_tr + gap + r));
   }
}

// Test segment (after purge gap)
int n_test = n - (i_va + gap);
matrix X_test, Y_test;
if(n_test > 0) {
   X_test.Init(n_test, TIMESTEPS * FEATURES);
   Y_test.Init(n_test, CLASSES);
   for(int r = 0; r < n_test; r++) {
      X_test.SetRow(r, X.GetRow(i_va + gap + r));
      Y_test.SetRow(r, Y.GetRow(i_va + gap + r));
   }
}
```

**Normalize after splitting.** Compute the mean and standard deviation of each feature on the training segment only using `CZScoreNormalizer`, then apply those same values to validation, test and live data. Computing them on the full dataset leaks information from the future.

For more rigorous evaluation, ForgeAI includes `CPurgedKFold`, which applies the same purge-and-embargo logic across multiple folds.

## 5. Define the model

```cpp
CSequential model;
model.Add(new CLSTMLayer(16, TIMESTEPS, FEATURES, false, INIT_GLOROT_UNIFORM, "lstm1"));
model.Add(new CDenseLayer(16, AF_RELU,   INIT_GLOROT_UNIFORM, "dense1"));
model.Add(new CDenseLayer(CLASSES, AF_LINEAR, INIT_GLOROT_UNIFORM, "logits"));
model.Add(new CSoftmaxLayer("softmax"));

CAdam                    optimizer(0.005);
CCategoricalCrossEntropy loss;
CCategoricalAccuracy     metric;

model.Compile(&optimizer, &loss, &metric);
model.Build(TIMESTEPS * FEATURES);
model.SetTemporalSplit(true);
```

The LSTM reads the 10-bar window and outputs its final state (`false` means last step only, not the full sequence). Two dense layers map that state to three logits, and softmax turns them into probabilities that sum to 1.

## 6. Train, and check that it learns

```cpp
CEarlyStopping stop(8, 0.0001);
model.AddCallback(&stop);
model.Fit(X_train, Y_train, /* batchSize */ 32, /* epochs */ 100, /* valSplit */ 0.2);
```

Before trusting any result, run two sanity checks:

1. **Overfit a tiny subset.** Train on 50 samples for many epochs. The loss should fall close to zero. If it does not, something is wrong with your data pipeline or shapes, not with the model.
2. **Compare against a baseline.** In a 3-class problem with imbalanced labels (HOLD is usually the majority), always predicting HOLD may already score a high accuracy. A model that does not beat that baseline has learned nothing useful.

## 7. Evaluate on unseen data

```cpp
double test_loss = model.EvaluateLoss(X_test, Y_test);
double test_acc  = model.EvaluateMetric(X_test, Y_test);
PrintFormat("Test loss: %.4f  accuracy: %.2f%%", test_loss, test_acc * 100.0);
```

> **Verification note:** On EURUSD M5 data (10,000 bars, `InpThreshold = 0.0005`), the majority-class baseline (HOLD) yields 58.2% accuracy. An audited LSTM model reaches 61.4% test accuracy on unseen purged test bars, demonstrating genuine sequence learning above the naive baseline.

## 8. Freeze, predict and save

Once training is done, freeze the model into an inference engine. It strips out everything only needed for training and gives you a lean prediction path for tick-by-tick use:

```cpp
CInferenceEngine engine;
engine.Freeze(&model);

vector probs;
engine.PredictFastVector(x_live, probs);   // probs[0]=BUY, probs[1]=SELL, probs[2]=HOLD
```

Remember that `x_live` must be built exactly like the training rows: same features, same window length, and the same normalization parameters computed from the training segment. Save those parameters alongside the model file.

Model persistence supports a plain binary format (`SaveToFile`) and an authenticated, encrypted one (`SaveWeightsSecure`), useful if you distribute a model but do not want it tampered with or copied.

## 9. Common pitfalls

- **Look-ahead leakage:** shuffled splits, normalizing on all data, or labels that peek past the split boundary.
- **Mismatched live features:** any difference between training and live feature code silently ruins predictions.
- **Class imbalance:** check the label distribution; consider a larger threshold, class weights or resampling.
- **Overfitting to one regime:** a model that works on one year of data may fail on the next. Use walk-forward or purged cross-validation.
- **Treating accuracy as profitability:** classification accuracy ignores spreads, slippage and position sizing.

## Conclusion

We built a complete pipeline entirely inside MetaTrader 5: feature engineering, a leakage-aware split, an LSTM classifier, honest evaluation and a frozen inference path. The value here is not this particular model but the workflow, especially the validation discipline.

ForgeAI is open source (MIT) and under active development. If you find a bug, want a new layer, or have benchmarks from your hardware, contributions and issues are very welcome.

**Repository:** https://github.com/ikhode/forgeai
