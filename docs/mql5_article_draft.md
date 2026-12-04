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

## Is any of this actually verified?

Short answer: yes, and the evidence is in section 10. ForgeAI ships an
executable verification matrix instead of a feature list - 450 checks across
ten audit suites plus a benchmark harness, all of which you can re-run
yourself. The suite appends one line per run to a single artifact,
`MQL5/Files/ForgeAI_Audit_Matrix.txt`, so the claim can be checked instead
of taken on trust.

The part that matters: those checks have caught real bugs. The GRU reset gate
was computed and never applied, so its forward pass was wrong and the published
benchmark was measuring broken code. `CChampionChallenger` in win-rate mode
could never promote a model. `CReplayBuffer` silently dropped its anchor set on
save. A test suite that has never caught anything is either trivial or not
testing the hard parts.

## 1. Installation

Download the latest release from the repository and extract it into your terminal data folder (MetaEditor: *File → Open Data Folder*):

```
MQL5/Include/ForgeAI/          <- the library (this is all you need)
MQL5/Scripts/ForgeAI_Audit/    <- the verification matrix
MQL5/Include/ForgeAI/examples/ <- example EAs (copy to MQL5/Experts/ to compile one)
```

Before writing any code, compile and run `Audit01_Core.mq5` from the Scripts folder. If every check passes, the library compiles and behaves correctly on your terminal build, and you have ruled out installation problems early.

> **What the repository does not contain.** No trading strategy. The framework
> ships the library, the audit suites, the tests and a small set of examples. The
> examples are teaching material with a mandatory stop loss and take profit, and
> one of them — `MultiClassLSTM_EA.mq5` — is the finished version of everything
> built in this article. Everything else you will see in the community under the
> name "ForgeAI EA" is someone's strategy, not part of the framework.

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

ForgeAI also ships helpers for the parts you should not hand-roll: `CZScoreNormalizer` and `CMinMaxNormalizer` for scaling, `COutOfSampleScaler` to fit on train and transform anything else, and `CDataPipelineUtils::AssertNoLookAheadTime()` to fail loudly if a timestamp array is not monotonic. Writing the windowing by hand here makes every step visible; in production, wrap the same logic in a function and unit-test it.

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
   X_train.Row(X.Row(r), r);   // Row(vector, index) sets a row
   Y_train.Row(Y.Row(r), r);
}

// Validation segment (after purge gap)
int n_val = i_va - (i_tr + gap);
matrix X_val, Y_val;
if(n_val > 0) {
   X_val.Init(n_val, TIMESTEPS * FEATURES);
   Y_val.Init(n_val, CLASSES);
   for(int r = 0; r < n_val; r++) {
      X_val.Row(X.Row(i_tr + gap + r), r);
      Y_val.Row(Y.Row(i_tr + gap + r), r);
   }
}

// Test segment (after purge gap)
int n_test = n - (i_va + gap);
matrix X_test, Y_test;
if(n_test > 0) {
   X_test.Init(n_test, TIMESTEPS * FEATURES);
   Y_test.Init(n_test, CLASSES);
   for(int r = 0; r < n_test; r++) {
      X_test.Row(X.Row(i_va + gap + r), r);
      Y_test.Row(Y.Row(i_va + gap + r), r);
   }
}
```

> **API note:** `matrix` here is the native MQL5 type, not a ForgeAI class. It
> has `Row(i)` to read a row and `Row(vector, i)` to write one; there is no
> `GetRow`/`SetRow`. Every code block in this article was compiled against
> ForgeAI 0.7.0 on build 6230 at 0 errors / 0 warnings before publication.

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

1. **Overfit a tiny subset.** Train on 50 samples for many epochs. The loss should fall close to zero. If it does not, something is wrong with your data pipeline or shapes, not with the model. ForgeAI ships this check: `CDataPipelineUtils::TestOverfitOneBatch(&model, X_batch, y_batch, ...)` returns whether the model can drive the loss to near zero on one batch.
2. **Compare against a baseline.** In a 3-class problem with imbalanced labels (HOLD is usually the majority), always predicting HOLD may already score a high accuracy. A model that does not beat that baseline has learned nothing useful.

The finished example in the repository does exactly this check, and the result is worth showing because it is unflattering. On EURUSD H1, default settings, 5,000 bars, trained on data up to 2026.11.01 and evaluated on the unseen segment:

```
ForgeAI | test loss 1.1959 | accuracy 44.47% | majority-class baseline 45.57% | edge -1.09 pp
ForgeAI | labels: BUY=179 SELL=220 HOLD=334 (test segment)
ForgeAI | WARNING: the model did not beat the majority-class baseline.
         Trading is DISABLED.
