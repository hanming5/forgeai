# ForgeAI — Feature Status Matrix

**Source of Truth for ForgeAI Capabilities**
*Last updated: 2026-12-01 — Version 0.6.1*

---

## Status Legend
- 🟢 **Verified & Audited** (Implemented, covered by audit suite, math/numerics tested)
- 🟡 **Implemented, Pending Extended Testing** (Functional code exists, needs more stress tests)
- 🟠 **Experimental** (Code available for testing, API subject to minor changes)
- 🔴 **Incomplete / Planned** (Tracked in roadmap)

---

## 1. Core & Architecture

| Feature | Status | Evidence / Test Suite | Notes |
|---|---|---|---|
| `CTensor` (1D & 2D shape tracking) | 🟢 | `Audit01_Core` | Bounds safety, return 0.0 on invalid index |
| `MathOps` (SafeDiv, SafeSoftmax, GELU, Swish) | 🟢 | `Audit01_Core` | Overflow/underflow protected |
| `AutoDiff` (Tape & Graph backprop) | 🟢 | `Audit01_Core` | Finite difference validated |
| `SecureIO` (v3 Persistence) | 🟢 | `Audit03_Prod` | AES-encrypted, authenticated, atomic writes |

---

## 2. Neural Network Layers

| Layer | Status | Evidence / Test Suite | Notes |
|---|---|---|---|
| `CDenseLayer` (Dense / Linear) | 🟢 | `Audit01`, `Audit02` | Gradient checks passed, NaN sanitization included |
| `CSoftmaxLayer` | 🟢 | `Audit01`, `Audit03` | Full Jacobian vector product implemented |
| `CDropoutLayer` | 🟢 | `Audit02` | Inverted dropout scaling validated |
| `CLSTMLayer` | 🟢 | `Audit05_Recurrent` | Full BPTT gradient checks passed |
| `CGRULayer` | 🟢 | `Audit05_Recurrent` | Reset/update gates with BPTT. **v0.6.1:** the reset gate was computed but never applied in `Forward`, and `Backward` used an approximate recurrence; both fixed, gradient now matches finite differences to `relErr < 1e-8` |
| `CConv1DLayer` | 🟢 | `Audit06_ConvAndFunctional` | Stride and VALID/SAME padding validated |
| `CMaxPool1DLayer` | 🟢 | `Audit06_ConvAndFunctional` | Max index gradient routing validated |
| `CLayerNorm` | 🟢 | `Audit08_v060` | Feature-wise Layer Normalization ($\gamma, \beta$) |
| `CAttentionLayer` | 🟢 | `Audit08_v060` | 1D Temporal Self-Attention ($W_Q, W_K, W_V, W_O$) |

---

## 3. Models & Architecture Types

| Model API | Status | Evidence / Test Suite | Notes |
|---|---|---|---|
| `CSequential` | 🟢 | `Audit02`, `Audit03`, `Audit08` | Stacked linear/recurrent/conv/attention models |
| `CModel` (Functional DAG) | 🟢 | `Audit06_ConvAndFunctional` | Multi-input / multi-output DAG support |

---

## 4. Optimizers & Losses

| Component | Status | Evidence / Test Suite | Notes |
|---|---|---|---|
| `SGD` (+ Momentum) | 🟢 | `Audit01_Core` | Convex quadratic convergence verified |
| `Adam` | 🟢 | `Audit01_Core` | Bias-corrected 1st & 2nd moments verified |
| `AdamW` | 🟢 | `Audit01_Core` | Decoupled weight decay verified |
| `RMSProp` | 🟢 | `Audit01_Core` | Moving average gradient scaling verified |
| `Schedulers` (Cosine, Plateau, Step) | 🟢 | `Audit08_v060` | Dynamic learning rate schedulers |
| `Gradient Clipping` | 🟢 | `Audit08_v060` | CLIP_BY_VALUE and CLIP_BY_NORM bounds |
| `MSE` / `MAE` | 🟢 | `Audit01_Core` | Exact closed-form match |
| `BinaryCrossEntropy` | 🟢 | `Audit01_Core` | Epsilon-clamped logarithm |
| `CategoricalCrossEntropy` | 🟢 | `Audit03`, `Audit08` | Label-mass normalized & class weighted CCE |

