# Changelog

All notable changes to ForgeAI are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [0.7.0] — unreleased (in progress)

### Added
- `rl/KNNQLearning.mqh`: `CKNNQLearning`, a non-parametric continuous Q-Learning engine. Each state is stored as a prototype in a bounded memory (`max_capacity`, eviction by least-recently-used / least-visited), and the Q-values of an unseen state are interpolated from its `k` nearest neighbours with a selectable kernel (`KNN_KERNEL_INVERSE_DISTANCE`, `KNN_KERNEL_GAUSSIAN`, `KNN_KERNEL_UNIFORM`). `SelectAction` accepts a per-call policy override (`RL_POLICY_EPSILON_GREEDY`, `RL_POLICY_SOFTMAX`, `RL_POLICY_GREEDY`); `Update` applies a weighted Bellman TD step over the neighbours (`alpha`, `gamma`, `is_terminal`) and creates a new prototype when the closest neighbour is farther than the novelty threshold. Includes epsilon decay towards `epsilon_min` and binary `Save`/`Load` (`FAIQ` v1.00 header, dimension-checked on load). Exposed through `ForgeAI.mqh`.
- `tests/TestKNNQLearning.mq5`: 13 deterministic checks for the RL module — init validation, zero Q-values on empty memory, exact single-node interpolation, K/weight normalisation, greedy and softmax action selection, terminal vs bootstrapped targets, novelty-driven prototype creation, binary round-trip, LRU capacity cap and epsilon decay. No assertion depends on `MathRand()`. The body lives in `RunKNNQLearningSuite()`; define `FORGEAI_TEST_NO_ENTRY` before including the file to drive it from an EA harness.
- `utils/DatabaseManager.mqh`: `TradeMemory.Timeframe` column plus an idempotent `ALTER TABLE` migration for legacy databases, `LogTrade(ticket, symbol, timeframe, confidence, price)` (the previous 4-argument overload is preserved and forwards an empty timeframe), `GetAvgConfidence(symbol, timeframe = "", winners_only = false)` and `GetSymbolTimeframeStats(symbol, timeframe, total, winRate, profit, avgConf)`. Also removed the MQL4-era `#property strict`, which MQL5 ignores.
- `layers/Bidirectional.mqh`: `CBidirectionalLSTM` and `CBidirectionalGRU`, built on a shared `CBidirectionalBase` wrapper. Each direction is an independent `CLSTMLayer`/`CGRULayer` with its own weights, parameters and optimizer state; the wrapper only reverses the time axis on the input, re-orders the backward output to the original time order, concatenates `[forward_t | backward_t]`, and sums the two directions' input gradients on `Backward`. Output size is `2H` (`2H` last-state concat) or `T*2H` with `returnSequences`.
- `Audit09_Bidirectional.mq5`: suite for the new layers (23 checks).
- `tools/ci/run_audits.ps1`: CI runner. Stage 1 compiles every ForgeAI program through `metaeditor64.exe /compile` and fails unless each reports `0 errors, 0 warnings`; stage 2 optionally runs each suite through a terminal startup config and parses the harness summary. Writes `artifacts/ci/summary.json` and returns a non-zero exit code on any failure.
- `.github/workflows/forgeai-ci.yml`: static job (Python syntax, FSS schema, required docs) plus a Windows compile gate that activates when the repository variable `METAEDITOR_PATH` is set.
- `docs/ci.md`: how to run the gate locally and in CI, and why stage 2 refuses to run when another terminal instance is open.

