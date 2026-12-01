# ForgeAI Public Roadmap

This document outlines the development roadmap, feature additions, and platform enhancements for **ForgeAI** — the native Deep Learning framework for MetaTrader 5 (MQL5).

---

## 🎯 Current Version: v0.6.0 (Audited Deep Architecture Core)

- [x] **Dense MLPs**: Glorot/He init, 8 activations (`AF_RELU`, `AF_SIGMOID`, `AF_TANH`, `AF_LEAKY_RELU`, `AF_ELU`, `AF_SELU`, `AF_SWISH`, `AF_LINEAR`).
- [x] **Recurrent Layers**: `CLSTMLayer` and `CGRULayer` with full Backpropagation Through Time (BPTT).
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

## 🚀 Version 0.7.0 (Planned)

### Performance & Ecosystem
- [ ] **OpenCL Acceleration Exploration**: Optional GPU/OpenCL matrix buffer acceleration for large-scale training batches.
- [ ] **Bidirectional Recurrent Layers**: `CBidirectionalLSTM` and `CBidirectionalGRU`.
- [ ] **Automated CI Benchmarking**: Automated Windows MetaEditor CLI runner for verification suite logs.
- [ ] **PyTorch / NumPy Weight Bridge**: Utility scripts to inspect and import/export binary model weight matrices.

---

## 🤝 Community & Contributions

We welcome community feedback and contributions! Feel free to pick up an open issue or suggest a feature on [GitHub](https://github.com/ikhode/forgeai).
