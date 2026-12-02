<p align="center">
  <img src="docs/logo.svg" alt="ForgeAI Logo" width="480">
</p>
<h1 align="center">ForgeAI</h1>

<p align="center">
  <b>Train and run neural networks inside MetaTrader 5. Pure MQL5. No DLLs. No Python.</b>
</p>
<p align="center">
  <img src="https://img.shields.io/badge/version-0.6.1-orange" alt="version">
  <img src="https://img.shields.io/badge/build-6230%20x64-green" alt="build">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="license">
  <img src="https://img.shields.io/badge/platform-MetaTrader%205-purple" alt="platform">
  <a href="https://github.com/ikhode/forgeai/actions/workflows/forgeai-ci.yml"><img src="https://github.com/ikhode/forgeai/actions/workflows/forgeai-ci.yml/badge.svg" alt="ForgeAI CI"></a>
</p>
<p align="center">
  🌐 <b><a href="https://forgeai-blc.pages.dev">Official Portal & Docs</a></b> | 🤖 <b><a href="https://forgeai-blc.pages.dev/mcp-server">Remote MCP Server</a></b> | 📖 <b><a href="https://github.com/ikhode/forgeai/wiki">GitHub Wiki</a></b>
</p>
---

## ⚡ 1-Second Installation (Cross-Platform)

Automated one-line installation across Windows, Linux, macOS, Wine, and CrossOver. Automatically detects all MetaTrader 5 data folders on your computer and installs/updates ForgeAI:

### 🪟 Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/ikhode/forgeai/main/install.ps1 | iex
```

### 🐧 Linux / 🍏 macOS / Wine / CrossOver / Git Bash (Bash)
```bash
curl -fsSL https://raw.githubusercontent.com/ikhode/forgeai/main/install.sh | bash
```

---

## Why ForgeAI?

MetaTrader 5 can run ONNX models natively, and for many projects the best workflow is still **train in Python, export to ONNX, run in MT5**. If that works for you, use it. ForgeAI exists for the cases where it doesn't.

| You need...                                              | Python + ONNX                      | ForgeAI                          |
| -------------------------------------------------------- | ---------------------------------- | -------------------------------- |
| State-of-the-art architectures, large models, GPU training | **Best choice**                    | Not the goal                     |
| Mature ecosystem (PyTorch, TF, scikit-learn)             | **Best choice**                    | No                               |
| **Retrain or fine-tune inside the terminal** (online learning, walk-forward on the VPS) | Needs an external pipeline         | **Built in**                     |
| **Zero external dependencies** (no Python, no DLL, no runtime on the VPS) | Model is self-contained, but training stack is not | **Single `.mqh` include**        |
| **Fully auditable source** you can read, step through and modify | Opaque runtime                     | **Plain MQL5**                   |
| **Encrypted / authenticated model files**                | Manual                             | **Built in (persistence v3)**    |
| Leakage-aware validation for time series                 | You build it                       | **Purged K-Fold + embargo included** |

**In short:** ForgeAI is for traders and developers who want a small, transparent, dependency-free learning stack that lives entirely inside MetaTrader, including the training loop.

> **Honest scope:** ForgeAI targets small to medium models (dense, LSTM/GRU, 1D conv) on CPU. It will not replace PyTorch for large-scale research, and no framework makes a strategy profitable by itself.
 
---

## Features

- **Keras-like APIs:** `CSequential` and `CModel` (functional, multi-input / multi-output DAG)
- **Layers:** Dense, LSTM, GRU, Bidirectional LSTM/GRU, Conv1D, MaxPool1D, LayerNorm, 1D Self-Attention, Dropout, Softmax
- **Full backpropagation**, including BPTT for recurrent layers, written entirely in MQL5
- **Optimizers:** SGD (+momentum), Adam, AdamW, RMSProp
- **Losses & metrics:** MSE, MAE, binary / categorical cross-entropy, accuracy, categorical accuracy, R²
- **Financial Quantitative Metrics:** Sharpe Ratio, Sortino Ratio, Max Drawdown (Pct/Abs), Profit Factor, Expectancy, Recovery Factor
- **Numerical guards** for live trading (NaN/Inf containment)
- **Validation for time series:** `CPurgedKFold` (purge + embargo), `CWalkForwardEngine` (expanding & sliding OOS splits), permutation feature importance, out-of-sample scalers
- **Persistence:** binary v2, plus authenticated and encrypted v3, with atomic writes
- **`CInferenceEngine`:** frozen, allocation-light hot path for tick-by-tick prediction
- **Replay buffer & Continual Learning:** `CAutoFeedback` with FixMatch confidence filtering, anchor grounding, and `CChampionChallenger` rollback safeguards against degradation
  Roadmap items (OpenCL acceleration, AutoML, more layers) are tracked in [ROADMAP.md](ROADMAP.md).

---

## Quickstart (5 minutes)

**1. Install**

Download or clone ForgeAI into your terminal's data folder:

```
MQL5/Include/ForgeAI/        <- library
MQL5/Scripts/ForgeAI_Audit/  <- audit suites
MQL5/Experts/ForgeAI/        <- example EAs
```

(In MetaEditor: *File → Open Data Folder*.)

**2. Verify the install**

Compile and run `Scripts/ForgeAI_Audit/Audit01_Core.mq5`. Expected: all checks pass, log written to `MQL5/Files/ForgeAI_Audit_Log.txt`.

**3. Build, train, predict**

```cpp
#include <ForgeAI/ForgeAI.mqh>
 