### Verified
- `TestKNNQLearning` and a temporary EA harness (`Expert Advisor` using `FORGEAI_TEST_NO_ENTRY`) compile with **0 errors, 0 warnings** on MT5 build 6230 (x64). The 13 checks were **not executed** in the authoring session: the terminal program base never refreshed for the freshly compiled harness, so `tester_prepare_config` rejected the `.ex5` as "not a compiled program". Their first real run is the acceptance test for this module.
- `Bench_Inference` extended to **15/15 checks** with BiLSTM and BiGRU topologies (10x4 -> 2x16 -> 3): dense 1.201 µs, LSTM 10.887 µs, GRU 11.258 µs, Conv1D 3.191 µs, LayerNorm+Attention 2.260 µs, **BiLSTM 21.776 µs**, **BiGRU 22.368 µs**, training 26.7 ms for 3 epochs x 2,000 samples (MT5 build 6230, 16 cores). A bidirectional pass costs ~2x its unidirectional counterpart, as expected from two independent stacks.
- `Audit09_Bidirectional`: **23/23 checks, 0 failures** on MT5 build 6230 (x64): shapes `2H` / `T*2H`, output finiteness, direction-halves wiring (`maxDiff = 0`), `dW` of both directions vs central differences (`relErr` `0.0`–`2e-7`), `dInput` vs central differences, `returnSequences` BPTT, BiLSTM sine-wave fit (`0.698805 → 0.000472`) and bit-exact binary persistence.
- Regression: `Audit01`–`Audit04` recompiled with 0 errors / 0 warnings; `Audit05`–`Audit08` syntax-checked clean after the `ForgeAI.mqh` include change.

### Notes
- The two test premises worth remembering: (1) reversed input does **not** swap output halves, because the two directions have independent weights — the wiring is verified against the inner layers instead; (2) weight-gradient checks must compare against a *gradient-weighted* loss (`sum(g[k]*out[k])`), not a plain output sum.
- `tools/ci/run_audits.ps1` and the workflow were authored but not executed in the authoring session (no shell tool available, terminal in use); their first real run is the acceptance test.

## [0.6.1] — 2026-12-01

### Fixed
- `CGRULayer::Forward`: the reset gate was computed and cached but **never applied** to the candidate state, which was taken from the un-gated projection. `r` had no influence on the output, so its analytic gradient was non-zero while the finite-difference gradient was exactly `0.0`. The candidate is now `h~ = tanh(W_h * [r ⊙ h_{t-1}; x_t] + b_h)`, matching the documented GRU and `Signature()`/`SaveWeights()` layout.
- `CGRULayer::Backward`: approximate BPTT replaced with the exact recurrence. The reset-gate delta now includes the cross-terms `sum_k dh_c_raw_k * W_h[k][j]`, and `dh_next` receives the contribution of all three gates (`W^T * deltas`) plus the correct `r` scaling of the candidate's recurrent input. Gradient check now agrees with finite differences to `relErr = 0.00000000`.
- `Audit05_Recurrent.mq5` did not compile (3 errors): `CSequential::Fit` called with 6 arguments (the matrix overload takes `batchSize, epochs, valFraction`), `matrix::GetRow` does not exist (now `matrix::Row`), and the version property. The suite is now compiled and run, and its 9 checks pass (a GRU sequence-learning test was added because the fix changes training dynamics).
- `Bench_Inference.mq5` did not compile (1 error): `CAttentionLayer(16, 10, 4, "attn")` passed 4 arguments to a 1-argument constructor, `CLayerNorm(4, "norm")` passed `4` as `eps`, and `outputVec` was read before initialisation.
- `#property version` in `Audit05`, `Audit06`, `Audit07` and `Bench_Inference` produced the MetaEditor warning "incompatible with MQL5 Market". All audit scripts now use `"1.00"` (the `xxx.yyy` form the Market requires); the semantic version of the library lives in README/CHANGELOG.

### Added
- `Bench_Inference.mq5`: environment header (terminal build, CPU cores, RAM, OpenCL availability) and a training-throughput measurement, so every published number is reproducible and attributed to hardware.
- `docs/benchmarks.md`: rewritten with measured values instead of placeholders.

### Verified
- `Audit05_Recurrent`: 9/9 checks, 0 failures (LSTM y GRU `dW` relErr `< 1e-8`, aprendizaje de secuencias con ambos recurrentes, persistencia binaria bit-exact).
- `Bench_Inference`: 11/11 checks on MT5 build 6230, x64, 16 cores (1.23 µs dense MLP, 10.82 µs LSTM, 11.69 µs GRU, 3.49 µs Conv1D, 2.22 µs LayerNorm+Attention, 28.1 ms for 3 epochs x 2000 samples).

