# ForgeAI LLM & Agent Integration Architecture

**Empowering LLMs & Quantitative Agents with Native MQL5 Capabilities**

---

## 🏛️ Executive Summary

ForgeAI provides an open, standard-compliant ecosystem for **LLMs (Large Language Models)** and **Quantitative AI Agents** (Cursor, Claude Code, Gemini CLI, AutoGen, CrewAI) to design, validate, compile, and optimize MQL5 Expert Advisors on MetaTrader 5.

```text
       Developer / Prompt (Natural Language)
                         │
                         ▼
           LLM Agent (Cursor / Claude / Gemini)
                         │
        (Model Context Protocol - MCP JSON-RPC)
                         │
                         ▼
              ForgeAI MCP Server
   ┌─────────────────────┼─────────────────────┐
   ▼                     ▼                     ▼
FSS Schema         MQL5 Code Generator     MetaEditor CLI
Validation         (Deterministic MQL5)    (metaeditor.exe)
```

---

## 🧩 Architectural Components

### 1. ForgeAI Strategy Specification (FSS JSON)
- **Path**: `Include/ForgeAI/schemas/fss_schema.json`
- Declarative JSON schema serving as the contract between natural language prompts and MQL5 code generation.
- Prevents LLM code syntax alucinations by decoupling logic specification from code emission.

### 2. Agent Skill (`forgeai-mql5`)
- **Path**: `Include/ForgeAI/skills/forgeai_mql5_skill.md`
- Context package for agents detailing ForgeAI API usage, layer constructors, memory management rules, and `CInferenceEngine` hot-path execution patterns.

### 3. Model Context Protocol (MCP Server)
- **Path**: `Include/ForgeAI/tools/mcp/forgeai_mcp_server.py`
- Exposes tools to LLMs for validation, code generation, compilation, and model binary inspection.

---

## 🚀 Autonomous Agent Feedback Loop

```text
[Prompt] ──► [LLM Agent] ──► [FSS JSON Spec]
                                  │
                                  ▼
[Compile Log] ◄── [MetaEditor CLI] ◄── [ForgeAI MCP Generator]
     │                                    │
     └── (If compilation error) ──────────┘
```

When connected to MetaTrader 5 via the MCP Server, the LLM agent achieves **autonomous code self-correction**:
1. Generates FSS JSON strategy spec.
2. Generates MQL5 code via `forgeai_generate_ea`.
3. Compiles the `.mq5` via `mql5_compile`.
4. If warnings/errors exist, reads logs and auto-corrects code until compilation is 100% clean.
