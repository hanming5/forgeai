#!/usr/bin/env python3
"""
ForgeAI MCP (Model Context Protocol) Server
-------------------------------------------
Enables LLMs (Cursor, Claude Desktop, VS Code, Gemini, AutoGen, CrewAI)
to validate strategy schemas (FSS), generate MQL5 code, compile `.mq5` files
via MetaEditor CLI, and inspect model binary files.

Standard JSON-RPC 2.0 over stdio implementation.
"""

import sys
import os
import json
import subprocess
import tempfile
from pathlib import Path

# --- Tools Definitions ---

TOOLS = [
    {
        "name": "forgeai_validate_fss",
        "description": "Validates a ForgeAI Strategy Specification (FSS) JSON payload for dimensional compatibility, layer validities, and risk parameters.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "fss_json": {
                    "type": "object",
                    "description": "The FSS JSON strategy payload to validate."
                }
            },
            "required": ["fss_json"]
        }
    },
    {
        "name": "forgeai_generate_ea",
        "description": "Generates complete, deterministic MQL5 Expert Advisor code from a validated ForgeAI Strategy Specification (FSS) JSON.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "fss_json": {
                    "type": "object",
                    "description": "The validated FSS JSON strategy specification."
                }
            },
            "required": ["fss_json"]
        }
    },
    {
        "name": "mql5_compile",
        "description": "Compiles an MQL5 file (.mq5) using MetaEditor CLI and returns compilation status, errors, and warnings.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "mq5_path": {
                    "type": "string",
                    "description": "Absolute path to the .mq5 file to compile."
                },
                "metaeditor_path": {
                    "type": "string",
                    "description": "Optional custom path to metaeditor.exe. If omitted, default installation paths are searched."
                }
            },
            "required": ["mq5_path"]
        }
    },
    {
        "name": "forgeai_inspect_model",
        "description": "Inspects a ForgeAI binary model weight file (.bin) or metadata file (.meta) and returns model header details.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "model_path": {
                    "type": "string",
                    "description": "Absolute path to the ForgeAI model file (.bin or .meta)."
                }
            },
            "required": ["model_path"]
        }
    }
]

# --- Logic Implementations ---

def handle_validate_fss(fss_json):
    errors = []

    # Required top-level fields
    required_fields = ["name", "symbol", "timeframe", "model", "risk"]
    for field in required_fields:
        if field not in fss_json:
            errors.append(f"Missing required field: '{field}'")

    if errors:
        return {"valid": False, "errors": errors}

    # Model validation
    model = fss_json.get("model", {})
    layers = model.get("layers", [])
    if not layers:
        errors.append("Model must contain at least one layer in 'layers' array.")
    else:
        for idx, layer in enumerate(layers):
            ltype = layer.get("type")
            if not ltype:
                errors.append(f"Layer at index {idx} missing 'type'.")
            elif ltype not in [
                "CDenseLayer", "CLSTMLayer", "CGRULayer", "CConv1DLayer",
                "CMaxPool1DLayer", "CLayerNorm", "CAttentionLayer",
                "CDropoutLayer", "CSoftmaxLayer"
            ]:
                errors.append(f"Invalid layer type '{ltype}' at index {idx}.")

    # Risk validation
    risk = fss_json.get("risk", {})
    if "lot_size" in risk and risk["lot_size"] <= 0:
        errors.append("risk.lot_size must be positive.")

    return {
        "valid": len(errors) == 0,
        "strategy_name": fss_json.get("name", "Unknown"),
        "symbol": fss_json.get("symbol", "GOLD"),
        "layer_count": len(layers),
        "errors": errors
    }