### Changed
- GRU inference is ~10-30% slower than before the fix (one extra projection per timestep) because the reset gate is now actually applied. Correctness takes precedence over the previous micro-benchmark.

## [0.6.0] — 2026-11-29

### Added
- `LayerNorm.mqh`: `CLayerNorm` feature-wise normalisation with trainable `gamma`/`beta`.
- `AttentionLayer.mqh`: `CAttentionLayer` scaled 1D self-attention (`W_Q`, `W_K`, `W_V`, `W_O`).
- `Schedulers.mqh`: `CCosineAnnealingLR`, `CReduceLROnPlateau`, `CStepLR`.
- Gradient clipping (`CLIP_BY_VALUE`, `CLIP_BY_NORM`) in `CSequential::Fit`.
- Class weighting in `CCategoricalCrossEntropy` for imbalanced BUY / SELL / HOLD targets.
- `Audit08_v060.mq5`: suite for LayerNorm, Attention, schedulers, clipping and class weights.

## [0.5.0] — 2026-11-29
### Added
- `FinancialMetrics.mqh`: Dedicated Quantitative Financial ML metrics (`CSharpeRatio`, `CSortinoRatio`, `CMaxDrawdown`, `CProfitFactor`, `CExpectancy`, `CRecoveryFactor`).
- `WalkForwardEngine.mqh`: `CWalkForwardEngine` for time-series out-of-sample evaluation (sliding and expanding chronological windows) to prevent look-ahead bias and overfitting.
- `ChampionChallenger.mqh`: `CChampionChallenger` safeguard manager supporting model weight snapshots, rollbacks, and champion promotion criteria (Loss, WinRate, Sharpe).
- `Audit07_FinancialML.mq5`: Suite 7 verifying quantitative financial metrics, walk-forward splits, and model promotion/rollback.
- `CLSTMLayer`: Long Short-Term Memory recurrent layer with full BPTT (Backpropagation Through Time) gradient calculation across input sequence windows. Supports returnSequences = true/false and forget gate bias initialization.
- `CGRULayer`: Gated Recurrent Unit recurrent layer with reset/update gates and reduced parameter footprint.
- `CConv1DLayer`: 1D sliding-window temporal convolution layer with stride and VALID/SAME padding support.
- `CMaxPool1DLayer`: 1D temporal max pooling layer for sequence downsampling with max index gradient routing.
- `CModel`: Functional API for building non-sequential, multi-input and multi-output Directed Acyclic Graph (DAG) deep learning models.
- `ForgeAI_MultiClass_Production_EA.mq5`: Production multi-class trading EA (BUY / SELL / HOLD) integrating `CLSTMLayer`, `CSoftmaxLayer`, `CCategoricalCrossEntropy`, `CInferenceEngine` (< 2us tick latency), and `CReplayBuffer`.
- `Audit05_Recurrent` and `Audit06_ConvAndFunctional` test suites verifying gradients against finite-difference checks.

## [0.4.2] — 2026-11-29
### Added
- `CSoftmaxLayer`: softmax output layer with the full Jacobian-vector product in
  `Backward` (`dL/dz_i = y_i * (g_i - sum_j g_j y_j)`), so it composes correctly
  with any loss instead of the fused-only `AF_SOFTMAX` path inside `CDenseLayer`.
- `CCategoricalCrossEntropy`: multi-class cross-entropy with label-mass
  normalisation and an epsilon-clamped logarithm.
- `CCategoricalAccuracy`: argmax accuracy for multi-class heads. `CAccuracy` is
  unchanged (binary/elementwise, equivalent to Keras binary accuracy).
- `CSequential::SetTemporalSplit()` / `TemporalSplit()`: chronological
  train/validation partition (validation always takes the last samples) to avoid
  look-ahead leakage on time series.

### Fixed
- `CDenseLayer::Forward`: a non-finite pre-activation (NaN/Inf feature or
  overflow) is now sanitised to 0.0 with a single warning per layer instead of
  propagating NaN into the prediction signal.
