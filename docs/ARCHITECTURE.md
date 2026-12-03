# ForgeAI â€” Architecture and Scope

This document is the contract. If a change does not fit here, either the change
or this document is wrong.

## 1. What ForgeAI is

ForgeAI is a **small, dependency-free deep-learning stack written in pure MQL5**
that runs inside MetaTrader 5: it builds small models, trains them (or
fine-tunes them online), validates them without time-series leakage, and
executes them in `OnTick()` without allocating.

It is **not** a research framework, a Python replacement, or a strategy that
makes money by itself. It targets dense, 1D-convolutional, recurrent
(LSTM/GRU, bidirectional) and single-head attention models on CPU.

## 2. One entry point

```mql5
#include <ForgeAI/ForgeAI.mqh>
```

`ForgeAI.mqh` is the only supported entry point. Its include order **is** the
module map. Do not include submodules from user code: the dependency direction
below assumes the aggregate is loaded first.

Rules:

- Every header has an include guard named `FORGEAI_<MODULE>_MQH`, unique in the
  tree. Duplicate or missing guards are defects.
- A module may include **only** modules below itself in this document.
- The version lives in `ForgeAI.mqh` (`FORGEAI_VERSION_*`). `README.md` and
  `CHANGELOG.md` must match it; nothing else hardcodes a version.

## 3. Module map

| Layer | Directory | Contents | Depends on |
|---|---|---|---|
| 1. Core | `core/` | `MathOps` (guards, stable softmax, RNG), `Activations`, `Initializers`, `Serialization` + `SecureIO` (binary and authenticated model I/O: SHA-256 counter-mode keystream + tag), `AutoDiff` (tape + finite-difference checker) | - |
| 2. Layers | `layers/` | `BaseLayer`, `Dense`, `Dropout`, `Softmax`, `LSTM`, `GRU`, `Conv1D`/`MaxPool1D`, `LayerNorm`, `Attention`, `Bidirectional` | core, optimizers (base class only) |
| 3. Models | `models/` | `Sequential` (stack, training loop, persistence), `Model` (functional DAG) | layers, losses, metrics, callbacks |
| 4. Optimizers | `optimizers/` | `BaseOptimizer`, `SGD`, `Adam`, `AdamW`, `RMSProp`, `Schedulers` | core |
| 5. Objective | `losses/`, `metrics/` | `MSE`, `MAE`, `BCE`, `CCE` (class weights); `Accuracy`, `CategoricalAccuracy`, `RSquared`, `FinancialMetrics` | core |
| 6. Training aids | `callbacks/` | `EarlyStopping`, `ModelCheckpoint` | models |
| 7. Validation | `validation/`, `utils/` | `PurgedKFold` (purge + embargo), `WalkForwardEngine`, `FeatureImportance`, `Normalizer`, `DataPipeline`, `DataUtils` | core, models |
| 8. Inference | `inference/` | `CInferenceEngine` (frozen forward, zero allocation) | models |
| 9. Online feedback | `feedback/` | `ReplayBuffer`, `AutoFeedback`, `ChampionChallenger` | models, metrics |
| 10. RL | `rl/` | `KNNQLearning` (non-parametric continuous Q-learning) | core |
| 11. Persistence | `utils/` | `DatabaseManager` (SQLite trade memory + agent state) | â€” |
| 12. Legacy | `core/` | `Tensor` (`CTensor`), `MatrixOps` (`MatVecMul`, `OuterAdd`) | â€” |

## 4. Legacy code

`core/Tensor.mqh` and `core/MatrixOps.mqh` predate MQL5's native `vector` and
`matrix` types. Nothing in the framework uses them; they are kept only so that
old user code still compiles, and they are included **last** in the entry point.
New code must use `vector`/`matrix`. Do not add features to them.

`utils/AutoUpdater.mqh` is not part of the library (it prints an installation
command) and is not included by the entry point. Release tooling lives in
`install.ps1` / `install.sh`.

## 5. Conventions

- **Data representation:** MQL5 native `vector` for activations and gradients,
  `matrix` for batches and weight matrices. `matrix.Row(i)` is the sample access
  pattern.
- **Errors over exceptions:** every public method returns `bool` or a neutral
  value (`0.0`, zeroed buffer) instead of producing NaN. Non-finite inputs are
  sanitized at layer boundaries and reported once per layer, never per tick.
- **Determinism:** all randomness goes through `MathRand()` after
  `ForgeAI_SetSeed()`. Initializers and shuffles must be reproducible.
- **Persistence:** binary format v2 (plain) and v3 (authenticated: SHA-256 counter-mode keystream + tag). v3 protects model files from casual copying and corruption; it is not a defence against a decompiled `.ex5`, and the header comment in `core/SecureIO.mqh` says so.
  Both carry an architecture signature; a mismatch must leave the model intact.
- **Naming:** `C` prefix for classes, `ENUM_` for enums, `m_` for members,
  `FAI_` for free functions in `core/`.
- **Language:** code comments and identifiers in English. Trading-facing log
  messages may be Spanish, matching the existing EAs.

## 6. Testing

Two kinds of programs, one canonical tree:

- `MQL5/Scripts/ForgeAI_Audit/AuditNN_*.mq5` â€” suites driven by
  `AuditHarness.mqh`, which writes `MQL5/Files/ForgeAI_Audit_Log.txt` and a
  summary line (`AUDIT SUMMARY [...] passed=N failed=M`). This summary line is
  the CI contract.
- `MQL5/Include/ForgeAI/tests/*.mq5` â€” self-contained suites for modules that
  are easier to test in isolation (`TestKNNQLearning`, `TestActivations`,
  `TestTensor`). `Bench_Inference` is a compatibility alias that forwards to
  `Scripts/ForgeAI_Audit/Bench_Inference.mq5`.

A change is complete when, at minimum:

1. every program under `Scripts/ForgeAI_Audit/`, `Include/ForgeAI/tests/` and
   `Include/ForgeAI/examples/` compiles with **0 errors, 0 warnings**;
2. the suites that touch the changed module report **0 failures**.

`tools/ci/run_audits.ps1` automates both stages.

## 7. What does not belong to the library

`website/`, `tools/`, `schemas/`, `artifacts/`, brand assets and installation
scripts are product/tooling material that happens to live in this repository.
They must never become a dependency of an `.mqh` file. Product direction is in
`docs/roadmap/`; it is not a specification of the library API.