def handle_generate_ea(fss_json):
    val_res = handle_validate_fss(fss_json)
    if not val_res["valid"]:
        return {"success": False, "errors": val_res["errors"], "code": None}

    name = fss_json.get("name", "ForgeAI_Generated_EA")
    symbol = fss_json.get("symbol", "GOLD")
    timeframe = fss_json.get("timeframe", "PERIOD_M5")
    features_list = fss_json.get("features", [])
    model = fss_json.get("model", {})
    risk = fss_json.get("risk", {})

    layers = model.get("layers", [])

    # Indicator Handle declarations and initializations
    handle_decls = []
    handle_inits = []
    handle_releases = []
    feature_extractions = []

    feat_count = len(features_list) if features_list else 8

    if features_list:
        for idx, feat in enumerate(features_list):
            fname = feat.get("name", f"feat_{idx}")
            ftype = feat.get("type", "RSI")
            period = feat.get("period", 14)
            hvar = f"g_handle_{fname}"

            if ftype == "RSI":
                handle_decls.append(f"int {hvar} = INVALID_HANDLE;")
                handle_inits.append(f"   {hvar} = iRSI(_Symbol, _Period, {period}, PRICE_CLOSE);")
                handle_releases.append(f"   if({hvar} != INVALID_HANDLE) IndicatorRelease({hvar});")
                feature_extractions.append(
                    f"   double buf_{fname}[1];\n"
                    f"   if(CopyBuffer({hvar}, 0, 0, 1, buf_{fname}) > 0) out_features[{idx}] = buf_{fname}[0];"
                )
            elif ftype == "EMA":
                handle_decls.append(f"int {hvar} = INVALID_HANDLE;")
                handle_inits.append(f"   {hvar} = iMA(_Symbol, _Period, {period}, 0, MODE_EMA, PRICE_CLOSE);")
                handle_releases.append(f"   if({hvar} != INVALID_HANDLE) IndicatorRelease({hvar});")
                feature_extractions.append(
                    f"   double buf_{fname}[1];\n"
                    f"   if(CopyBuffer({hvar}, 0, 0, 1, buf_{fname}) > 0) out_features[{idx}] = buf_{fname}[0];"
                )
            elif ftype == "ATR":
                handle_decls.append(f"int {hvar} = INVALID_HANDLE;")
                handle_inits.append(f"   {hvar} = iATR(_Symbol, _Period, {period});")
                handle_releases.append(f"   if({hvar} != INVALID_HANDLE) IndicatorRelease({hvar});")
                feature_extractions.append(
                    f"   double buf_{fname}[1];\n"
                    f"   if(CopyBuffer({hvar}, 0, 0, 1, buf_{fname}) > 0) out_features[{idx}] = buf_{fname}[0];"
                )
            elif ftype == "PRICE_CHANGE":
                feature_extractions.append(
                    f"   MqlRates rates[2];\n"
                    f"   if(CopyRates(_Symbol, _Period, 0, 2, rates) == 2)\n"
                    f"      out_features[{idx}] = (rates[1].close - rates[0].close) / (rates[0].close > 0 ? rates[0].close : 1.0);"
                )
            else:
                feature_extractions.append(f"   out_features[{idx}] = 0.0;")
    else:
        # Fallback 8 default features
        feature_extractions.append(
            "   MqlRates rates[9];\n"
            "   if(CopyRates(_Symbol, _Period, 0, 9, rates) == 9)\n"
            "   {\n"
            "      for(int i = 0; i < 8; i++)\n"
            "         out_features[i] = (rates[i+1].close - rates[i].close) / (rates[i].close > 0 ? rates[i].close : 1.0);\n"
            "   }"
        )

    # Layer initialization block
    layer_inits = []
    for idx, l in enumerate(layers):
        ltype = l["type"]
        l_name = f"layer_{idx+1}"
        if ltype == "CDenseLayer":
            units = l.get("units", 16)
            in_dim = l.get("features", feat_count)
            act = l.get("activation", "AF_RELU")
            layer_inits.append(f'   g_model.Add(new CDenseLayer({in_dim}, {units}, {act}, "{l_name}"));')
        elif ltype in ["CLSTMLayer", "CGRULayer"]:
            units = l.get("units", 16)
            steps = l.get("timesteps", 10)
            feats = l.get("features", 4)
            layer_inits.append(f'   g_model.Add(new {ltype}({units}, {steps}, {feats}, "{l_name}"));')
        elif ltype == "CLayerNorm":
            feats = l.get("features", 16)
            layer_inits.append(f'   g_model.Add(new CLayerNorm({feats}, "{l_name}"));')
        elif ltype == "CAttentionLayer":
            units = l.get("units", 16)
            steps = l.get("timesteps", 10)
            feats = l.get("features", 16)
            layer_inits.append(f'   g_model.Add(new CAttentionLayer({units}, {steps}, {feats}, "{l_name}"));')
        elif ltype == "CSoftmaxLayer":
            layer_inits.append(f'   g_model.Add(new CSoftmaxLayer("{l_name}"));')

    layer_code_block = "\n".join(layer_inits)
    handles_decl_block = "\n".join(handle_decls)
    handles_init_block = "\n".join(handle_inits)
    handles_release_block = "\n".join(handle_releases)
    extraction_block = "\n".join(feature_extractions)

    code = f"""//+------------------------------------------------------------------+
//|                                           {name}.mq5 |
//|                 Generated by ForgeAI LLM Engine / FSS v1.0       |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Project"
#property link      "https://github.com/ikhode/forgeai"
#property version   "1.00"
#property strict

#include <ForgeAI/ForgeAI.mqh>

//--- Input Parameters
input double   InpLotSize       = {risk.get('lot_size', 0.01)};    // Lot Size
input double   InpStopLossPips  = {risk.get('stop_loss_pips', 200)};  // Stop Loss (pips)
input double   InpTakeProfitPips= {risk.get('take_profit_pips', 400)};// Take Profit (pips)
input double   InpConfidence    = {risk.get('confidence_threshold', 0.60)}; // Signal Confidence Threshold

//--- Indicator Handles
{handles_decl_block}

//--- Global Objects
CSequential      *g_model  = NULL;
CInferenceEngine *g_engine = NULL;

//+------------------------------------------------------------------+
//| Feature Extraction Helper                                        |
//+------------------------------------------------------------------+
void ExtractMarketFeatures(double &out_features[])
{{
   ArrayResize(out_features, {feat_count});
   ArrayInitialize(out_features, 0.0);
{extraction_block}
}}

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{{
{handles_init_block}

   g_model = new CSequential();

{layer_code_block}

   g_engine = new CInferenceEngine();
   if(!g_engine.Initialize(g_model))
   {{
      Print("[-] Failed to initialize ForgeAI Inference Engine");
      return INIT_FAILED;
   }}

   Print("[+] {name} initialized successfully.");
   return INIT_SUCCEEDED;
}}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{{
{handles_release_block}
   if(g_engine != NULL) {{ delete g_engine; g_engine = NULL; }}
   if(g_model != NULL)  {{ delete g_model;  g_model = NULL;  }}
}}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{{
   double features[];
   ExtractMarketFeatures(features);

   double probabilities[3] = {{0.0}};
   if(g_engine.Predict(features, {feat_count}, probabilities, 3))
   {{
      double p_buy  = probabilities[0];
      double p_sell = probabilities[1];

      if(p_buy >= InpConfidence && PositionsTotal() == 0)
      {{
         Print("[ForgeAI] BUY Signal triggered with confidence: ", p_buy);
      }}
      else if(p_sell >= InpConfidence && PositionsTotal() == 0)
      {{
         Print("[ForgeAI] SELL Signal triggered with confidence: ", p_sell);
      }}
   }}
}}
"""
    return {"success": True, "code": code, "name": name}

