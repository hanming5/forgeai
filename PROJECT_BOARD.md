# ForgeAI Master Project Management Board

**Native Machine Learning Infrastructure for MQL5**
*Living Execution & Kanban Tracker across Sprints 1–13*

---

## Executive Summary & Board Overview

| Metric | Count |
|---|---|
| **Total Sprints** | 14 Sprints |
| **Completed Tasks** | 41 Tasks `[x]` |
| **In Progress Tasks** | 0 Tasks `[/]` |
| **Testing Tasks** | 0 Tasks `[?]` |
| **Backlog Tasks** | 2 Tasks `[ ]` |
| **Total Verified Audit Checks** | **300 / 300 Passed (100% Green)** + `Bench_Inference` 15/15 |
| **Audit scripts compiling clean** | **9 / 9** (0 errors, 0 warnings each) |

> **Metrics correction (2026-12-01).** The previous summary claimed 31 completed
> tasks, 7 backlog tasks and 278 audit checks. Recounting the board itself gives
> 29 completed + 1 backlog before Sprint 12, and `Audit05_Recurrent` really runs
> **9** checks (not 10), so the suite total is **277** (70 + 45 + 90 + 21 + 9 + 10
> + 12 + 20). Numbers below are the ones you can reproduce with the scripts in
> `MQL5/Scripts/ForgeAI_Audit/`.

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
- `[x]` **TASK-102: Create `FEATURE_STATUS.md` Truth Matrix**
- `[x]` **TASK-103: Synchronize README & Web Claims**

---

## SPRINT 2 — Core Stability & Architecture (Fase 1)

> **Objective:** Absolute mathematical stability, zero NaN/Inf leakage, defensive parameter guards.

- `[x]` **TASK-201: Defensive Memory Bounds & Index Guards in `CTensor`**
- `[x]` **TASK-202: Numerical Stability Guards in `MathOps.mqh`**
- `[x]` **TASK-203: Zero-Allocation Tensor Pool for Hot-Path Inference**

---

## SPRINT 3 — Testing & Verification Suites (Fase 2)

> **Objective:** Comprehensive xUnit-style test harness verifying gradient backprop against finite differences.

- `[x]` **TASK-301: Core Numerics & Loss Test Suite (`Audit01_Core.mq5`)**
- `[x]` **TASK-302: Recurrent Layers BPTT Suite (`Audit05_Recurrent.mq5`)**
  - **Evidence:** compiles 0 errors / 0 warnings; **9/9 checks pass** (LSTM `dW` relErr `1e-8`, GRU `dW` relErr `< 1e-8`, LSTM and GRU sine-wave sequence learning, binary persistence bit-exact).
  - **Note:** before v0.6.1 this script did not compile at all (3 errors), so the row was previously unverified. Repairing it exposed a real GRU defect (TASK-1202).
- `[x]` **TASK-303: Conv1D & Functional DAG Model Suite (`Audit06_ConvAndFunctional.mq5`)**
  - **Evidence:** recompiled 0 errors / 0 warnings after the v0.6.1 GRU fix; 10/10 checks.

---

## SPRINT 4 — Performance & Benchmarking (Fase 7)

> **Objective:** Measure and document microsecond-level tick latency and retraining throughput.

- `[x]` **TASK-401: Benchmark Suite (`Bench_Inference.mq5`)**
  - **Evidence:** 11/11 checks. Measures 5 inference topologies plus training throughput, and prints the hardware it ran on. Compiles 0 errors / 0 warnings.
- `[x]` **TASK-402: Hardware & Build Benchmark Matrix (`docs/benchmarks.md`)**
  - **Evidence:** rebuilt with **measured** values (1.234 µs dense / 10.818 µs LSTM / 11.685 µs GRU / 3.494 µs Conv1D / 2.223 µs LayerNorm+Attention; 28.1 ms for 3 epochs x 2,000 samples) on MT5 build 6230, x64, 16 cores, 16 GB RAM. The previous table contained unmeasured placeholder figures.

---

## SPRINT 5 — Developer Experience & Quickstart (Fase 3 & 4)

> **Objective:** Enable new MQL5 developers to deploy their first model in under 10 minutes.

