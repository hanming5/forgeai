# ForgeAI MCP (Model Context Protocol) Server

The **ForgeAI MCP Server** connects LLMs (Cursor, Claude Desktop, VS Code, Gemini,
AutoGen, CrewAI) directly to your local MetaTrader 5 / ForgeAI environment.

Version: **0.9.0-rc1** — reported by `forgeai_get_system_info` and by the JSON-RPC
`initialize` handshake from a single constant in the script
(`FORGEAI_FRAMEWORK_VERSION`).

Standard Specification: Aligned with **Model Context Protocol** ([modelcontextprotocol.io](https://modelcontextprotocol.io/)).

---

## 🌐 MCP Ecosystem & modelcontextprotocol.io Registry

ForgeAI MCP Server supports all deployment models defined by the Model Context Protocol standard:

1. **Local STDIO Server:** Direct JSON-RPC standard I/O via Python or `uvx`.
2. **Remote Cloud Server:** Hosted SSE / HTTP serverless worker at `https://forgeai-blc.pages.dev/mcp-server`.
3. **Registry Discovery (.well-known/mcp.json):** Standard endpoint manifest conforming to `$schema: https://modelcontextprotocol.io/schemas/mcp.json`.
4. **Smithery & Glama Directories:** Native manifest integration via `smithery.yaml`.

---

## 🛠️ Exposed Tools

1. **`forgeai_install_framework`**: Installs or updates the ForgeAI Framework into MetaTrader 5 MQL5 Include directories without user intervention.
2. **`forgeai_validate_fss`**: Validates a strategy specification JSON payload (FSS schema) for dimensional shape compatibility and layer validities.
3. **`forgeai_generate_ea`**: Generates clean, production-grade MQL5 Expert Advisor code from an FSS JSON spec.
4. **`forgeai_get_system_info`**: Returns framework version, capability profile, latency stats, supported layers/optimizers/losses/metrics, kernel block and champion/challenger semantics.
5. **`forgeai_inspect_architecture`**: Analyzes layer stacks for parameter counts, memory footprint, and FLOPs.
6. **`mql5_compile`**: Executes MetaEditor CLI (`metaeditor.exe /compile`) and parses compilation errors and warnings.
7. **`forgeai_inspect_model`**: Reads model weights (`.bin`) or metadata files (`.meta`) and returns header details.

---

## ⚙️ Setup Instructions

### 1. Claude Desktop Configuration
Add the following to your `claude_desktop_config.json`:

#### Option A: Local STDIO (Python)
```json
{
  "mcpServers": {
    "forgeai": {
      "command": "python",
      "args": [
        "C:/path/to/MQL5/Include/ForgeAI/tools/mcp/forgeai_mcp_server.py"
      ]
    }
  }
}
```

#### Option B: Portable Execution via `uvx`
```json
{
  "mcpServers": {
    "forgeai": {
      "command": "uvx",
      "args": ["forgeai-mcp-server"]
    }
  }
}
```

#### Option C: Remote HTTP / SSE Endpoint
```json
{
  "mcpServers": {
    "forgeai-remote": {
      "httpUrl": "https://forgeai-blc.pages.dev/mcp-server"
    }
  }
}
```

---

### 2. Cursor / Windsurf / VS Code Configuration
In **Settings ➔ Features ➔ MCP Servers**:

- **Name**: `ForgeAI`
- **Type**: `command`
- **Command**: `python C:/path/to/MQL5/Include/ForgeAI/tools/mcp/forgeai_mcp_server.py`

---

## 🧪 Testing the MCP Server

Run a quick JSON-RPC test over stdio:

```bash
python forgeai_mcp_server.py
```

Paste request:
```json
{"jsonrpc": "2.0", "id": 1, "method": "tools/list"}
```

Confirm system info:
```json
{"jsonrpc": "2.0", "id": 2, "method": "tools/call", "params": {"name": "forgeai_get_system_info", "arguments": {}}}
```

Expect `version: "0.9.0-rc1"`, `capabilities` containing `kernel`, `plugins`,
`diagnostics`, `identity` and `champion_v2`.

---

## 🔗 Contract with the library

This server is tooling: it describes the library accurately. When a class is renamed, added or
removed in `Include/ForgeAI/`, the lists in `handle_get_system_info()` and the
`fss` validation in `handle_validate_fss()` must be updated in the same change.