---

## 5. Metrics & Financial Quantitative ML

| Component | Status | Evidence / Test Suite | Notes |
|---|---|---|---|
| `Accuracy` / `CategoricalAccuracy` | 🟢 | `Audit01`, `Audit03` | Binary & argmax multi-class accuracy |
| `RSquared` | 🟢 | `Audit02_Models` | Regression R² calculation |
| `CSharpeRatio` | 🟢 | `Audit07_FinancialML` | Annualized Sharpe Ratio |
| `CSortinoRatio` | 🟢 | `Audit07_FinancialML` | Downside risk-adjusted ratio |
| `CMaxDrawdown` | 🟢 | `Audit07_FinancialML` | Peak-to-trough percentage and absolute DD |
| `CProfitFactor` | 🟢 | `Audit07_FinancialML` | Gross Profit / Gross Loss ratio |
| `CExpectancy` | 🟢 | `Audit07_FinancialML` | Expected profit per trade |
| `CRecoveryFactor` | 🟢 | `Audit07_FinancialML` | Net Profit / Max Drawdown |

---

## 6. Validation & Time Series Tooling

| Component | Status | Evidence / Test Suite | Notes |
|---|---|---|---|
| `CPurgedKFold` | 🟢 | `Audit03_Prod` | Purged CV + embargo to prevent leakage |
| `CFeatureImportance` | 🟢 | `Audit03_Prod` | Permutation feature importance |
| `CWalkForwardEngine` | 🟢 | `Audit07_FinancialML` | Sliding & expanding window OOS splits |
| `Normalizer` (MinMax, ZScore) | 🟢 | `Audit03_Prod` | Out-of-sample scaler protection |

---

## 7. Inference & Hot Path Execution

| Component | Status | Evidence / Test Suite | Notes |
|---|---|---|---|
| `CInferenceEngine` | 🟢 | `Audit03_Prod` | Allocation-light prediction (< 2.0 µs hot path) |

---

## 8. Continual Learning & Safeguards

| Component | Status | Evidence / Test Suite | Notes |
|---|---|---|---|
| `CReplayBuffer` | 🟢 | `Audit03_Prod` | Stratified sampling, FixMatch & anchor grounding |
| `CAutoFeedback` | 🟢 | `Audit03_Prod` | Online learning loop with loss degradation rollback |
| `CChampionChallenger` | 🟢 | `Audit07_FinancialML` | Model promotion manager & atomic rollback |

---

## 9. Audit Suites & Verification

| Suite | Status | Total Checks | Results |
|---|---|---|---|
| `Audit01_Core` | 🟢 | 70 | 70 Passed, 0 Failed, 1 Warning |
| `Audit02_Models` | 🟢 | 45 | 45 Passed, 0 Failed |
| `Audit03_Prod` | 🟢 | 90 | 90 Passed, 0 Failed |
| `Audit04_External` | 🟢 | 21 | 21 Passed, 0 Failed (OLS/IRLS Newton cross-check) |
| `Audit05_Recurrent` | 🟢 | 9 | 9 Passed, 0 Failed (LSTM/GRU BPTT gradients, sequence learning, persistence) |
| `Audit06_ConvAndFunctional`| 🟢 | 10 | 10 Passed, 0 Failed (Conv1D/DAG model) |
| `Audit07_FinancialML` | 🟢 | 12 | 12 Passed, 0 Failed (Financial metrics, Walk-Forward, Champ/Challenger) |
| `Audit08_v060` | 🟢 | 20 | 20 Passed, 0 Failed (LayerNorm, Attention, Schedulers, Clip, ClassWeights) |
| **TOTAL** | 🟢 | **277** | **277 Passed, 0 Failed** |

> **Correction (v0.6.1).** The previous total of 278 counted 10 checks for
> `Audit05_Recurrent`, but that script did not compile and, once repaired, runs 9
> checks. Re-verified end to end on 2026-12-01: `Audit05_Recurrent` 9/9,
> `Bench_Inference` 11/11 (see `docs/benchmarks.md`). Suites `Audit01`–`Audit04`,
> `Audit06`, `Audit07` and `Audit08` compile with 0 errors and 0 warnings;
> their per-suite totals above are the last recorded runs.