```

The template then takes **zero trades**. Not because it is broken, but because
44.47% is worse than always answering HOLD, and a framework that hides that is
lying to you. Swap in your own features, your own horizon and your own
instrument; the guard will let you trade only when the model has earned it.

## 7. Evaluate on unseen data

```cpp
double test_loss = model.EvaluateLoss(X_test, Y_test);
double test_acc  = model.EvaluateMetric(X_test, Y_test);
PrintFormat("Test loss: %.4f  accuracy: %.2f%%", test_loss, test_acc * 100.0);
```

> **On not publishing an accuracy number.** Earlier drafts of this article quoted
> a test accuracy for this model. That figure was removed: it was produced on one
> broker's feed with one threshold, no script shipped it, and no reader could
> reproduce it. An accuracy claim you cannot re-run on your own data is not
> evidence, it is a story. Measure your own baseline and your own model, on your
> own symbol, and trust only the gap between them.
>
> The only accuracy figures in this article are the ones above, from a run you
> can reproduce in one command, and they say the template does not work on
> EURUSD H1 with default settings. That is the honest starting point.

## 8. Freeze, predict and save

Once training is done, freeze the model into an inference engine. It strips out everything only needed for training and gives you a lean prediction path for tick-by-tick use:

```cpp
CInferenceEngine engine;
engine.Freeze(&model);

vector probs;
engine.PredictFastVector(x_live, probs);   // probs[0]=BUY, probs[1]=SELL, probs[2]=HOLD
```

Remember that `x_live` must be built exactly like the training rows: same features, same window length, and the same normalization parameters computed from the training segment. Save those parameters alongside the model file.

Persistence has two forms:

```cpp
// Plain binary: fast, readable, no secret. Good for your own VPS.
model.SaveWeights("model.bin", true);          // true = include optimizer state

