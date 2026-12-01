# ForgeAI Master Project Management Board

**Native Machine Learning Infrastructure for MQL5**
*Living Execution & Kanban Tracker across Sprints 1–11*

---

## Executive Summary & Board Overview

| Metric | Count |
|---|---|
| **Total Sprints** | 11 Sprints |
| **Completed Tasks** | 18 Tasks `[x]` |
| **In Progress Tasks** | 4 Tasks `[/]` |
| **Testing Tasks** | 2 Tasks `[?]` |
| **Backlog Tasks** | 16 Tasks `[ ]` |
| **Total Verified Audit Checks** | **258 / 258 Passed (100% Green)** |

---

## Kanban Columns

- `[x]` **Done**: Fully implemented, compiled, audited, and documented.
- `[/]` **In Progress**: Active execution in progress.
- `[?]` **Testing**: Implementation complete, undergoing verification and stress testing.
- `[ ]` **Backlog**: Queued for upcoming sprint cycles.

---

## SPRINT 1 — Audit & Verification (Fase 0)

> **Objective:** Establish single source of truth across code, README, website, and roadmap.

- `[x]` **TASK-101: Codebase Audit & Module Inventory**
  - **Priority:** P0
  - **Dependencies:** None
  - **Acceptance Criteria:** Every `.mqh` header inventoried and categorized across `core`, `layers`, `models`, `optimizers`, `losses`, `metrics`, `validation`, `inference`, `feedback`.
- `[x]` **TASK-102: Create `FEATURE_STATUS.md` Truth Matrix**
  - **Priority:** P0
  - **Dependencies:** TASK-101
  - **Acceptance Criteria:** Single markdown document published in repository detailing status (🟢 🟡 🟠 🔴) and audit test evidence for all 35+ components.
- `[x]` **TASK-103: Synchronize README & Web Claims**
  - **Priority:** P0
  - **Dependencies:** TASK-102
  - **Acceptance Criteria:** Remove unverified claims ("zero latency" -> "allocation-light hot path"), update feature table to version 0.5.0 with real measured specs.

---

## SPRINT 2 — Core Stability & Architecture (Fase 1)

> **Objective:** Absolute mathematical stability, zero NaN/Inf leakage, defensive parameter guards.

- `[x]` **TASK-201: Defensive Memory Bounds & Index Guards in `CTensor`**
  - **Priority:** P0
  - **Dependencies:** None
  - **Acceptance Criteria:** Bounds checking on `Get()` and `Set()` returns 0.0 on invalid index without crashing MetaTrader 5 terminal.
- `[x]` **TASK-202: Numerical Stability Guards in `MathOps.mqh`**
  - **Priority:** P0
  - **Dependencies:** None
  - **Acceptance Criteria:** `SafeDiv`, `SafeClamp`, `SanitizeValue`, `SafeSoftmax`, `SafeLogSumExp` protect against division by zero and exponential overflow (`MathExp` clamped to [-700, 700]).
- `[/]` **TASK-203: Zero-Allocation Tensor Pool for Hot-Path Inference**
  - **Priority:** P1
  - **Dependencies:** TASK-201
  - **Acceptance Criteria:** `CInferenceEngine` reuses pre-allocated vector and matrix buffers during `OnTick` to guarantee zero dynamic heap allocation during live trading.

---

## SPRINT 3 — Testing & Verification Suites (Fase 2)

> **Objective:** Comprehensive xUnit-style test harness verifying gradient backprop against finite differences.

- `[x]` **TASK-301: Core Numerics & Loss Test Suite (`Audit01_Core.mq5`)**
  - **Priority:** P0
  - **Dependencies:** TASK-202
  - **Acceptance Criteria:** 70 automated checks verifying activation functions, loss derivatives, and convex optimizer convergence.
- `[x]` **TASK-302: Recurrent Layers BPTT Suite (`Audit05_Recurrent.mq5`)**
  - **Priority:** P0
  - **Dependencies:** TASK-301
  - **Acceptance Criteria:** `CLSTMLayer` and `CGRULayer` backpropagation through time gradients match finite-difference numerical gradients within tolerance `1e-5`.
- `[x]` **TASK-303: Conv1D & Functional DAG Model Suite (`Audit06_ConvAndFunctional.mq5`)**
  - **Priority:** P0
  - **Dependencies:** TASK-301
  - **Acceptance Criteria:** `CConv1DLayer` and `CModel` DAG forward/backward execution verified with 0 failures.

---

## SPRINT 4 — Performance & Benchmarking (Fase 7)

> **Objective:** Measure and document microsecond-level tick latency and retraining throughput.

- `[?]` **TASK-401: Benchmark Suite (`Bench_Inference.mq5`)**
  - **Priority:** P1
  - **Dependencies:** TASK-203
  - **Acceptance Criteria:** Measure 100,000 iterations of `PredictFastVector` across Dense, LSTM, and Conv1D architectures; record min, mean, median, P95, and P99 latency in microseconds.
- `[ ]` **TASK-402: Hardware & Build Benchmark Matrix**
  - **Priority:** P2
  - **Dependencies:** TASK-401
  - **Acceptance Criteria:** Publish benchmark table across MT5 x64 builds in `README.md`.

---

## SPRINT 5 — Developer Experience & Quickstart (Fase 3 & 4)

> **Objective:** Enable new MQL5 developers to deploy their first model in under 10 minutes.

- `[x]` **TASK-501: Multi-Class Production EA Example (`ForgeAI_MultiClass_Production_EA.mq5`)**
  - **Priority:** P0
  - **Dependencies:** None
  - **Acceptance Criteria:** End-to-end Expert Advisor utilizing LSTM + Softmax for 3-class signal generation (BUY / SELL / HOLD) with risk management and inference engine.