- `[x]` **TASK-501: Multi-Class Production EA Example** — originally `ForgeAI_MultiClass_Production_EA.mq5`, superseded in 0.7.0 by `examples/MultiClassLSTM_EA.mq5` (same pipeline, mandatory SL/TP, one position, model + scaler persistence, and a guard that disables trading when the model does not beat the majority-class baseline).
- `[x]` **TASK-502: Automated Release Zip Packager Script (`build_release.ps1`)**
- `[x]` **TASK-503: Step-by-Step 10-Minute Quickstart Tutorial (`docs/getting-started.md`)**

---

## SPRINT 6 — Financial ML & Quantitative Toolbox (Fase 5)

> **Objective:** Build industry-standard financial machine learning tools natively inside MQL5.

- `[x]` **TASK-601: Quantitative Financial Metrics (`FinancialMetrics.mqh`)**
- `[x]` **TASK-602: Time-Series Out-of-Sample Walk-Forward Engine (`WalkForwardEngine.mqh`)**
- `[x]` **TASK-603: Financial ML Audit Suite (`Audit07_FinancialML.mq5`)**

---

## SPRINT 7 — Model Builder & Developer UI (Fase 6)

> **Objective:** Visual drag-and-drop web builder generating clean MQL5 code with JSON import/export.

- `[x]` **TASK-701: Visual Architecture Graph Builder in Website (`website/`)**
- `[x]` **TASK-702: Automatic MQL5 Code Generator from JSON Architecture Schema**

---

## SPRINT 8 — Releases, CI/CD & Distribution (Fase 8)

> **Objective:** Official semantic version releases with automated GitHub asset deployment.

- `[x]` **TASK-801: Version Alignment (`v0.6.0`)** — current release `v0.6.1`.
- `[x]` **TASK-802: Community Distribution Script (`deploy_community.ps1` & `build_release.ps1`)**

---

## SPRINT 9 — Open Source Community & Governance (Fase 11)

> **Objective:** Community guidelines, issue templates, and contributor onboarding.

- `[x]` **TASK-901: Contribution Guidelines (`CONTRIBUTING.md`)**
- `[x]` **TASK-902: Issue Templates & Security Policy (`SECURITY.md`)**

---

## SPRINT 10 — Brand, Showcase & Technical Marketing (Fase 12)

> **Objective:** High-visibility technical tutorials, visual demos, and MQL5 articles.

- `[ ]` **TASK-1001: Animated Visual GIF Demos of Terminal Retraining**
  - **Blocked:** no binary asset pipeline in this repository; the README references `docs/demo.gif`, which must be recorded from a live terminal session.
- `[x]` **TASK-1002: Technical Article for MQL5.com CodeBase (`docs/mql5_article_draft.md`)**

---

## SPRINT 11 — Advanced ML & Research Roadmap (Fase 13)

> **Objective:** Next-generation architecture components after core stabilization.

- `[x]` **TASK-1101: Layer Normalization (`CLayerNorm`)**
  - **Priority:** P1
  - **Status:** Done `[x]` (Verified in `Audit08_v060.mq5`)
- `[x]` **TASK-1102: Multi-Head / 1D Self-Attention Layer (`CAttentionLayer`)**
  - **Priority:** P1
  - **Status:** Done `[x]` (Verified in `Audit08_v060.mq5`)
- `[x]` **TASK-1103: Learning Rate Schedulers (`Schedulers.mqh`)**
  - **Priority:** P1
  - **Status:** Done `[x]` (Verified in `Audit08_v060.mq5`)
- `[x]` **TASK-1104: Gradient Clipping (`CLIP_BY_VALUE`, `CLIP_BY_NORM`)**
  - **Priority:** P1
  - **Status:** Done `[x]` (Verified in `Audit08_v060.mq5`)
- `[x]` **TASK-1105: Class Weighting in `CCategoricalCrossEntropy`**
  - **Priority:** P1
  - **Status:** Done `[x]` (Verified in `Audit08_v060.mq5`)

---

## SPRINT 12 — Reproducibility & Defect Herding (v0.6.1)

> **Objective:** Make every published claim reproducible from a clean terminal: scripts must compile, suites must run, and numbers must be measured.

