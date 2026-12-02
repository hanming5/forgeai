# Welcome to the ForgeAI Wiki 🧠⚡

**ForgeAI** is the premiere Deep Learning Framework written in 100% native MQL5 for MetaTrader 5. It runs neural networks directly inside MT5 with **zero DLLs, zero Python runtime on VPS, and zero external dependencies**.

---

## 🔗 Quick Links & Resources

- 🌐 **Official Web Portal**: [https://forgeai-blc.pages.dev](https://forgeai-blc.pages.dev)
- 🤖 **Remote Cloudflare MCP Server Endpoint**: `https://forgeai-blc.pages.dev/mcp-server`
- 📁 **GitHub Repository**: [https://github.com/ikhode/forgeai](https://github.com/ikhode/forgeai)

---

## 📑 Wiki Contents

1. **[Getting Started](Getting-Started)** - 1-second cross-platform installation and 5-minute quickstart.
2. **[Architecture & Layers](Architecture-and-Layers)** - Deep dive into `CSequential`, `CInferenceEngine`, Attention layers, and Optimizers.
3. **[MCP Server & AI Agent Integration](MCP-Server-Integration)** - Connecting Cursor, Claude Code, and Gemini CLI to ForgeAI remote MCP tools.
4. **[Validation & Audit Suites](Validation-and-Audits)** - 300 automated numerical checks and time-series purged cross-validation.
5. **[Benchmarks](Benchmarks)** - Latency metrics (~1.2µs for Dense, ~2.2µs for Self-Attention).

---

## ⚡ 1-Second Installation

### 🪟 Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/ikhode/forgeai/main/install.ps1 | iex
```

### 🐧 Linux / 🍏 macOS / Wine / Git Bash (Bash)
```bash
curl -fsSL https://raw.githubusercontent.com/ikhode/forgeai/main/install.sh | bash
```
