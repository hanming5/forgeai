# ForgeAI Studio — Technical Architecture & Master Playground Vision

> **Scope note.** This is a *product roadmap*, not a specification of the MQL5
> library. Nothing here is a dependency of `ForgeAI.mqh`. The library contract
> lives in `docs/ARCHITECTURE.md`; this document describes a possible visual
> builder and hosting product built on top of it.

**The Native MQL5 AI Development Playground**  
*Design. Train. Generate. Validate.*

---

## 🏛️ Executive Vision

**ForgeAI Studio** transforms ForgeAI from a machine learning library into a complete visual strategy development environment, neural network model builder, and Expert Advisor (`.mq5`) generator.

```text
FORGEAI STUDIO (Native MQL5 AI Development Environment)
├── EA Visual Builder (React Flow)
├── Neural Model Builder (Tensor Shapes & Layer Canvas)
├── MQL5 Playground (Monaco Code Editor)
├── Backtest & Analytics Dashboard (MT5 Strategy Tester Reports)
└── AI Strategy Assistant (Prompt-to-FSS Architecture)
        │
        ▼
ForgeAI Strategy Specification (FSS JSON)
        │
        ▼
ForgeAI Engine (MQL5 Generator + ML API)
        │
        ▼
MetaTrader 5 Execution Bridge (Windows Local Agent / MetaEditor CLI)
```

---

## 🧩 Key Architecture Modules

### Módulo A — EA Visual Builder (React Flow)
- Interactive node-based canvas for strategy logic.
- Node Categories:
  - **Market Data**: Symbol (`EURUSD`), Timeframe (`M15`), Rates (OHLCV).
  - **Indicators & Features**: EMA, RSI, MACD, ATR, Bollinger, Custom Features.
  - **ForgeAI Model**: Inference Model Node, Confidence Threshold, Signal Classifier.
  - **Trading Logic**: Entry/Exit conditions, Crosses, Filters, Spread guards.
  - **Risk Management**: Lot sizing, Stop Loss, Take Profit, Max Drawdown limits.

### Módulo B — Neural Model Builder
- Visual neural topology constructor for ForgeAI v0.6.0.
- Layer Catalog: `CDenseLayer`, `CLSTMLayer`, `CGRULayer`, `CConv1DLayer`, `CLayerNorm`, `CAttentionLayer`, `CDropoutLayer`, `CSoftmaxLayer`.
- Real-time shape inference, parameter counts, and compatibility checks.

### Módulo C — MQL5 Playground (Monaco Editor)
- Embedded VS Code experience (`Monaco Editor`).
- Features: MQL5 syntax highlighting, ForgeAI API autocomplete, code formatting, `.mq5` / `.mqh` file downloads.

### Módulo D — Backtest & Analytics
- MetaTrader 5 Strategy Tester report visualizer.
- Renders Equity Curves, Drawdown Graphs, Sharpe Ratio, Sortino Ratio, Profit Factor, Trade Distributions.

### Módulo E — AI Strategy Assistant
- Conversational assistant converting user prompts into validated **ForgeAI Strategy Specification (FSS)** schemas and clean MQL5 code.

---

## 📜 ForgeAI Strategy Specification (FSS) Schema

To ensure decoupling between the visual UI and MQL5 code generation, all strategies are represented using an intermediate JSON specification (**FSS**):

```json
{
  "name": "ForgeAI_LSTM_Attention_EA",
  "symbol": "GOLD",
  "timeframe": "PERIOD_M5",
  "model": {
    "architecture": "sequential",
    "layers": [
      { "type": "CLSTMLayer", "units": 16, "timesteps": 10, "features": 4 },
      { "type": "CLayerNorm", "features": 16 },
      { "type": "CAttentionLayer", "units": 16, "timesteps": 10, "features": 16 },
      { "type": "CDenseLayer", "units": 3, "activation": "AF_LINEAR" },
      { "type": "CSoftmaxLayer" }
    ],
    "optimizer": "CAdam",
    "learningRate": 0.005,
    "loss": "CCategoricalCrossEntropy"
  },
  "risk": { "lotSize": 0.01, "stopLossPips": 200, "takeProfitPips": 400 }
}
```

---

## 🔗 MT5 Execution Bridge & Local Agent

```text
ForgeAI Studio (Web UI)
      │ (Secure WebSocket)
      ▼
Windows Local Agent (CLI)
      │
      ├─► Executing: metaeditor.exe /compile:"path\to\EA.mq5" /log
      └─► Reading:   metaeditor.log & Strategy Tester Reports (.htm/.xml)
```

1. **Local Agent**: A lightweight Go/Node.js desktop binary running on the user's Windows machine.
2. **MetaEditor Integration**: Compiles `.mq5` scripts directly via command line `metaeditor.exe /compile` and captures error logs.
3. **Strategy Tester Runner**: Launches MT5 tester configs, retrieves backtest trade logs, and sends equity data back to ForgeAI Studio.

---

## 🗓️ Implementation Roadmap (3 Stages)

| Stage | Name | Key Deliverables |
|---|---|---|
| **Etapa 1 (MVP)** | **ForgeAI Playground** | Next.js + React Flow + Monaco Editor + FSS JSON Spec + MQL5 Code Generator |
| **Etapa 2** | **ForgeAI Execution Lab** | Windows Local Agent + MetaEditor CLI Compiler + Strategy Tester Analytics |
| **Etapa 3** | **ForgeAI Intelligence Studio** | AI Strategy Assistant + Model Registry + Cloud Execution option |
