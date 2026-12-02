# ForgeAI MCP (Model Context Protocol) Server

The **ForgeAI MCP Server** connects LLMs (Cursor, Claude Desktop, VS Code, Gemini, AutoGen, CrewAI) directly to your local MetaTrader 5 / ForgeAI environment.

---

## 🛠️ Exposed Tools

1. **`forgeai_validate_fss`**: Validates a strategy specification JSON payload (FSS schema) for dimensional shape compatibility and layer validities.
2. **`forgeai_generate_ea`**: Generates clean, production-grade MQL5 Expert Advisor code from an FSS JSON spec.
3. **`mql5_compile`**: Executes MetaEditor CLI (`metaeditor.exe /compile`) and parses compilation errors and warnings.
4. **`forgeai_inspect_model`**: Reads model weights (`.bin`) or metadata files (`.meta`) and returns header details.

---

## ⚙️ Setup Instructions

### 1. Claude Desktop Configuration
Add the following to your `claude_desktop_config.json`:

```json
{
  "mcpServers": {
    "forgeai": {
      "command": "python",
      "args": [
        "C:/Users/SATAP/AppData/Roaming/MetaQuotes/Terminal/D0E8209F77C8CF37AD8BF550E51FF075/MQL5/Include/ForgeAI/tools/mcp/forgeai_mcp_server.py"
      ]
    }
  }
}
```

### 2. Cursor IDE Configuration
In **Cursor Settings ➔ Features ➔ MCP Servers**:

- **Name**: `ForgeAI`
- **Type**: `command`
- **Command**: `python C:/Users/SATAP/AppData/Roaming/MetaQuotes/Terminal/D0E8209F77C8CF37AD8BF550E51FF075/MQL5/Include/ForgeAI/tools/mcp/forgeai_mcp_server.py`

---

## 🧪 Testing the MCP Server

You can run a quick JSON-RPC test over stdio:

```bash
python forgeai_mcp_server.py
```

Paste request:
```json
{"jsonrpc": "2.0", "id": 1, "method": "tools/list"}
```