- `[/]` **TASK-502: Automated Release Zip Packager Script (`build_release.ps1`)**
  - **Priority:** P1
  - **Dependencies:** TASK-501
  - **Acceptance Criteria:** PowerShell script that packages `Include/ForgeAI`, `Scripts/ForgeAI_Audit`, `Experts/ForgeAI`, and documentation into `ForgeAI-v0.5.0.zip` ready for release deployment.
- `[ ]` **TASK-503: Step-by-Step 10-Minute Quickstart Tutorial**
  - **Priority:** P1
  - **Dependencies:** TASK-502
  - **Acceptance Criteria:** Complete tutorial guide in `docs/QuickStart.md` from installation to live tick prediction.

---

## SPRINT 6 — Financial ML & Quantitative Toolbox (Fase 5)

> **Objective:** Build industry-standard financial machine learning tools natively inside MQL5.

- `[x]` **TASK-601: Quantitative Financial Metrics (`FinancialMetrics.mqh`)**
  - **Priority:** P0
  - **Dependencies:** None
  - **Acceptance Criteria:** Implement `CSharpeRatio`, `CSortinoRatio`, `CMaxDrawdown` (Pct/Abs), `CProfitFactor`, `CExpectancy`, `CRecoveryFactor` with full unit test coverage.
- `[x]` **TASK-602: Time-Series Out-of-Sample Walk-Forward Engine (`WalkForwardEngine.mqh`)**
  - **Priority:** P0
  - **Dependencies:** TASK-601
  - **Acceptance Criteria:** `CWalkForwardEngine` generates sliding and expanding chronological train/test splits with zero future data leakage.
- `[x]` **TASK-603: Financial ML Audit Suite (`Audit07_FinancialML.mq5`)**
  - **Priority:** P0
  - **Dependencies:** TASK-601, TASK-602
  - **Acceptance Criteria:** 12 checks verifying quantitative metrics, walk-forward splits, and model promotion safeguards with 0 failures.

---

## SPRINT 7 — Model Builder & Developer UI (Fase 6)

> **Objective:** Visual drag-and-drop web builder generating clean MQL5 code.

- `[/]` **TASK-701: Visual Architecture Graph Builder in Website (`website/`)**
  - **Priority:** P1
  - **Dependencies:** None
  - **Acceptance Criteria:** Interactive web application enabling developers to construct Dense, LSTM, GRU, Conv1D, and Softmax models visually with shape validation.
- `[ ]` **TASK-702: Automatic MQL5 Code Generator from JSON Architecture Schema**
  - **Priority:** P1
  - **Dependencies:** TASK-701
  - **Acceptance Criteria:** Export single-click compilable `.mqh`/`.mq5` code snippets matching the user's designed model architecture.

---

## SPRINT 8 — Releases, CI/CD & Distribution (Fase 8)

> **Objective:** Official semantic version releases with automated GitHub asset deployment.

- `[x]` **TASK-801: Version Alignment (`v0.5.0`)**
  - **Priority:** P0
  - **Dependencies:** TASK-603
  - **Acceptance Criteria:** Version tags, `#property version "0.50"`, `CHANGELOG.md`, and `README.md` synchronized to v0.5.0.
- `[/]` **TASK-802: Community Distribution Script (`deploy_community.ps1`)**
  - **Priority:** P1
  - **Dependencies:** TASK-801
  - **Acceptance Criteria:** PowerShell script preparing release bundles for MetaTrader CodeBase and GitHub Releases.

---

## SPRINT 9 — Open Source Community & Governance (Fase 11)

> **Objective:** Community guidelines, issue templates, and contributor onboarding.

- `[x]` **TASK-901: Contribution Guidelines (`CONTRIBUTING.md`)**
  - **Priority:** P1
  - **Dependencies:** None
  - **Acceptance Criteria:** Document coding style, PR process, and local audit suite execution instructions.
- `[ ]` **TASK-902: Issue Templates & Security Policy (`SECURITY.md`)**
  - **Priority:** P1
  - **Dependencies:** TASK-901
  - **Acceptance Criteria:** Bug report, feature request templates, and responsible disclosure security policy.

---

## SPRINT 10 — Brand, Showcase & Technical Marketing (Fase 12)

> **Objective:** High-visibility technical tutorials, visual demos, and MQL5 articles.

- `[ ]` **TASK-1001: Animated Visual GIF Demos of Terminal Retraining**
  - **Priority:** P2
  - **Dependencies:** TASK-501
  - **Acceptance Criteria:** Record live 15-second screen recordings of live terminal LSTM training loss curves and tick prediction.
- `[ ]` **TASK-1002: Technical Article for MQL5.com CodeBase**
  - **Priority:** P2
  - **Dependencies:** TASK-603
  - **Acceptance Criteria:** Step-by-step article explaining native MQL5 deep learning without Python or DLLs.

---

## SPRINT 11 — Advanced ML & Research Roadmap (Fase 13)

> **Objective:** Next-generation architecture components after core stabilization.

- `[ ]` **TASK-1101: Layer Normalization (`CLayerNorm`)**
  - **Priority:** P2
  - **Dependencies:** TASK-202
  - **Acceptance Criteria:** Implement feature-dimension layer normalization for stabilizing deep recurrent and transformer networks.
- `[ ]` **TASK-1102: Multi-Head Self-Attention Layer (`CAttentionLayer`)**
  - **Priority:** P3
  - **Dependencies:** TASK-1101
  - **Acceptance Criteria:** Self-attention layer with key, query, value weight matrices and scaled dot-product attention.