// Authenticated: SHA-256 counter-mode keystream + tag, keyed from a secret
// compiled into the .ex5. Good for distributing a model you do not want
// read or edited by accident.
model.SaveWeightsSecure("model.sec", "your-secret", "model-label", true);
```

Be precise about what the second one buys you. It stops casual copying and
silent corruption, and it fails loudly if the file is modified or opened with the
wrong secret or label. It does **not** stop someone who decompiles the executable
— the key has to be in there for the EA to run — and no in-process scheme can fix
that. If your model is worth real money, keep it on a server you control.

## 9. Common pitfalls

- **Look-ahead leakage:** shuffled splits, normalizing on all data, or labels that peek past the split boundary.
- **Mismatched live features:** any difference between training and live feature code silently ruins predictions.
- **Class imbalance:** check the label distribution; consider a larger threshold, class weights or resampling.
- **Overfitting to one regime:** a model that works on one year of data may fail on the next. Use walk-forward or purged cross-validation.
- **Treating accuracy as profitability:** classification accuracy ignores spreads, slippage and position sizing.

## 10. How to judge any ML library in MQL5 — including this one

The MQL5 community has no shortage of code that says "machine learning" in the
title. Some of it is good, some of it is a perceptron with a confident name. You
cannot tell them apart from the description, so use criteria that are checkable.
Apply these to ForgeAI exactly as you would to anything else:

| Criterion | The question to ask | How ForgeAI answers |
| --- | --- | --- |
| **It compiles on your build** | Does it build with 0 errors on the terminal you actually run? | `tools/ci/run_audits.ps1` compiles every suite and exits non-zero on any error or warning. |
| **Gradients are independently verified** | Is backprop checked against something that is not the same code? | `Audit04`: OLS via Newton/IRLS, plus finite differences on recurrent layers. |
| **It learns** | Does the loss fall on a real, non-toy dataset? | `Audit02` and `Audit05` train models and assert on the loss trajectory. |
| **Validation does not leak** | Are purge and embargo actually implemented, or just mentioned? | `CPurgedKFold` and `CWalkForwardEngine`, exercised in `Audit07` and `Audit10`. |
| **Benchmarks are reproducible** | Is the harness shipped, and does it print its own hardware? | `Bench_Inference.mq5` prints build, cores and RAM, then measures. |
| **Numbers are ranges, not best cases** | Do they publish the spread? | `docs/benchmarks.md` publishes three runs: dense inference spans 1.20–1.58 µs, not "1.2 µs". |
| **Failures are documented** | Does the changelog record bugs it found in itself? | Yes: GRU reset gate, champion/challenger promotion, replay-buffer anchors. |
| **The security claim is exact** | Does it say "encrypted" and leave it there? | It states SHA-256 counter-mode + authentication tag, and that it does not resist a decompiled `.ex5`. |
| **Scope is honest** | Does it claim to replace PyTorch? | No. Small to medium CPU models inside the terminal; ONNX remains the right answer for large models. |

If a library cannot answer the first four of those, it does not matter how many
layers it lists. And if a library answers all nine, it deserves your attention
regardless of who wrote it — including if that library is this one.

### The evidence behind those criteria

One contiguous run, MetaTrader 5 build 6230 x64, all eleven programs compiled at
0 errors and 0 warnings immediately before execution:

| Suite | Checks | What it proves |
| --- | ---: | --- |
| `Audit01_Core` | 70 | Losses, optimizers and activation numerics against closed-form values |
| `Audit02_Models` | 45 | End-to-end learning: the loss actually falls and the model actually fits |
| `Audit03_Prod` | 90 | Persistence round-trips, inference engine, data pipeline |
| `Audit04_External` | 21 | Backprop cross-checked against OLS / IRLS / Newton and hand-derived gradients |
| `Audit05_Recurrent` | 9 | LSTM and GRU BPTT gradients against finite differences |
| `Audit06_ConvAndFunctional` | 8 | Conv1D padding/stride and the functional DAG model |
| `Audit07_FinancialML` | 14 | Sharpe, Sortino, drawdown, profit factor, walk-forward, champion/challenger |
| `Audit08_v060` | 14 | LayerNorm, attention, LR schedulers, gradient clipping, class weights |
| `Audit09_Bidirectional` | 23 | BiLSTM/BiGRU shapes and gradients in both directions |
| `Audit10_Coverage` | 141 | Normalizers, out-of-sample scaler, replay buffer, SQLite, purged CV, authenticated persistence |
| `Bench_Inference` | 15 | Frozen inference latency and throughput assertions |
| **Total** | **450** | **450 passed, 0 failed** |

The checks that count are the ones that could fail. `Audit04` compares the
library's backpropagation against ordinary least squares solved by Newton's
method - an independent algorithm that knows nothing about neural networks. If
the gradients were wrong, that suite would say so. `Audit05` and `Audit09` compare
recurrent gradients against finite differences to `relErr < 1e-8` and `1e-6`.

### Why not just use ONNX?

MetaTrader 5 runs ONNX models natively, and for a frozen model trained elsewhere
it is the right tool. ForgeAI exists because three things are impossible with a
frozen ONNX graph inside the terminal:

1. **Training in place.** No Python pipeline, no export step, no version drift
   between the model you validated and the model you shipped. The EA retrains on
   a VPS where nothing but MetaTrader is installed.
2. **Online learning.** `CAutoFeedback` and `CReplayBuffer` update the weights
   from live outcomes. An ONNX graph is immutable by design; continual learning
   needs the backward pass, and the backward pass is the part ONNX inference
   does not give you.
3. **Iterating inside the Strategy Tester.** You can change a layer and see the
   effect on a walk-forward run without leaving the terminal.

If your model is already trained, static, and large, use ONNX. ForgeAI is for
models you want to train, retrain and adapt where they run.

**What ForgeAI deliberately does not claim.** It does not make a strategy
profitable. It does not beat PyTorch on large models. It does not have a GPU
path. Its authenticated persistence protects model files from casual copying, not
from someone who decompiles the executable. Every one of those limits is in the
README and in the code comments, because a framework that hides its boundaries
is asking you to trust it instead of reading it.

## Conclusion

We built a complete pipeline entirely inside MetaTrader 5: feature engineering, a leakage-aware split, an LSTM classifier, honest evaluation and a frozen inference path. The value here is not this particular model but the workflow, especially the validation discipline.

The finished version of everything in this article is
`Include/ForgeAI/examples/MultiClassLSTM_EA.mq5` in the repository. Read it, run
it in the Strategy Tester, and then change it — the features, the horizon, the
threshold. That is the whole point of a framework you can step through.

ForgeAI is open source (MIT) and under active development. If you find a bug, want a new layer, or have benchmarks from your hardware, contributions and issues are very welcome. Bug reports that come with a failing check are the most useful thing you can send.

**Repository:** https://github.com/ikhode/forgeai