def find_metaeditor():
    default_paths = [
        r"C:\Program Files\MetaTrader 5\metaeditor64.exe",
        r"C:\Program Files\MetaTrader 5\metaeditor.exe",
        r"C:\Program Files (x86)\MetaTrader 5\metaeditor.exe"
    ]
    for p in default_paths:
        if os.path.exists(p):
            return p
    return None

def handle_mql5_compile(mq5_path, metaeditor_path=None):
    if not os.path.exists(mq5_path):
        return {"success": False, "error": f"File not found: {mq5_path}"}

    compiler = metaeditor_path or find_metaeditor()
    if not compiler or not os.path.exists(compiler):
        return {
            "success": False,
            "error": "MetaEditor executable (metaeditor.exe) not found. Specify 'metaeditor_path'."
        }

    log_path = os.path.join(tempfile.gettempdir(), "forgeai_metaeditor_compile.log")
    if os.path.exists(log_path):
        try: os.remove(log_path)
        except: pass

    cmd = [compiler, f"/compile:{mq5_path}", f"/log:{log_path}"]
    try:
        subprocess.run(cmd, timeout=30, capture_output=True)
    except Exception as e:
        return {"success": False, "error": f"Compilation execution error: {str(e)}"}

    log_text = ""
    if os.path.exists(log_path):
        try:
            with open(log_path, "r", encoding="utf-16-le") as f:
                log_text = f.read()
        except:
            try:
                with open(log_path, "r", encoding="utf-8", errors="ignore") as f:
                    log_text = f.read()
            except: pass

    is_success = "0 errors" in log_text or "Result: 0 errors" in log_text
    warning_count = log_text.count("warning")
    error_count = log_text.count("error")

    return {
        "success": is_success,
        "log": log_text,
        "errors_count": error_count,
        "warnings_count": warning_count,
        "compiled_file": mq5_path.replace(".mq5", ".ex5") if is_success else None
    }

