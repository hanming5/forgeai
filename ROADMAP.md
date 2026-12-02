# ForgeAI Public & Master Roadmap

This document outlines the development roadmap, feature additions, and platform enhancements for **ForgeAI** — the native Deep Learning framework and AI development ecosystem for MetaTrader 5 (MQL5).

---

## 🎯 Current Version: v0.6.1 (Audited Deep Architecture Core — GRU correctness fix)

- [x] **Dense MLPs**: Glorot/He init, 8 activations (`AF_RELU`, `AF_SIGMOID`, `AF_TANH`, `AF_LEAKY_RELU`, `AF_ELU`, `AF_SELU`, `AF_SWISH`, `AF_LINEAR`).
- [x] **Recurrent Layers**: `CLSTMLayer` and `CGRULayer` with full Backpropagation Through Time (BPTT). *(v0.6.1: the GRU reset gate was not applied in `Forward` and its BPTT omitted the cross-terms through the gate weights; both fixed and now verified against finite differences.)*
- [x] **1D Convolutions**: `CConv1DLayer` and `CMaxPool1DLayer` temporal sequence feature extractors.
- [x] **Layer Normalization**: `CLayerNorm` feature-wise normalization for deep recurrent and dense networks.
- [x] **Self-Attention Mechanism**: `CAttentionLayer` 1D Temporal Self-Attention layer with scaled dot-product scores.
- [x] **Functional API**: Multi-input / multi-output DAG computation graph (`CModel`).
- [x] **Inference Engine**: `CInferenceEngine` for zero-overhead ~1.8 µs tick predictions in `OnTick()`.
- [x] **Learning Rate Schedulers**: `CCosineAnnealingLR`, `CReduceLROnPlateau`, and `CStepLR`.
- [x] **Gradient Clipping**: `CLIP_BY_VALUE` and `CLIP_BY_NORM` gradient clipping bounds in `CSequential::Fit`.
- [x] **Class Weighting**: Weighted loss in `CCategoricalCrossEntropy` for handling class imbalances (BUY / SELL / HOLD).
- [x] **Leak-Free Validation**: `CPurgedKFold` (purging & embargoing for time-series) and permutation `CFeatureImportance`.
- [x] **Persistence & Security**: Binary v2 + authenticated/encrypted v3 model IO (`SecureIO`).
- [x] **Online Feedback**: `CReplayBuffer` & `CAutoFeedback` closed-loop weight updates without model collapse.

---

## 🚀 Version 0.7.0 — Performance & Core Ecosystem (Planned)

- [ ] **OpenCL Acceleration Exploration**: Optional GPU/OpenCL matrix buffer acceleration for large-scale training batches.
- [x] **Bidirectional Recurrent Layers**: `CBidirectionalLSTM` and `CBidirectionalGRU` (`layers/Bidirectional.mqh`, verified by `Audit09_Bidirectional`, 23/23 checks).
- [x] **Automated CI Benchmarking**: `tools/ci/run_audits.ps1` compile gate (0 errors / 0 warnings) plus `.github/workflows/forgeai-ci.yml`; see `docs/ci.md`.
- [ ] **PyTorch / NumPy Weight Bridge**: Utility scripts to inspect and import/export binary model weight matrices.

---

## 🎨 Version 0.8.0 — 1.0.0 — ForgeAI Studio: Native MQL5 AI Playground

Transforming ForgeAI into an end-to-end visual strategy development environment, neural network builder, and Expert Advisor generator.

### 🧱 1. ForgeAI Strategy Specification (FSS)
- [ ] **FSS Intermediary Schema**: Structured JSON specification bridging Visual Graphs, Neural Models, Indicators, Risk Rules, and MQL5 Code Generators.
- [ ] **Schema Validator & Parser**: Client/server validation of strategy nodes before code compilation.

### 🖥️ 2. Módulo A — EA Visual Builder (React Flow)
- [ ] **Node-Based Flow Canvas**: Connect Market Data ➔ Technical Indicators ➔ ForgeAI Model ➔ Trading Logic ➔ Risk Management.
- [ ] **Parametric Node Configuration**: Drag-and-drop indicator parameters, SL/TP rules, and position sizing.

### 🧠 3. Módulo B — Neural Model Builder
- [ ] **Visual Layer Graph**: Drag-and-drop Dense, LSTM, GRU, Conv1D, LayerNorm, Attention, Softmax layers.
- [ ] **Dynamic Shape Inspector**: Calculates tensor shapes, parameter counts, and validates layer incompatibilities in real-time.

### 📝 4. Módulo C — MQL5 Playground (Monaco Editor)
- [ ] **Monaco IDE Integration**: MQL5 syntax highlighting, autocompletion for ForgeAI API, error checking, and `.mq5` export.

### 🔗 5. Módulo D — MT5 Execution Bridge & Local Agent
- [ ] **Windows Local Agent**: Lightweight agent connecting Studio to local MetaEditor for CLI compilation (`metaeditor.exe /compile`).
- [ ] **Strategy Tester Integration**: Automated backtesting, equity curve rendering, Profit Factor, Sharpe, and Drawdown analytics.

### 🤖 6. Módulo E — AI Strategy Assistant
- [ ] **Prompt-to-FSS Generator**: Natural language prompt translation into validated FSS strategy specifications and MQL5 code.

---

## 🤝 Community & Contributions

We welcome community feedback and contributions! Feel free to pick up an open issue or suggest a feature on [GitHub](https://github.com/ikhode/forgeai).