- `CReplayBuffer::GetBalancedMatrices`: the stratum of a closed trade used
  `pnl > 0 || label >= 0.5`, so a losing SELL (label 1.0 = "price went up") was
  counted as a winner and the SELL_LOSS stratum stayed empty. The stratum now
  follows `pnl` when available and the direction-relative label otherwise.
- `DataUtils::ShuffleIndices`: an undimensioned index array raised
  "array out of range"; the destination is now sized defensively.
- `#property version` uses `"0.42"` (the `xxx.yyy` form the MQL5 Market
  requires); the semantic version of this release is 0.4.2.

### Verified
- Audit suites `ForgeAI_Audit` (Audit01..Audit04): 226 checks, 0 failures.
  Includes finite-difference gradient checks, closed-form optimiser checks,
  OLS/IRLS/Newton external cross-checks, persistence and encryption tests, and a
  latency/throughput benchmark.

## [0.4.1] — 2026-11-19
### Fixed
- `CFiniteDifferenceChecker::CheckGradientSingle` re-evaluaba solo la raiz del grafo: el gradiente
  numerico era incorrecto en grafos de mas de un nivel. Se agrega `CTapeGraph::Forward()`.
- `CReplayBuffer`: `GetMatrices`/`GetBalancedMatrices`/`GetMixedMatrices` usaban `m_buffer[0]` como
  referencia de tamano de features y podian provocar "array out of range" con experiencias de distinta
  dimension. Ahora se descartan las entradas incompatibles y se acota `anchorRatio` a (0, 0.90].
- `LoadFromFile` valida `count` y `featSize` antes de reservar memoria.
- `CAdamW::Update` ponia los pesos a 0 cuando un paso producia NaN/Inf; ahora el peso conserva su valor.
  `CAdam` aplica la misma guarda (antes propagaba NaN).
- `CAutoFeedback`: `% m_saveInterval` con intervalo 0 abortaba el programa; `entryPrice` usaba ASK
  tambien para ventas; el rollback comparaba perdidas sin proteger `baseLoss ~ 0`; se descartan
  features con dimension distinta a la entrada del modelo.
- `CreateWindows`/`TrainValSplit`/`Normalizer::Fit` con series vacias o ventana mayor que la serie.
- `MSE`, `MAE`, `BCE`, `Accuracy`, `RSquared` con vectores vacios o de distinto tamano.
- `CDropoutLayer::Backward` podia reutilizar la mascara de una pasada de inferencia.
- `CDenseLayer` valida la forma de entrada/salida en `Forward`/`Backward` (aviso unico).

### Added
- `CSequential::EvaluateMetric()`, `MetricName()`, `Verbose()`, `OutputSize()`; la metrica compilada
  aparece en la linea de epoch cuando hay validacion.
- `CTensor::Sum()`, `Mean()`, `CopyFrom()`; `Add`/`FromArray` devuelven `bool`.
- Accesores `IsFitted()/Min()/Max()/Mean()/Std()` en los normalizadores y `InputSize()` en `CDenseLayer`.

### Changed
- Mensajes de journal sin emojis (la pestana Experts del terminal no los representa).

## [0.1.0-alpha] — 2025-01-01
### Added
- Initial release
- CTensor class (1-D and 2-D)
- CMatrixOps (forward/backward matrix helpers)
- CActivations: Linear, ReLU, Leaky ReLU, Sigmoid, Tanh, ELU, Softmax
- CDenseLayer (fully connected)
- CDropoutLayer (inverted dropout)
- CSequential model
- CAdam, CSGD, CRMSProp optimizers
- CMSE, CMAE, CBinaryCrossEntropy losses
- CAccuracy, CRSquared metrics
- CEarlyStopping, CModelCheckpoint callbacks
- CMinMaxNormalizer, CZScoreNormalizer
- CreateWindows utility for sliding-window feature engineering
- SimpleSignalEA example
- Unit tests for Tensor and Activations