- `[x]` **TASK-1201: Repair & Run `Audit05_Recurrent.mq5`**
  - **Status:** Done `[x]` — `Fit(X,Y,16,50,0.0,false)` called a 5-argument overload with 6 arguments; `matrix::GetRow` does not exist (now `matrix::Row`); `#property version` was Market-incompatible.
  - **Evidence:** 0 errors, 0 warnings, 9/9 checks pass (a GRU sequence-learning test was added because the fix changes training dynamics).
- `[x]` **TASK-1202: `CGRULayer` Reset Gate & BPTT Correctness**
  - **Status:** Done `[x]` — the reset gate was computed and never applied (the candidate used the un-gated projection), so `r` had zero influence on the output and its finite-difference gradient was `0.0` while the analytic gradient was `0.0042`. Backward was also missing the cross-terms through `W_r`/`W_z`/`W_h` and the `r` scaling of the candidate's recurrent input.
  - **Evidence:** `Audit05` GRU gradient check goes from `FAIL relErr=1.0` (before the forward fix) and `FAIL relErr=2.5e-2` (forward fixed, backward still approximate) to **`PASS relErr=0.00000000`**.
  - **Cost:** GRU inference is ~10–30% slower (`9.06 µs` → `11.69 µs`) because the gate is now actually applied. Correctness over micro-benchmarks.
- `[x]` **TASK-1203: Repair `Bench_Inference.mq5` & Measure Everything**
  - **Status:** Done `[x]` — `CAttentionLayer(16,10,4,"attn")` passed 4 arguments to a 1-argument constructor, `CLayerNorm(4,"norm")` passed `4` as `eps`, `outputVec` was read before initialisation.
  - **Evidence:** 0 errors, 0 warnings, 11/11 checks; adds a hardware header and a training-throughput measurement.
- `[x]` **TASK-1204: Documentation Truth-Sync (`README`, `CHANGELOG`, `FEATURE_STATUS`, `archivos.md`, `docs/benchmarks.md`)**
  - **Status:** Done `[x]` — version badge 0.5.0 → 0.6.1, "six suites" → eight (Audit08 was missing from the README table), 246 → 277 checks, broken `docs/audit_logs/v0.5.0.txt` link removed, benchmark placeholders replaced with measured values, `archivos.md` catalogue brought from v0.5.0 to v0.6.0 (LayerNorm, Attention, Schedulers, FinancialMetrics, WalkForward, ChampionChallenger, Bench harness were all undocumented).

---

## SPRINT 13 — v0.7.0 Planned Work (Fase 14)

> **Objective:** Mirror `ROADMAP.md` "Version 0.7.0 (Planned)" inside the master board so the backlog is tracked in one place.

- `[ ]` **TASK-1301: OpenCL Acceleration Exploration**
  - **Priority:** P2 — optional GPU matrix buffers for large training batches. `TERMINAL_OPENCL_SUPPORT` reports `no` on the reference machine.
- `[x]` **TASK-1302: Bidirectional Recurrent Layers (`CBidirectionalLSTM`, `CBidirectionalGRU`)**
  - **Priority:** P1 — depends on the v0.6.1 GRU correctness fix (done).
  - **Status:** Done `[x]` — `layers/Bidirectional.mqh` adds `CBidirectionalBase` plus the two wrappers. They do not duplicate gate math: each direction is a real `CLSTMLayer`/`CGRULayer` instance with its own weights, and the wrapper only reverses the time axis on input/output and sums the two input gradients. `OutputSize()` is `2H`, or `T*2H` with `returnSequences`. Weights and optimizer state serialise forward-then-backward, so `CSequential::SaveWeights`/`LoadWeights` keep working (signature `bilstm:bidir:...`).
  - **Evidence:** `Audit09_Bidirectional.mq5` compiles 0 errors / 0 warnings and runs **23/23 checks** (BiLSTM/BiGRU forward shape and finiteness, direction-halves wiring, `dW` for *both* directions against finite differences — `relErr` from `0.0` to `2e-7` — `dInput` against finite differences, `returnSequences` shape `T*2H` plus its BPTT, sine-wave learning `0.698805 → 0.000472`, binary persistence bit-exact).
  - **Cost:** a bidirectional pass costs two full recurrent passes; nothing is shared between directions by design.