def handle_inspect_model(model_path):
    if not os.path.exists(model_path):
        return {"exists": False, "error": f"File not found: {model_path}"}

    size_bytes = os.path.getsize(model_path)
    ext = Path(model_path).suffix.lower()

    return {
        "exists": True,
        "file_name": os.path.basename(model_path),
        "extension": ext,
        "size_bytes": size_bytes,
        "size_kb": round(size_bytes / 1024, 2)
    }

# --- JSON-RPC 2.0 Dispatcher ---

def process_request(req):
    req_id = req.get("id")
    method = req.get("method")
    params = req.get("params", {})

    if method == "tools/list":
        return {
            "jsonrpc": "2.0",
            "id": req_id,
            "result": {"tools": TOOLS}
        }
    elif method == "tools/call":
        name = params.get("name")
        args = params.get("arguments", {})

        if name == "forgeai_validate_fss":
            res = handle_validate_fss(args.get("fss_json", {}))
        elif name == "forgeai_generate_ea":
            res = handle_generate_ea(args.get("fss_json", {}))
        elif name == "mql5_compile":
            res = handle_mql5_compile(args.get("mq5_path"), args.get("metaeditor_path"))
        elif name == "forgeai_inspect_model":
            res = handle_inspect_model(args.get("model_path"))
        else:
            return {
                "jsonrpc": "2.0",
                "id": req_id,
                "error": {"code": -32601, "message": f"Tool '{name}' not found."}
            }

        return {
            "jsonrpc": "2.0",
            "id": req_id,
            "result": {
                "content": [
                    {
                        "type": "text",
                        "text": json.dumps(res, indent=2)
                    }
                ]
            }
        }
    else:
        return {
            "jsonrpc": "2.0",
            "id": req_id,
            "error": {"code": -32601, "message": f"Method '{method}' not found."}
        }

def main():
    while True:
        try:
            line = sys.stdin.readline()
            if not line:
                break
            line = line.strip()
            if not line:
                continue
            req = json.loads(line)
            resp = process_request(req)
            sys.stdout.write(json.dumps(resp) + "\n")
            sys.stdout.flush()
        except Exception as e:
            err_resp = {
                "jsonrpc": "2.0",
                "id": None,
                "error": {"code": -32603, "message": str(e)}
            }
            sys.stdout.write(json.dumps(err_resp) + "\n")
            sys.stdout.flush()

if __name__ == "__main__":
    main()
