<p align="center">
  <img src="docs/logo.svg" width="180" alt="ForgeAI Logo"/>
</p>

<h1 align="center">ForgeAI — MQL5 Deep Learning Framework</h1>

<p align="center">
  <em>Train and run neural networks inside MetaTrader 5.</em><br/>
  <strong>Build · Train · Validate · Deploy</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/version-0.5.0-orange"/>
  <img src="https://img.shields.io/badge/build-6230%20x64-green"/>
  <img src="https://img.shields.io/badge/license-MIT-blue"/>
  <img src="https://img.shields.io/badge/platform-MetaTrader%205-purple"/>
</p>

---

## What is ForgeAI?

**ForgeAI** is a self-contained deep learning library for MQL5. It provides Keras-like `Sequential` and `CModel` (Functional DAG) APIs, Recurrent (LSTM/GRU) and 1D Convolutional layers, forward/backward propagation with full BPTT written entirely in MQL5, numerical guards for live trading, and leakage-aware time-series validation.

Everything runs inside the terminal: no DLLs, no Python bridge, no external runtime.

```mql5
#include <ForgeAI/ForgeAI.mqh>

// 1. Define sequential model with LSTM and Softmax output
CSequential model;
CLSTMLayer    *lstm    = new CLSTMLayer(16, 10, 4, false, INIT_GLOROT_UNIFORM, "lstm1");
CDenseLayer   *dense   = new CDenseLayer(16, AF_RELU, INIT_GLOROT_UNIFORM, "dense1");
CDenseLayer   *logits  = new CDenseLayer(3,  AF_LINEAR, INIT_GLOROT_UNIFORM, "logits");
CSoftmaxLayer *softmax = new CSoftmaxLayer("softmax");

model.Add(lstm);
model.Add(dense);
model.Add(logits);
model.Add(softmax);

// 2. Compile with Adam, Categorical Cross-Entropy loss and Categorical Accuracy metric
CAdam                    optimizer(0.005);
CCategoricalCrossEntropy loss;
CCategoricalAccuracy     metric;
model.Compile(&optimizer, &loss, &metric);
model.Build(40); // 10 timesteps x 4 features

// 3. Freeze into InferenceEngine for tick prediction (< 2us latency)
CInferenceEngine engine;
engine.Freeze(&model);

vector probs;
engine.PredictFastVector(X_live, probs); // probs[0]=BUY, probs[1]=SELL, probs[2]=HOLD
```

A complete multi-class EA example lives in [`Experts/ForgeAI/ForgeAI_MultiClass_Production_EA.mq5`](../../Experts/ForgeAI/ForgeAI_MultiClass_Production_EA.mq5).

---

## Features (verified, v0.5.0)

| Component | Status | Notes |
|---|---|---|
| `CLSTMLayer` | Stable | Full BPTT, sequence/last-step output, gate initialisation |
| `CGRULayer` | Stable | Full BPTT, reset/update gates, compact parameter footprint |
| `CConv1DLayer` | Stable | 1D sliding-window convolution, stride, VALID/SAME padding |
| `CMaxPool1DLayer` | Stable | 1D temporal max pooling with backpropagation max indexing |
| `CModel` (Functional) | Stable | Multi-input / multi-output DAG computation graph |
| `CDenseLayer` | Stable | Glorot/He init, 8 activations, NaN/Inf input containment |
| `CDropoutLayer` | Stable | Inverted dropout, identity at inference |
| `CSoftmaxLayer` | Stable | Full Jacobian backward, composes with any loss |
| `CSequential` | Stable | `Fit`/`Predict`/`TrainStep`/`EvaluateLoss`/`EvaluateMetric` |
| Optimizers | Stable | `CSGD` (+momentum), `CAdam`, `CAdamW`, `CRMSProp` |
| Losses | Stable | `CMSE`, `CMAE`, `CBinaryCrossEntropy`, `CCategoricalCrossEntropy` |
| Metrics | Stable | `CAccuracy` (binary), `CCategoricalAccuracy` (argmax), `CRSquared` |
| Callbacks | Stable | `CEarlyStopping`, `CModelCheckpoint` |
| Persistence | Stable | Binary v2 + authenticated/encrypted v3, atomic write |
| Inference | Stable | `CInferenceEngine` frozen hot path (`PredictFast`) |
| Validation | Stable | `CPurgedKFold` (purge + embargo), permutation feature importance |
| Data utils | Stable | `CMinMaxNormalizer`, `CZScoreNormalizer`, `COutOfSampleScaler`, `CreateWindows` |
| Feedback loop | Stable | `CReplayBuffer` with stratified sampling + anchors |
| OpenCL / GPU acceleration | Planned | Future work |
| AutoML | Planned | Future work |

---

## Verification

The framework is validated by six automated audit suites in `MQL5/Scripts/ForgeAI_Audit`:

| Suite | Coverage | Result |
|---|---|---|
| `Audit01_Core` | numerics, activations, losses, gradient checks, optimizers | 70 pass / 0 fail |
| `Audit02_Models` | XOR, OLS, sin(x), moons, OvR, autoencoder, callbacks, metrics | 45 pass / 0 fail |
| `Audit03_Prod` | persistence, encryption, inference engine, replay buffer, purged CV, performance | 90 pass / 0 fail |
| `Audit04_External` | normal equations, IRLS/Newton, hand-coded backprop cross-checks | 21 pass / 0 fail |
| `Audit05_Recurrent` | LSTM, GRU gradients vs finite differences, sequence learning | 10 pass / 0 fail |
| `Audit06_ConvAndFunctional` | Conv1D, MaxPool1D, CModel Functional DAG forward/backward | 10 pass / 0 fail |

Each run writes `MQL5/Files/ForgeAI_Audit_Log.txt`. Total: **246/246 checks passed (0 failures)**.

---

## File Index

For a complete, truthful catalog of all files and classes in ForgeAI v0.5.0, see [archivos.md](archivos.md).

---

## License

MIT (c) ForgeAI Contributors - see [LICENSE](LICENSE)