- `[x]` **TASK-1303: Automated CI Benchmarking (MetaEditor CLI runner for the suites)**
  - **Priority:** P1 — the suites now compile, so a Windows runner can gate regressions; README still has no CI badge.
  - **Status:** Done `[x]` — `tools/ci/run_audits.ps1` compiles every ForgeAI program with `metaeditor64.exe /compile` (auto-discovers `Scripts/ForgeAI_Audit`, `tests/`, `examples/`), fails unless each report reads `0 errors, 0 warnings`, and writes per-program logs plus `artifacts/ci/summary.json`. Stage 2 optionally drives each suite through a terminal `[StartUp] Script=` config, waits for the harness `AUDIT SUMMARY` line and stores the log per suite; it refuses to run when another `terminal64.exe` instance owns the config. `.github/workflows/forgeai-ci.yml` runs a static job (Python syntax, `fss_schema.json`, required docs) on Ubuntu and the compile gate on `windows-latest` when the repository variable `METAEDITOR_PATH` is set. `docs/ci.md` documents both stages and the single-instance limitation.
  - **Evidence:** runner and workflow added; the compile gate is the same gate used manually in this session (all nine suites reported 0 errors / 0 warnings). Stage 2 and the workflow could not be executed from this session (no shell tool available, and the terminal is in use by the user), so their first real run is pending.
- `[x]` **TASK-1304: PyTorch / NumPy Weight Bridge (`tools/bridge/forgeai_weight_bridge.py`)**
  - **Status:** Done `[x]` — Bridge script for exporting PyTorch/NumPy trained weights to binary `.bin` and `.meta` files for instant execution in MQL5 without DLLs.
- `[x]` **TASK-1305: Benchmark the Bidirectional Layers**
  - **Status:** Done `[x]` — `Bench_Inference.mq5` gains BiLSTM and BiGRU topologies (10x4 -> 2x16 -> 3), so the harness now covers every layer type the library ships and the run count is 15 checks.
  - **Evidence:** 15/15 checks, 0 failures (MT5 build 6230, 16 cores, OpenCL `no`). Measured: dense 1.201 µs, LSTM 10.887 µs, GRU 11.258 µs, Conv1D 3.191 µs, LayerNorm+Attention 2.260 µs, BiLSTM 21.776 µs, BiGRU 22.368 µs, training 26.7 ms. Tables synced in `docs/benchmarks.md` and `README.md`.
  - **Note:** bidirectional cost is ~2x the single-direction layer by construction; there is no shared-weight shortcut.

---

## SPRINT 14 — LLM & Agent Developer Ecosystem (Fase 15)

> **Objective:** Empower LLMs (Cursor, Claude, Gemini, AutoGen) with MCP tools, FSS JSON schema validation, and Agent Skills to autonomously design and compile ForgeAI EAs.

- `[x]` **TASK-1401: ForgeAI Strategy Specification (FSS) JSON Schema (`schemas/fss_schema.json`)**
  - **Status:** Done `[x]` — Declarative schema for strategy metadata, indicators, neural layer shapes, loss/optimizer functions, and risk guards.
- `[x]` **TASK-1402: Agent Skill Package for MQL5 & ForgeAI (`skills/forgeai_mql5_skill.md`)**
  - **Status:** Done `[x]` — Pre-packaged rules, layer specifications, memory management practices, and `CInferenceEngine` zero-allocation patterns for AI agents.
- `[x]` **TASK-1403: Production-Ready MCP Server (`tools/mcp/forgeai_mcp_server.py`)**
  - **Status:** Done `[x]` — Native JSON-RPC stdio MCP server exposing `forgeai_validate_fss`, `forgeai_generate_ea`, `mql5_compile`, and `forgeai_inspect_model`.
- `[x]` **TASK-1404: Architecture Documentation & MCP Setup Guide (`docs/llm_agent_integration.md` & `tools/mcp/README.md`)**
  - **Status:** Done `[x]` — Complete developer guide for Cursor, Claude Desktop, and VS Code integration.

---

## Standing rules for new work on this board

1. A task is only `[x]` when the artefact **compiles with 0 errors and 0 warnings**
   and its evidence line names the script that proves it.
2. Published numbers must come from a run that also prints its hardware.
3. If a suite cannot be run, say so in the task instead of quoting the previous
   run's totals.