// 1. Define the model: LSTM -> Dense -> Softmax (BUY / SELL / HOLD)
CSequential model;
model.Add(new CLSTMLayer(16, 10, 4, false, INIT_GLOROT_UNIFORM, "lstm1"));
model.Add(new CDenseLayer(16, AF_RELU,   INIT_GLOROT_UNIFORM, "dense1"));
model.Add(new CDenseLayer(3,  AF_LINEAR, INIT_GLOROT_UNIFORM, "logits"));
model.Add(new CSoftmaxLayer("softmax"));
 
// 2. Compile
CAdam                    optimizer(0.005);
CCategoricalCrossEntropy loss;
CCategoricalAccuracy     metric;
model.Compile(&optimizer, &loss, &metric);
model.Build(40);   // 10 timesteps x 4 features
 
// 3. Freeze for fast inference
CInferenceEngine engine;
engine.Freeze(&model);
 
vector probs;
engine.PredictFastVector(X_live, probs);   // probs[0]=BUY, [1]=SELL, [2]=HOLD
```

Full working example: [`Experts/ForgeAI/ForgeAI_MultiClass_Production_EA.mq5`](Experts/ForgeAI/ForgeAI_MultiClass_Production_EA.mq5)
<!-- Verified 2026-12-01: Experts/ForgeAI/ForgeAI_MultiClass_Production_EA.mq5 exists and compiles. -->
 
---

## Validation you can reproduce

Trust in a numerical library comes from checks, not claims. ForgeAI ships nine audit suites that you can run yourself in MetaEditor:

| Suite                       | What it checks                                                        |
| --------------------------- | --------------------------------------------------------------------- |
| `Audit01_Core`              | numerics, activations, losses, gradient checks, optimizers            |
| `Audit02_Models`            | XOR, OLS, sin(x), moons, one-vs-rest, autoencoder, callbacks, metrics |
| `Audit03_Prod`              | persistence, encryption, inference engine, replay buffer, purged CV   |
| `Audit04_External`          | closed-form and IRLS/Newton solutions, hand-coded backprop cross-checks |
| `Audit05_Recurrent`         | LSTM / GRU gradients vs finite differences                            |
| `Audit06_ConvAndFunctional` | Conv1D, MaxPool1D, functional DAG forward / backward                  |
| `Audit07_FinancialML`       | Sharpe, Sortino, MaxDD, Profit Factor, Walk-Forward & Champion/Challenger |
| `Audit08_v060`              | LayerNorm, self-attention, LR schedulers, gradient clipping, class weights |
| `Audit09_Bidirectional`     | BiLSTM / BiGRU shapes, both-direction gradients, `returnSequences` BPTT    |

<!-- CI: .github/workflows/forgeai-ci.yml runs the MetaEditor compile gate on a Windows runner when the repository variable METAEDITOR_PATH is set. Local usage: tools/ci/run_audits.ps1 (see docs/ci.md). -->
Latest recorded run (v0.6.1 + v0.7.0 bidirectional layers): **300 checks across nine suites, 0 failures.**
Most recent suites re-run and verified end to end: `Audit05_Recurrent` (9/9),
`Audit06_ConvAndFunctional` (10/10), `Audit07_FinancialML` (12/12),
`Audit08_v060` (20/20), `Audit09_Bidirectional` (23/23) and `Bench_Inference` (11/11). All audit scripts compile
with 0 errors and 0 warnings.

Reproduce the compile gate yourself (fails unless every program is clean):

```powershell
powershell -ExecutionPolicy Bypass -File tools\ci\run_audits.ps1 -SkipRun
```

## Benchmarks

<!-- Numbers measured with Bench_Inference v0.7.0 on 2026-12-02; see docs/benchmarks.md for the run context. -->

Measured with `CInferenceEngine` (10,000 calls after warm-up), MT5 build 6230,
x64, 16 CPU cores, 16 GB RAM, OpenCL unavailable. Full context and caveats:
[`docs/benchmarks.md`](docs/benchmarks.md).

| Architecture                       | Input     | Mean latency | Throughput      |
| ---------------------------------- | --------- | -----------: | --------------: |
| Dense MLP 20-64-32-3 + Softmax      | 20        | **1.201 µs** | 832,501 preds/s |
| LSTM 10x4 -> 16 -> 3               | 40 (10x4) | **10.887 µs**| 91,851 preds/s  |
| GRU 10x4 -> 16 -> 3                | 40 (10x4) | **11.258 µs**| 88,829 preds/s  |
| Conv1D 10x4 -> 8 filters -> 3      | 40 (10x4) | **3.191 µs** | 313,411 preds/s |
| LayerNorm + Self-Attention -> 3    | 40 (10x4) | **2.260 µs** | 442,576 preds/s |
| BiLSTM 10x4 -> 2x16 -> 3           | 40 (10x4) | **21.776 µs**| 45,922 preds/s  |
| BiGRU 10x4 -> 2x16 -> 3            | 40 (10x4) | **22.368 µs**| 44,706 preds/s  |

| Training (measured)                | Workload                 | Result            |
| ---------------------------------- | ------------------------ | ----------------- |
| `CSequential::Fit` (Adam, dense)    | 3 epochs x 2,000 samples | **26.7 ms**       |
| Throughput                          |                          | 224,391 samples/s |

Reproduce with `Scripts/ForgeAI_Audit/Bench_Inference.mq5`.
 
---

## 🤖 LLM & AI Agent Ecosystem (MCP Server & Agent Skills)

ForgeAI provides native tools and schemas for developers programming with **LLMs (Cursor, Claude Code, Gemini CLI, AutoGen, CrewAI)**:

- **Remote Cloudflare MCP Server**: Production MCP endpoint live at `https://forgeai-blc.pages.dev/mcp-server` for zero-setup AI tools.
- **Model Context Protocol (MCP Server)**: Exposes JSON strategy validation (`forgeai_validate_fss`), EA code generation (`forgeai_generate_ea`), system info (`forgeai_get_system_info`), and model architecture analysis (`forgeai_inspect_architecture`).
- **ForgeAI Strategy Specification (FSS JSON)**: [`schemas/fss_schema.json`](schemas/fss_schema.json) - Declarative strategy schema preventing code syntax hallucinations.
- **Agent Skill**: [`skills/forgeai_mql5_skill.md`](skills/forgeai_mql5_skill.md) - Pre-packaged prompt skill for AI coding assistants.
- **Integration Guide**: [`docs/llm_agent_integration.md`](docs/llm_agent_integration.md) & [`tools/mcp/README.md`](tools/mcp/README.md).

---

## A note on trading

ForgeAI is a **machine learning library**, not a trading strategy. Models trained on market data overfit easily, and past performance does not predict future results. The included examples demonstrate the API and the validation tooling; they are not investment advice.

## Contributing

Contributions are welcome, especially:

- new layers (BatchNorm, LayerNorm, attention)
- documentation and tutorials
- benchmarks on different hardware
- bug reports with a minimal reproducing script
  See [CONTRIBUTING.md](CONTRIBUTING.md) and the issues labeled [`good first issue`](../../labels/good%20first%20issue).

## Community

- Discussion and questions: [GitHub Discussions](../../discussions)
- MQL5 community: [MQL5 Article & CodeBase Draft](docs/mql5_article_draft.md)
## License

MIT © ForgeAI Contributors. See [LICENSE](LICENSE).