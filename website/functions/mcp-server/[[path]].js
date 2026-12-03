/**
 * ForgeAI Model Context Protocol (MCP) Remote Server
 * Cloudflare Pages Function Endpoint: /mcp-server/* & /mcp/*
 *
 * Supports:
 * - 100% Complete Module Coverage for ForgeAI v0.7.0:
 *   - All 11 Layers (CDense, CLSTM, CGRU, CBidirectionalLSTM, CBidirectionalGRU, CConv1D, CMaxPool1D, CLayerNorm, CAttention, CDropout, CSoftmax)
 *   - All 2 Model Engines (CSequential, CModel DAG)
 *   - All 4 Optimizers (Adam, AdamW, RMSProp, SGD) & 3 Schedulers (CosineAnnealing, ReduceLROnPlateau, StepLR)
 *   - All 4 Loss Functions (MSE, MAE, BinaryCrossEntropy, CategoricalCrossEntropy)
 *   - All 9 Metrics (Accuracy, CategoricalAccuracy, RSquared, Sharpe, Sortino, MaxDD, ProfitFactor, Expectancy, RecoveryFactor)
 *   - All 3 Time-Series Validators (CPurgedKFold, CWalkForwardEngine, Permutation FeatureImportance)
 *   - Ultra-Fast Inference Engine (CInferenceEngine 1.2-1.6 us)
 *   - Continual Learning & Feedback (CAutoFeedback, CReplayBuffer, CChampionChallenger)
 *   - Encryption & Persistence (CSecureIO v3, CDatabaseManager)
 * - Full MCP Protocol Spec (2024-11-05): Tools, Prompts, Resources
 * - JSON-RPC 2.0 over HTTP POST (Single & Batch requests)
 * - Server-Sent Events (SSE) Transport (/mcp-server/sse & /mcp-server/messages)
 * - Self-Documenting Interactive Developer Dashboard (GET with HTML browser Accept)
 */

const SERVER_INFO = {
  name: "ForgeAI MCP Server",
  version: "0.7.1",
  protocolVersion: "2024-11-05",
  description: "Official Cloudflare MCP Server for ForgeAI Deep Learning MQL5 Framework (Complete 100% Primitive Engine).",
  website: "https://forgeai-blc.pages.dev",
  repository: "https://github.com/ikhode/forgeai"
};

const FSS_SCHEMA = {
  "$schema": "http://json-schema.org/draft-07/schema#",
  "title": "ForgeAI Strategy Specification (FSS)",
  "version": "1.0.0",
  "type": "object",
  "required": ["version", "name", "symbol", "timeframe", "features", "model", "risk"],
  "properties": {
    "version": { "type": "string", "enum": ["1.0.0", "0.8.0", "0.6.0"] },
    "name": { "type": "string", "description": "Strategy identifier name" },
    "symbol": { "type": "string", "description": "Trading asset symbol, e.g. GOLD, EURUSD, JP225Cash" },
    "timeframe": { "type": "string", "description": "Execution timeframe, e.g. PERIOD_M1, PERIOD_M5, TickBars" },
    "features": {
      "type": "array",
      "items": {
        "type": "object",
        "required": ["name", "type"],
        "properties": {
          "name": { "type": "string" },
          "type": {
            "type": "string",
            "enum": [
              "RSI", "EMA", "ATR", "PRICE_CHANGE", "MOMENTUM", "BODY_SIZE",
              "WICK_UPPER", "WICK_LOWER", "MACD", "STOCHASTIC",
              "BOLLINGER", "VOLUME_DELTA", "CUSTOM"
            ]
          },
          "period": { "type": "integer", "default": 14 },
          "bars": { "type": "integer", "description": "Lookback bars for PRICE_CHANGE/MOMENTUM/VOLUME_DELTA" },
          "fast": { "type": "integer", "default": 12, "description": "MACD fast EMA" },
          "slow": { "type": "integer", "default": 26, "description": "MACD slow EMA" },
          "signal": { "type": "integer", "default": 9, "description": "MACD signal SMA" },
          "k": { "type": "integer", "default": 14, "description": "Stochastic %K period" },
          "d": { "type": "integer", "default": 3, "description": "Stochastic %D period" },
          "slowing": { "type": "integer", "default": 3, "description": "Stochastic slowing" },
          "deviation": { "type": "number", "default": 2.0, "description": "Bollinger standard deviations" }
        }
      }
    },
    "model": {
      "type": "object",
      "required": ["layers"],
      "properties": {
        "engine": { "type": "string", "enum": ["CSequential", "CModel"], "default": "CSequential" },
        "optimizer": { "type": "string", "enum": ["CAdam", "CAdamW", "CRMSProp", "CSGD"], "default": "CAdam" },
        "learning_rate": { "type": "number", "default": 0.001 },
        "loss": { "type": "string", "enum": ["CMSE", "CMAE", "CBinaryCrossEntropy", "CCategoricalCrossEntropy"], "default": "CCategoricalCrossEntropy" },
        "metric": { "type": "string", "enum": ["CAccuracy", "CCategoricalAccuracy", "CRSquared", "CSharpeRatio"], "default": "CCategoricalAccuracy" },
        "layers": {
          "type": "array",
          "items": {
            "type": "object",
            "required": ["type"],
            "properties": {
              "type": {
                "type": "string",
                "enum": [
                  "CDenseLayer", "CLSTMLayer", "CGRULayer", "CBidirectionalLSTM",
                  "CBidirectionalGRU", "CConv1DLayer", "CMaxPool1DLayer",
                  "CLayerNorm", "CAttentionLayer", "CDropoutLayer", "CSoftmaxLayer"
                ]
              },
              "units": { "type": "integer" },
              "features": { "type": "integer" },
              "timesteps": { "type": "integer" },
              "filters": { "type": "integer" },
              "kernel_size": { "type": "integer" },
              "stride": { "type": "integer", "default": 1 },
              "rate": { "type": "number", "default": 0.2 },
              "activation": { "type": "string", "default": "AF_RELU" },
              "initializer": { "type": "string", "default": "INIT_GLOROT_UNIFORM" }
            }
          }
        }
      }
    },
    "risk": {
      "type": "object",
      "properties": {
        "lot_size": { "type": "number", "minimum": 0.01, "default": 0.01 },
        "stop_loss_pips": { "type": "number", "default": 200 },
        "take_profit_pips": { "type": "number", "default": 400 },
        "confidence_threshold": { "type": "number", "minimum": 0.5, "maximum": 1.0, "default": 0.65 },
        "min_edge": { "type": "number", "default": 0.05, "description": "Minimum probability edge between BUY and SELL" },
        "max_spread_points": { "type": "number", "default": 0, "description": "Skip entries above this spread (0 = ignore)" },
        "profit_target_money": { "type": "number", "default": 0, "description": "Close at this floating profit (0 = off)" },
        "loss_limit_money": { "type": "number", "default": 0, "description": "Close at this floating loss (0 = off)" },
        "magic": { "type": "integer", "default": 20261101 }
      }
    }
  }
};

const TOOLS = [
  {
    name: "forgeai_install_framework",
    description: "Installs or updates the ForgeAI Framework into MetaTrader 5 MQL5 Include directories without user intervention. Returns cross-platform one-line installer commands, scripts, and direct GitHub links for LLMs to execute.",
    inputSchema: {
      type: "object",
      properties: {
        target_path: {
          type: "string",
          description: "Optional custom target directory (e.g. 'C:/.../MQL5' or terminal data folder). If omitted, auto-detects all MT5 installations on the host system."
        },
        force_download: {
          type: "boolean",
          default: false,
          description: "If true, downloads the latest release from GitHub repository."
        }
      }
    }
  },
  {
    name: "forgeai_validate_fss",
    description: "Validates a ForgeAI Strategy Specification (FSS) JSON payload for layer compatibility, input/output tensor dimensions, feature counts, and risk parameters.",
    inputSchema: {
      type: "object",
      properties: {
        fss_json: {
          type: "object",
          description: "The FSS JSON strategy payload to validate."
        }
      },
      required: ["fss_json"]
    }
  },
  {
    name: "forgeai_generate_ea",
    description: "Generates complete, production-grade, deterministic MQL5 Expert Advisor code from a ForgeAI Strategy Specification (FSS) JSON with indicator handles, CInferenceEngine hotpath, and trade execution.",
    inputSchema: {
      type: "object",
      properties: {
        fss_json: {
          type: "object",
          description: "The validated FSS JSON strategy specification."
        }
      },
      required: ["fss_json"]
    }
  },
  {
    name: "forgeai_get_system_info",
    description: "Returns complete ForgeAI Framework v0.7.0 specs, zero-latency CInferenceEngine latency stats, supported layers, optimizers, losses, and continual learning features.",
    inputSchema: {
      type: "object",
      properties: {}
    }
  },
  {
    name: "forgeai_inspect_architecture",
    description: "Analyzes a neural network layer stack for dimension consistency, trainable parameters count, memory size in KB, per-tick FLOPs, and vanishing gradient warnings.",
    inputSchema: {
      type: "object",
      properties: {
        layers: {
          type: "array",
          description: "Array of layer configuration objects.",
          items: {
            type: "object",
            properties: {
              type: { type: "string", description: "Layer type name (e.g. CDenseLayer, CLayerNorm, CLSTMLayer)" },
              units: { type: "integer", description: "Number of units/neurons" },
              rate: { type: "number", description: "Dropout rate (0.0 - 1.0)" },
              activation: { type: "string", description: "Activation function name" },
              initializer: { type: "string", description: "Weight initializer name" },
              timesteps: { type: "integer", description: "Sequence timesteps" },
              filters: { type: "integer", description: "Conv1D filters count" },
              kernel_size: { type: "integer", description: "Conv1D kernel size" }
            },
            required: ["type"]
          }
        },
        input_dim: {
          type: "integer",
          description: "Input features dimension count (default: 8)."
        }
      },
      required: ["layers"]
    }
  },
  {
    name: "forgeai_inspect_dataset_pipeline",
    description: "Analyzes data preprocessing settings for CNormalizer, CDataPipeline, and time-series CPurgedKFold validation (purge and embargo candles to eliminate look-ahead leakage).",
    inputSchema: {
      type: "object",
      properties: {
        sample_count: { type: "integer", description: "Total dataset samples count", default: 5000 },
        feature_count: { type: "integer", description: "Features count per sample", default: 8 },
        purge_candles: { type: "integer", description: "Purge window size in candles", default: 10 },
        embargo_candles: { type: "integer", description: "Embargo window size in candles", default: 20 },
        scaler_type: { type: "string", enum: ["MinMax", "Standard", "Robust"], default: "MinMax" }
      }
    }
  },
  {
    name: "forgeai_configure_continual_learning",
    description: "Generates MQL5 setup code and configuration analysis for online feedback anti-collapse using CAutoFeedback, CReplayBuffer, and CChampionChallenger rollback protection.",
    inputSchema: {
      type: "object",
      properties: {
        confidence_threshold: { type: "number", default: 0.70 },
        anchor_samples_per_class: { type: "integer", default: 10 },
        buffer_capacity: { type: "integer", default: 500 },
        rollback_sharpe_min: { type: "number", default: 1.0 }
      }
    }
  },
  {
    name: "forgeai_get_module_reference",
    description: "Returns full, detailed MQL5 API class documentation, constructor parameters, and code snippets for any specified ForgeAI framework module.",
    inputSchema: {
      type: "object",
      properties: {
        module_name: {
          type: "string",
          enum: [
            "core", "layers", "models", "optimizers", "losses",
            "metrics", "validation", "inference", "feedback", "persistence", "utils"
          ],
          description: "Target module to inspect."
        }
      },
      required: ["module_name"]
    }
  }
];

const PROMPTS = [
  {
    name: "forgeai_strategy_assistant",
    description: "Guides the user in designing a tick-based or candle-based deep learning trading strategy using ForgeAI v0.7.0 architectures.",
    arguments: [
      { name: "asset_type", description: "Target asset class (e.g., Forex, Gold, Index, Crypto)", required: true },
      { name: "timeframe", description: "Target execution timeframe (e.g., M1, M5, TickBars)", required: true },
      { name: "architecture", description: "Preferred neural stack (e.g., Dense MLP, Conv1D, BiLSTM, Attention)", required: false }
    ]
  },
  {
    name: "forgeai_mql5_code_review",
    description: "Audits MQL5 code for latency bottlenecks, memory leaks, NaN/Inf guards, and model execution bugs.",
    arguments: [
      { name: "mql5_code", description: "The MQL5 source code to review", required: true }
    ]
  },
  {
    name: "forgeai_debug_ea",
    description: "Helps debug common MT5 compilation or runtime errors with CInferenceEngine or CSequential models.",
    arguments: [
      { name: "error_message", description: "The compilation log or runtime error string", required: true }
    ]
  },
  {
    name: "forgeai_online_learning_setup",
    description: "Guides setting up CAutoFeedback and CChampionChallenger online fine-tuning loop in MQL5 for VPS execution.",
    arguments: [
      { name: "ea_name", description: "Expert Advisor name", required: true }
    ]
  }
];

const RESOURCES = [
  {
    uri: "forgeai://fss/schema",
    name: "ForgeAI FSS Schema",
    description: "Official JSON schema (v1.0.0) for ForgeAI Strategy Specifications",
    mimeType: "application/json"
  },
  {
    uri: "forgeai://docs/architecture",
    name: "ForgeAI Framework Architecture",
    description: "Overview of CInferenceEngine hotpath, supported layers, losses, optimizers, and online learning",
    mimeType: "text/markdown"
  },
  {
    uri: "forgeai://docs/benchmarks",
    name: "ForgeAI Latency Benchmarks",
    description: "Official latency benchmarks for CInferenceEngine measured across MT5 x64 CPU architectures",
    mimeType: "text/markdown"
  },
  {
    uri: "forgeai://docs/cheat_sheet",
    name: "ForgeAI MQL5 Quick Reference",
    description: "Code snippets for CSequential, CModel, CInferenceEngine, and CPurgedKFold setup",
    mimeType: "text/markdown"
  },
  {
    uri: "forgeai://docs/modules",
    name: "ForgeAI Module Catalog",
    description: "Complete list of all 9 framework modules, header file locations, and included classes",
    mimeType: "text/markdown"
  },
  {
    uri: "forgeai://docs/continual_learning",
    name: "ForgeAI Continual Learning Guide",
    description: "Guide to CAutoFeedback, FixMatch confidence filtering, anchors, and CChampionChallenger rollback protection",
    mimeType: "text/markdown"
  }
];

// Helper: MCP session id (echo the client value or mint a new one)
function mcpSessionId(request) {
  const incoming = request && request.headers ? request.headers.get("mcp-session-id") : null;
  if (incoming && incoming.length > 0) return incoming;
  return (typeof crypto !== "undefined" && crypto.randomUUID) ? crypto.randomUUID() : String(Date.now());
}

// Helper: CORS Headers
function corsHeaders() {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, Authorization, X-Requested-With, mcp-session-id",
    "Access-Control-Expose-Headers": "Content-Type, mcp-session-id"
  };
}

// ---------------------------------------------------------------------------
// FSS normalisation — single source of truth for validate + generate
// ---------------------------------------------------------------------------
const LAYER_TYPES = [
  "CDenseLayer", "CLSTMLayer", "CGRULayer", "CBidirectionalLSTM",
  "CBidirectionalGRU", "CConv1DLayer", "CMaxPool1DLayer",
  "CLayerNorm", "CAttentionLayer", "CDropoutLayer", "CSoftmaxLayer"
];

// Layers that consume a temporal window; a flat feature vector cannot feed them.
const SEQUENCE_LAYERS = [
  "CLSTMLayer", "CGRULayer", "CBidirectionalLSTM",
  "CBidirectionalGRU", "CConv1DLayer", "CMaxPool1DLayer"
];

const FEATURE_TYPE_NAMES = [
  "RSI", "EMA", "ATR", "PRICE_CHANGE", "MOMENTUM", "BODY_SIZE",
  "WICK_UPPER", "WICK_LOWER", "MACD", "STOCHASTIC", "BOLLINGER",
  "VOLUME_DELTA", "CUSTOM"
];

// Keys are normKey() outputs, so "momentum", "MOMENTUM" and "Momentum" all map.
const FEATURE_KEYS = {
  RSI: "RSI", RSINORM: "RSI",
  EMA: "EMA", MA: "EMA", MADISTANCE: "EMA", CLOSEVSMA: "EMA",
  ATR: "ATR", ATRNORM: "ATR",
  PRICECHANGE: "PRICE_CHANGE", RETURNS: "PRICE_CHANGE",
  MOMENTUM: "MOMENTUM", MOM: "MOMENTUM", MOMENTUMPCT: "MOMENTUM",
  BODYSIZE: "BODY_SIZE", CANDLEBODY: "BODY_SIZE",
  WICKUPPER: "WICK_UPPER", UPPERWICK: "WICK_UPPER",
  WICKLOWER: "WICK_LOWER", LOWERWICK: "WICK_LOWER",
  MACD: "MACD",
  STOCHASTIC: "STOCHASTIC", STOCH: "STOCHASTIC",
  BOLLINGER: "BOLLINGER", BOLLINGERBANDS: "BOLLINGER", BANDS: "BOLLINGER",
  VOLUMEDELTA: "VOLUME_DELTA", VOLUME: "VOLUME_DELTA",
  CUSTOM: "CUSTOM"
};

const ACTIVATION_KEYS = {
  RELU: "AF_RELU", AFRELU: "AF_RELU",
  LINEAR: "AF_LINEAR", AFLINEAR: "AF_LINEAR",
  SIGMOID: "AF_SIGMOID", AFSIGMOID: "AF_SIGMOID",
  TANH: "AF_TANH", AFTANH: "AF_TANH",
  LRELU: "AF_LRELU", LEAKYRELU: "AF_LRELU", AFLRELU: "AF_LRELU",
  ELU: "AF_ELU", AFELU: "AF_ELU",
  SOFTMAX: "AF_SOFTMAX", AFSOFTMAX: "AF_SOFTMAX"
};

// Only the six initialisers that exist in core/Initializers.mqh.
const INITIALIZER_KEYS = {
  GLOROTUNIFORM: "INIT_GLOROT_UNIFORM", INITGLOROTUNIFORM: "INIT_GLOROT_UNIFORM",
  GLOROTNORMAL: "INIT_GLOROT_NORMAL", INITGLOROTNORMAL: "INIT_GLOROT_NORMAL",
  HEUNIFORM: "INIT_HE_UNIFORM", INITHEUNIFORM: "INIT_HE_UNIFORM",
  HENORMAL: "INIT_HE_NORMAL", INIT_HE_NORMAL: "INIT_HE_NORMAL",
  ZEROS: "INIT_ZEROS", INITZEROS: "INIT_ZEROS",
  ONES: "INIT_ONES", INITONES: "INIT_ONES"
};

const OPTIMIZER_KEYS = {
  CADAM: "CAdam", ADAM: "CAdam",
  CADAMW: "CAdamW", ADAMW: "CAdamW",
  CRMSPROP: "CRMSProp", RMSPROP: "CRMSProp",
  CSGD: "CSGD", SGD: "CSGD"
};

const LOSS_KEYS = {
  CMSE: "CMSE", MSE: "CMSE",
  CMAE: "CMAE", MAE: "CMAE",
  CBINARYCROSSENTROPY: "CBinaryCrossEntropy", BINARYCROSSENTROPY: "CBinaryCrossEntropy", BCE: "CBinaryCrossEntropy",
  CCATEGORICALCROSSENTROPY: "CCategoricalCrossEntropy", CATEGORICALCROSSENTROPY: "CCategoricalCrossEntropy", CCE: "CCategoricalCrossEntropy"
};

const METRIC_KEYS = {
  CACCURACY: "CAccuracy", ACCURACY: "CAccuracy",
  CCATEGORICALACCURACY: "CCategoricalAccuracy", CATEGORICALACCURACY: "CCategoricalAccuracy",
  CRSQUARED: "CRSquared", RSQUARED: "CRSquared",
  CSHARPERATIO: "CSharpeRatio", SHARPERATIO: "CSharpeRatio"
};

const DEFAULT_METRIC_BY_LOSS = {
  CCategoricalCrossEntropy: "CCategoricalAccuracy",
  CBinaryCrossEntropy: "CAccuracy",
  CMSE: "CRSquared",
  CMAE: "CRSquared"
};

const VALID_TIMEFRAME = /^PERIOD_(M1|M2|M3|M4|M5|M6|M10|M12|M15|M20|M30|H1|H2|H3|H4|H6|H8|H12|D1|W1|MN1)$/;

function normKey(value) {
  return String(value === undefined || value === null ? "" : value)
    .toUpperCase()
    .replace(/[^A-Z0-9]/g, "");
}

function sanitizeIdent(value, fallback) {
  const cleaned = String(value === undefined || value === null ? "" : value)
    .replace(/[^A-Za-z0-9_]/g, "_")
    .replace(/^(\d)/, "_$1");
  return cleaned.length > 0 ? cleaned : fallback;
}

function finiteNumber(value, fallback) {
  const n = Number(value);
  return Number.isFinite(n) ? n : fallback;
}

function clampNumber(value, min, max) {
  return Math.min(max, Math.max(min, value));
}

// ---------------------------------------------------------------------------
// analyzeFSS: normalises the payload once and reports every real problem.
// Returns { errors, warnings, spec }.
// ---------------------------------------------------------------------------
function analyzeFSS(fssJson) {
  const errors = [];
  const warnings = [];

  if (typeof fssJson === "string") {
    try {
      fssJson = JSON.parse(fssJson);
    } catch (e) {
      errors.push("Invalid JSON string payload: " + e.message);
      return { errors, warnings, spec: { name: "ForgeAI_Strategy", symbol: "", timeframe: "PERIOD_CURRENT", features: [], layers: [], risk: {} } };
    }
  }

  const spec = {
    name: "ForgeAI_Strategy",
    symbol: "",
    timeframe: "PERIOD_CURRENT",
    hasSequenceLayer: false,
    features: [],
    layers: [],
    featureCount: 0,
    outDim: 0,
    task: "classification",
    optimizer: "CAdam",
    loss: "CCategoricalCrossEntropy",
    metric: "CCategoricalAccuracy",
    learningRate: 0.001,
    risk: {
      lot: 0.01, slPoints: 200, tpPoints: 400, minEdge: 0.05,
      maxSpreadPoints: 0, profitTargetMoney: 0, lossLimitMoney: 0,
      magic: 20261101
    },
    timerSeconds: 10,
    allowShort: true,
    feedback: { enabled: false, bufferCapacity: 500, onlineLR: 0.0005, minBuffer: 8 },
    anchorSamples: 0
  };

  if (!fssJson || typeof fssJson !== "object" || Array.isArray(fssJson)) {
    errors.push("Empty or invalid JSON payload object.");
    return { errors, warnings, spec };
  }

  // --- Top level -----------------------------------------------------------
  ["name", "symbol", "timeframe", "features", "model"].forEach((field) => {
    if (!(field in fssJson)) errors.push(`Missing required top-level field: '${field}'`);
  });
  if (!("risk" in fssJson)) {
    warnings.push("Missing 'risk' block; conservative defaults will be emitted.");
  }
  if (!("version" in fssJson)) {
    warnings.push("Missing 'version'; assuming FSS 1.0.0.");
  }

  spec.name = sanitizeIdent(fssJson.name, "ForgeAI_Strategy");
  spec.symbol = sanitizeIdent(fssJson.symbol, "");

  const rawTf = String(fssJson.timeframe || "").toUpperCase();
  if (rawTf.length > 0 && VALID_TIMEFRAME.test(rawTf)) {
    spec.timeframe = rawTf;
  } else {
    spec.timeframe = "PERIOD_CURRENT";
    if (rawTf.length > 0) {
      warnings.push(`timeframe '${fssJson.timeframe}' is not a PERIOD_* constant; the generated EA will follow the chart timeframe.`);
    }
  }

  // --- Features ------------------------------------------------------------
  if (!Array.isArray(fssJson.features)) {
    errors.push("'features' must be an array of feature configuration objects.");
  } else if (fssJson.features.length === 0) {
    errors.push("'features' must contain at least one feature.");
  } else {
    const seen = new Set();
    fssJson.features.forEach((feat, idx) => {
      if (!feat || typeof feat !== "object") {
        errors.push(`Feature at index ${idx} must be an object.`);
        return;
      }
      const name = sanitizeIdent(feat.name, `feat_${idx}`);
      if (seen.has(name.toLowerCase())) {
        errors.push(`Duplicate feature name '${name}' (index ${idx}).`);
        return;
      }
      seen.add(name.toLowerCase());

      const type = FEATURE_KEYS[normKey(feat.type)];
      if (!type) {
        errors.push(`Unsupported feature type '${feat.type}' at index ${idx}. Valid types: ${FEATURE_TYPE_NAMES.join(", ")}.`);
        return;
      }
      const period = Math.max(1, Math.round(finiteNumber(feat.period ?? feat.bars, 14)));
      spec.features.push({
        name,
        type,
        period,
        fast: Math.max(1, Math.round(finiteNumber(feat.fast, 12))),
        slow: Math.max(2, Math.round(finiteNumber(feat.slow, 26))),
        signal: Math.max(1, Math.round(finiteNumber(feat.signal, 9))),
        k: Math.max(1, Math.round(finiteNumber(feat.k, 14))),
        d: Math.max(1, Math.round(finiteNumber(feat.d, 3))),
        slowing: Math.max(1, Math.round(finiteNumber(feat.slowing, 3))),
        deviation: finiteNumber(feat.deviation ?? feat.dev, 2.0)
      });
    });
    spec.featureCount = spec.features.length;
    if (spec.features.some((f) => f.type === "CUSTOM")) {
      warnings.push("CUSTOM features cannot be generated automatically; replace them with a concrete feature type before calling forgeai_generate_ea.");
    }
  }

  // --- Model ---------------------------------------------------------------
  const model = fssJson.model;
  if (model && typeof model === "object") {
    const engine = model.engine === undefined ? "CSequential" : String(model.engine);
    if (engine !== "CSequential") {
      warnings.push(`model.engine '${engine}' is not supported by the generator (CSequential only); validate still checks the payload.`);
    }

    const layers = model.layers;
    if (!Array.isArray(layers) || layers.length === 0) {
      errors.push("Model must contain a non-empty 'layers' array.");
    } else {
      layers.forEach((layer, idx) => {
        if (!layer || typeof layer !== "object" || !layer.type) {
          errors.push(`Layer at index ${idx} is missing required field 'type'.`);
          return;
        }
        if (!LAYER_TYPES.includes(layer.type)) {
          errors.push(`Unsupported layer type '${layer.type}' at index ${idx}. Valid types: ${LAYER_TYPES.join(", ")}.`);
          return;
        }
        const normalized = { type: layer.type };
        if (layer.type === "CDenseLayer") {
          const units = Math.round(finiteNumber(layer.units, 16));
          if (units < 1) {
            errors.push(`Layer ${idx} (${layer.type}) needs 'units' >= 1.`);
            return;
          }
          normalized.units = units;

          const actKey = layer.activation === undefined ? "relu" : layer.activation;
          const act = ACTIVATION_KEYS[normKey(actKey)];
          if (!act) {
            errors.push(`Layer ${idx}: unsupported activation '${layer.activation}'. Valid: ${Object.keys(ACTIVATION_KEYS).join(", ")}.`);
            return;
          }
          normalized.activation = act;

          const initKey = layer.initializer === undefined ? (layer.init === undefined ? "glorot_uniform" : layer.init) : layer.initializer;
          const init = INITIALIZER_KEYS[normKey(initKey)];
          if (!init) {
            errors.push(`Layer ${idx}: unsupported initializer '${initKey}'. Valid: INIT_GLOROT_UNIFORM, INIT_GLOROT_NORMAL, INIT_HE_UNIFORM, INIT_HE_NORMAL, INIT_ZEROS, INIT_ONES.`);
            return;
          }
          normalized.initializer = init;
        } else if (layer.type === "CDropoutLayer") {
          const rate = finiteNumber(layer.rate, 0.2);
          if (rate < 0 || rate >= 0.9) {
            errors.push(`Layer ${idx} (CDropoutLayer) needs 'rate' in [0, 0.9).`);
            return;
          }
          normalized.rate = rate;
        } else if (SEQUENCE_LAYERS.includes(layer.type)) {
          normalized.units = Math.max(1, Math.round(finiteNumber(layer.units, 16)));
          normalized.timesteps = Math.max(2, Math.round(finiteNumber(layer.timesteps, 10)));
          normalized.filters = Math.max(1, Math.round(finiteNumber(layer.filters, 8)));
          normalized.kernelSize = Math.max(1, Math.round(finiteNumber(layer.kernel_size, 3)));
          normalized.stride = Math.max(1, Math.round(finiteNumber(layer.stride, 1)));
        }
        spec.layers.push(normalized);
        if (SEQUENCE_LAYERS.includes(layer.type)) spec.hasSequenceLayer = true;
      });
    }

    // input_dim consistency (model.input_dim or top-level input_dim)
    const declaredInput = finiteNumber(model.input_dim ?? fssJson.input_dim, NaN);
    if (Number.isFinite(declaredInput) && spec.featureCount > 0 && declaredInput !== spec.featureCount) {
      errors.push(`model.input_dim=${declaredInput} does not match features.length=${spec.featureCount}.`);
    }

    // Optimizer / loss / metric
    const optKey = model.optimizer === undefined ? "CAdam" : model.optimizer;
    const opt = OPTIMIZER_KEYS[normKey(optKey)];
    if (!opt) {
      errors.push(`Unsupported optimizer '${model.optimizer}'. Valid: CAdam, CAdamW, CRMSProp, CSGD.`);
    } else {
      spec.optimizer = opt;
    }

    const lossKey = model.loss === undefined ? "CCategoricalCrossEntropy" : model.loss;
    const loss = LOSS_KEYS[normKey(lossKey)];
    if (!loss) {
      errors.push(`Unsupported loss '${model.loss}'. Valid: CMSE, CMAE, CBinaryCrossEntropy, CCategoricalCrossEntropy.`);
    } else {
      spec.loss = loss;
    }

    if (model.metric !== undefined) {
      const metric = METRIC_KEYS[normKey(model.metric)];
      if (!metric) {
        errors.push(`Unsupported metric '${model.metric}'. Valid: CAccuracy, CCategoricalAccuracy, CRSquared, CSharpeRatio.`);
      } else {
        spec.metric = metric;
      }
    } else {
      spec.metric = DEFAULT_METRIC_BY_LOSS[spec.loss] || "CAccuracy";
    }

    spec.learningRate = clampNumber(finiteNumber(model.learning_rate, 0.001), 1e-6, 1.0);
  }

  // --- Output head / task --------------------------------------------------
  let dim = spec.featureCount;
  for (const layer of spec.layers) {
    if (layer.type === "CDenseLayer") dim = layer.units;
    else if (SEQUENCE_LAYERS.includes(layer.type)) dim = layer.type.indexOf("Bidirectional") >= 0 ? layer.units * 2 : layer.units;
  }
  spec.outDim = dim;

  const declaredOutput = finiteNumber(model && model.output_dim, NaN);
  if (Number.isFinite(declaredOutput) && spec.outDim > 0 && declaredOutput !== spec.outDim) {
    warnings.push(`model.output_dim=${declaredOutput} differs from the stack output ${spec.outDim}; the stack wins.`);
  }

  if (spec.layers.length > 0) {
    const last = spec.layers[spec.layers.length - 1];
    if (spec.loss === "CCategoricalCrossEntropy") {
      spec.task = "classification";
      if (last.type !== "CSoftmaxLayer") {
        errors.push("CCategoricalCrossEntropy requires the stack to end with CSoftmaxLayer.");
      }
      if (spec.outDim < 2) {
        errors.push("Classification needs at least 2 output classes (BUY/SELL); add a final CDenseLayer with units >= 2.");
      }
    } else if (spec.loss === "CBinaryCrossEntropy") {
      spec.task = "binary";
      if (spec.outDim !== 1) {
        errors.push("CBinaryCrossEntropy requires exactly 1 output unit (P(up)).");
      }
      if (last.type === "CDenseLayer" && last.activation !== "AF_SIGMOID") {
        warnings.push("Binary head should use activation 'sigmoid' on the last CDenseLayer.");
      }
    } else {
      spec.task = "regression";
      if (spec.outDim !== 1) {
        errors.push(`${spec.loss} requires exactly 1 output unit (expected return).`);
      }
    }
  }

  // --- Risk / execution / feedback ----------------------------------------
  const risk = (fssJson.risk && typeof fssJson.risk === "object") ? fssJson.risk : {};
  if (risk.lot_size !== undefined && !(finiteNumber(risk.lot_size, 0) > 0)) {
    errors.push("risk.lot_size must be greater than 0.");
  }
  const confidence = clampNumber(finiteNumber(risk.confidence_threshold, 0.65), 0.5, 1.0);
  if (risk.confidence_threshold !== undefined && (finiteNumber(risk.confidence_threshold, 0.65) < 0.5 || finiteNumber(risk.confidence_threshold, 0.65) > 1.0)) {
    warnings.push("risk.confidence_threshold outside [0.50, 1.00]; it was clamped.");
  }

  spec.risk = {
    lot: Math.max(0.01, finiteNumber(risk.lot_size, 0.01)),
    slPoints: Math.max(0, finiteNumber(risk.stop_loss_pips ?? risk.stop_loss_points, 200)),
    tpPoints: Math.max(0, finiteNumber(risk.take_profit_pips ?? risk.take_profit_points, 400)),
    confidence,
    minEdge: clampNumber(finiteNumber(risk.min_edge, 0.05), 0, 0.5),
    maxSpreadPoints: Math.max(0, Math.round(finiteNumber(risk.max_spread_points, 0))),
    profitTargetMoney: Math.max(0, finiteNumber(risk.profit_target_money, 0)),
    lossLimitMoney: Math.max(0, finiteNumber(risk.loss_limit_money, 0)),
    magic: Math.max(1, Math.round(finiteNumber(risk.magic, 20261101)))
  };

  const exec = (fssJson.execution && typeof fssJson.execution === "object") ? fssJson.execution : {};
  spec.timerSeconds = clampNumber(Math.round(finiteNumber(exec.timer_seconds, 10)), 1, 3600);
  spec.allowShort = exec.allow_short !== false;

  const fb = (fssJson.feedback && typeof fssJson.feedback === "object") ? fssJson.feedback : {};
  spec.feedback = {
    enabled: fb.enabled === true,
    bufferCapacity: clampNumber(Math.round(finiteNumber(fb.replay_buffer_capacity, 500)), 10, 100000),
    onlineLR: clampNumber(finiteNumber(fb.online_learning_rate, spec.learningRate * 0.5), 1e-6, 1.0),
    minBuffer: clampNumber(Math.round(finiteNumber(fb.refit_every_n_samples, 8)), 2, 10000)
  };
  spec.anchorSamples = clampNumber(Math.round(finiteNumber(fb.anchor_samples, 0)), 0, 1000);

  if (spec.hasSequenceLayer && spec.feedback.enabled) {
    warnings.push("Recurrent/Conv stacks are not emitted by the generator; feedback wiring is therefore not generated.");
  }

  return { errors, warnings, spec };
}

// Tool Implementation: Install Framework
function handleInstallFramework(target_path, force_download) {
  const winCommand = "irm https://raw.githubusercontent.com/ikhode/forgeai/main/install.ps1 | iex";
  const posixCommand = "curl -fsSL https://raw.githubusercontent.com/ikhode/forgeai/main/install.sh | bash";
  const downloadZip = "https://github.com/ikhode/forgeai/archive/refs/heads/main.zip";

  return {
    success: true,
    action: "install_framework",
    version: "0.7.1",
    safety_notice: "IMPORTANT: Commit and push any uncommitted local framework changes prior to running installation to avoid overwriting modified source code.",
    installation_methods: {
      powershell_windows: winCommand,
      bash_linux_mac: posixCommand,
      github_archive_url: downloadZip
    },
    target_path: target_path || "Auto-detected MT5 Terminal MQL5 Include folder(s)",
    instructions: [
      "1. Check git status and commit/push local edits first if modifying framework files.",
      "2. Execute powershell_windows command on Windows or bash_linux_mac on Linux/macOS/Wine.",
      "3. Verify header file <ForgeAI/ForgeAI.mqh> is created in target Include directory."
    ]
  };
}

// Tool Implementation: Validate FSS JSON
function handleValidateFSS(fssJson) {
  const { errors, warnings, spec } = analyzeFSS(fssJson);

  return {
    valid: errors.length === 0,
    errors,
    warnings,
    strategy_info: {
      name: spec.name,
      symbol: spec.symbol || "Unknown",
      timeframe: spec.timeframe,
      feature_count: spec.featureCount,
      layer_count: spec.layers.length,
      input_dim: spec.featureCount,
      output_dim: spec.outDim,
      task: spec.task,
      loss: spec.loss,
      optimizer: spec.optimizer,
      generatable: errors.length === 0 && !spec.hasSequenceLayer && !spec.features.some((f) => f.type === "CUSTOM")
    }
  };
}

// Tool Implementation: Generate EA
function handleGenerateEA(fssJson) {
  const analysis = analyzeFSS(fssJson);
  const warnings = analysis.warnings.slice();
  const spec = analysis.spec;

  if (analysis.errors.length > 0) {
    return { success: false, errors: analysis.errors, warnings, code: null };
  }
  if (spec.hasSequenceLayer) {
    return {
      success: false,
      errors: [
        "The EA generator only emits flat-vector stacks (CDenseLayer, CLayerNorm, CDropoutLayer, CSoftmaxLayer, CAttentionLayer over the feature vector). " +
        "CLSTM/GRU/Bidirectional/Conv1D/MaxPool need a windowed 3D input: use forgeai_get_module_reference('validation') and CDataPipeline to build that EA manually."
      ],
      warnings,
      code: null
    };
  }
  if (spec.features.some((f) => f.type === "CUSTOM")) {
    return {
      success: false,
      errors: ["CUSTOM features cannot be generated automatically. Use RSI, EMA, ATR, PRICE_CHANGE, MOMENTUM, BODY_SIZE, WICK_UPPER, WICK_LOWER, MACD, STOCHASTIC, BOLLINGER or VOLUME_DELTA."],
      warnings,
      code: null
    };
  }

  // -------------------------------------------------------------------------
  // Indicator handles and feature extraction (every branch is real code)
  // -------------------------------------------------------------------------
  const handleDecls = [];
  const handleInits = [];
  const handleReleases = [];
  const handleChecks = [];
  const extractBlocks = [];
  const tfConst = "(ENUM_TIMEFRAMES)_Period";

  const addHandle = (idx, initExpr) => {
    handleDecls.push(`int h_${idx} = INVALID_HANDLE;`);
    handleInits.push(`   h_${idx} = ${initExpr};`);
    handleReleases.push(`   if(h_${idx} != INVALID_HANDLE) IndicatorRelease(h_${idx});`);
    handleChecks.push(`   if(h_${idx} == INVALID_HANDLE) return INIT_FAILED;`);
  };

  spec.features.forEach((feat, idx) => {
    const h = `h_${idx}`;
    const p = feat.period;

    switch (feat.type) {
      case "RSI":
        addHandle(idx, `iRSI(_Symbol, ${tfConst}, ${p}, PRICE_CLOSE)`);
        extractBlocks.push(
`   {
      double v = 0.0;
      if(!Buffer1(${h}, 0, v)) return false;
      f[${idx}] = (v - 50.0) / 50.0;
   }`);
        break;

      case "EMA":
        addHandle(idx, `iMA(_Symbol, ${tfConst}, ${p}, 0, MODE_EMA, PRICE_CLOSE)`);
        extractBlocks.push(
`   {
      double ma = 0.0, atr = 0.0;
      if(!Buffer1(${h}, 0, ma)) return false;
      if(!Buffer1(g_hAtrRef, 0, atr)) return false;
      f[${idx}] = (LastClose() - ma) / MathMax(atr, _Point);
   }`);
        break;

      case "ATR":
        addHandle(idx, `iATR(_Symbol, ${tfConst}, ${p})`);
        extractBlocks.push(
`   {
      double atr = 0.0;
      if(!Buffer1(${h}, 0, atr)) return false;
      f[${idx}] = atr / MathMax(LastClose(), _Point) * 1000.0;
   }`);
        break;

      case "PRICE_CHANGE":
      case "MOMENTUM":
        extractBlocks.push(
`   {
      double c[];
      ArraySetAsSeries(c, true);
      if(CopyClose(_Symbol, ${tfConst}, 1, ${p + 1}, c) != ${p + 1}) return false;
      double atr = 0.0;
      if(!Buffer1(g_hAtrRef, 0, atr)) return false;
      f[${idx}] = (c[0] - c[${p}]) / MathMax(atr, _Point);
   }`);
        break;

      case "BODY_SIZE":
        extractBlocks.push(
`   {
      MqlRates q[];
      ArraySetAsSeries(q, true);
      if(CopyRates(_Symbol, ${tfConst}, 1, 1, q) != 1) return false;
      double rng = q[0].high - q[0].low;
      f[${idx}] = (rng > 0.0) ? (q[0].close - q[0].open) / rng : 0.0;
   }`);
        break;

      case "WICK_UPPER":
        extractBlocks.push(
`   {
      MqlRates q[];
      ArraySetAsSeries(q, true);
      if(CopyRates(_Symbol, ${tfConst}, 1, 1, q) != 1) return false;
      double rng = q[0].high - q[0].low;
      f[${idx}] = (rng > 0.0) ? (q[0].high - MathMax(q[0].open, q[0].close)) / rng : 0.0;
   }`);
        break;

      case "WICK_LOWER":
        extractBlocks.push(
`   {
      MqlRates q[];
      ArraySetAsSeries(q, true);
      if(CopyRates(_Symbol, ${tfConst}, 1, 1, q) != 1) return false;
      double rng = q[0].high - q[0].low;
      f[${idx}] = (rng > 0.0) ? (MathMin(q[0].open, q[0].close) - q[0].low) / rng : 0.0;
   }`);
        break;

      case "MACD":
        addHandle(idx, `iMACD(_Symbol, ${tfConst}, ${feat.fast}, ${feat.slow}, ${feat.signal}, PRICE_CLOSE)`);
        extractBlocks.push(
`   {
      double macd = 0.0, atr = 0.0;
      if(!Buffer1(${h}, 0, macd)) return false;
      if(!Buffer1(g_hAtrRef, 0, atr)) return false;
      f[${idx}] = macd / MathMax(atr, _Point);
   }`);
        break;

      case "STOCHASTIC":
        addHandle(idx, `iStochastic(_Symbol, ${tfConst}, ${feat.k}, ${feat.d}, ${feat.slowing}, MODE_SMA, STO_LOWHIGH)`);
        extractBlocks.push(
`   {
      double k = 0.0;
      if(!Buffer1(${h}, 0, k)) return false;
      f[${idx}] = (k - 50.0) / 50.0;
   }`);
        break;

      case "BOLLINGER":
        addHandle(idx, `iBands(_Symbol, ${tfConst}, ${p}, 0, ${feat.deviation}, PRICE_CLOSE)`);
        extractBlocks.push(
`   {
      double base = 0.0, upper = 0.0, lower = 0.0;
      if(!Buffer1(${h}, 0, base)) return false;
      if(!Buffer1(${h}, 1, upper)) return false;
      if(!Buffer1(${h}, 2, lower)) return false;
      double width = upper - lower;
      f[${idx}] = (width > 0.0) ? (LastClose() - base) / width : 0.0;
   }`);
        break;

      case "VOLUME_DELTA":
        extractBlocks.push(
`   {
      MqlRates q[];
      ArraySetAsSeries(q, true);
      if(CopyRates(_Symbol, ${tfConst}, 1, ${p + 1}, q) != ${p + 1}) return false;
      double base = (double)q[${p}].tick_volume;
      f[${idx}] = (base > 0.0) ? ((double)q[0].tick_volume - base) / base : 0.0;
   }`);
        break;

      default:
        break;
    }
  });

  // -------------------------------------------------------------------------
  // Layer stack
  // -------------------------------------------------------------------------
  const layerInits = [];
  spec.layers.forEach((layer, idx) => {
    const lName = `layer_${idx + 1}`;
    if (layer.type === "CDenseLayer") {
      layerInits.push(`   g_model.Add(new CDenseLayer(${layer.units}, ${layer.activation}, ${layer.initializer}, "${lName}"));`);
    } else if (layer.type === "CLayerNorm") {
      layerInits.push(`   g_model.Add(new CLayerNorm(1e-5, "${lName}"));`);
    } else if (layer.type === "CDropoutLayer") {
      layerInits.push(`   g_model.Add(new CDropoutLayer(${layer.rate}, "${lName}"));`);
    } else if (layer.type === "CSoftmaxLayer") {
      layerInits.push(`   g_model.Add(new CSoftmaxLayer("${lName}"));`);
    } else if (layer.type === "CAttentionLayer") {
      layerInits.push(`   g_model.Add(new CAttentionLayer("${lName}"));`);
      warnings.push("CAttentionLayer is applied over the feature vector (treated as a sequence). Verify the output shape with forgeai_inspect_architecture before production.");
    }
  });

  // -------------------------------------------------------------------------
  // Prediction body depends on the task declared by the loss function
  // -------------------------------------------------------------------------
  let predictBody = "";
  if (spec.task === "classification") {
    predictBody = `   double pBuy  = out[0];
   double pSell = (out.Size() > 1) ? out[1] : (1.0 - pBuy);

   if(pBuy >= InpConfidence && (pBuy - pSell) >= InpMinEdge)
   {
      dir = +1;
      strength = pBuy;
      return true;
   }
   if(pSell >= InpConfidence && (pSell - pBuy) >= InpMinEdge)
   {
      dir = -1;
      strength = pSell;
      return true;
   }
   return false;`;
  } else if (spec.task === "binary") {
    predictBody = `   double pUp = out[0];

   if(pUp >= InpConfidence)
   {
      dir = +1;
      strength = pUp;
      return true;
   }
   if(pUp <= 1.0 - InpConfidence)
   {
      dir = -1;
      strength = 1.0 - pUp;
      return true;
   }
   return false;`;
  } else {
    predictBody = `   double expectedReturn = out[0];
   double threshold = MathMax(InpMinEdge, 0.0);

   if(expectedReturn >= threshold)
   {
      dir = +1;
      strength = MathMin(1.0, expectedReturn);
      return true;
   }
   if(expectedReturn <= -threshold)
   {
      dir = -1;
      strength = MathMin(1.0, -expectedReturn);
      return true;
   }
   return false;`;
  }

  // -------------------------------------------------------------------------
  // Optional blocks
  // -------------------------------------------------------------------------
  const fb = spec.feedback;
  const feedbackInput = fb.enabled ? `input bool   InpOnlineFeedback     = true;       // CAutoFeedback online learning\n` : "";
  const feedbackDecl = fb.enabled ? "CAutoFeedback    g_feedback;\n" : "";
  const feedbackInit = fb.enabled
    ? `\n   g_feedback.Init(g_model, _Symbol, InpMagic, "", (ENUM_TIMEFRAMES)_Period);\n` +
      `   g_feedback.Enable(InpOnlineFeedback);\n` +
      `   g_feedback.SetReplayCapacity(${fb.bufferCapacity});\n` +
      `   g_feedback.SetMinBufferToTrain(${fb.minBuffer});\n` +
      `   g_feedback.SetOnlineLearningRate(${fb.onlineLR});\n` +
      `   g_feedback.SetConfidenceThresholds(0.10, 0.45);\n`
    : "";
  const feedbackTick = fb.enabled ? "   g_feedback.CheckClosedTrades();\n" : "";
  const feedbackRegister = fb.enabled
    ? `
   ulong ticket = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong t = PositionGetTicket(i);
      if(t == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)InpMagic) continue;
      ticket = t;
      break;
   }
   if(ticket > 0) g_feedback.RegisterTrade(ticket, g_lastFeatures, dir, strength);
`
    : "";
  const feedbackHandler = fb.enabled
    ? `
//+------------------------------------------------------------------+
//| Forward broker transactions to the online feedback engine        |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
{
   g_feedback.OnTradeTransaction(trans, request, result);
}
`
    : "";

  const symbolCheck = spec.symbol
    ? `   if(_Symbol != "${spec.symbol}")
      Print("[ForgeAI] WARNING: FSS targets ${spec.symbol} but this EA is running on ", _Symbol, " (weights are not portable).");
`
    : "";
  const timeframeCheck = spec.timeframe !== "PERIOD_CURRENT"
    ? `   if(_Period != (ENUM_TIMEFRAMES)${spec.timeframe})
      Print("[ForgeAI] WARNING: FSS targets ${spec.timeframe} but the chart is ", EnumToString(_Period), ".");
`
    : "";

  warnings.push("Generated weights start random: train the model and validate it in the Strategy Tester before any live use.");
  if (spec.risk.slPoints <= 0 && spec.risk.profitTargetMoney <= 0 && spec.risk.lossLimitMoney <= 0) {
    warnings.push("No stop loss and no money-based exit configured: the position can only be closed manually.");
  }

  // -------------------------------------------------------------------------
  // MQL5 source
  // -------------------------------------------------------------------------
  const code = `//+------------------------------------------------------------------+
//| ${spec.name}_EA.mq5
//| ForgeAI Deep Learning Framework v0.7.0 — generated by MCP server
//| FSS: ${spec.symbol || "_Symbol"} | ${spec.timeframe} | task=${spec.task}
//| input=${spec.featureCount} output=${spec.outDim} | loss=${spec.loss}
//|
//| WARNING: weights are initialised at random. Train, validate in the
//| Strategy Tester and forward-test on demo before using real money.
//+------------------------------------------------------------------+
#property copyright "ForgeAI Trading Systems"
#property link      "https://forgeai-blc.pages.dev"
#property version   "1.00"
#property description "${spec.name} — ForgeAI EA (${spec.symbol || "chart symbol"}, ${spec.timeframe})"

#include <Trade/Trade.mqh>
#include <ForgeAI/ForgeAI.mqh>

//--- Model
input ulong  InpMagic            = ${spec.risk.magic};        // Magic number
input int    InpTimerSeconds     = ${spec.timerSeconds};      // Evaluation timer (seconds)
input double InpConfidence       = ${spec.risk.confidence};   // Minimum signal confidence
input double InpMinEdge          = ${spec.risk.minEdge};      // Minimum edge between sides
input bool   InpAllowShort       = ${spec.allowShort ? "true" : "false"};  // Allow SELL entries
${feedbackInput}
//--- Risk
input double InpLotSize          = ${spec.risk.lot};          // Volume (0 = broker minimum)
input double InpStopLossPoints   = ${spec.risk.slPoints};     // Stop loss in points (0 = none)
input double InpTakeProfitPoints = ${spec.risk.tpPoints};     // Take profit in points (0 = none)
input double InpMaxSpreadPoints  = ${spec.risk.maxSpreadPoints}; // Max spread in points (0 = ignore)
input double InpProfitTarget     = ${spec.risk.profitTargetMoney}; // Close at this floating profit (0 = off)
input double InpLossLimit        = ${spec.risk.lossLimitMoney};    // Close at this floating loss (0 = off)

//--- Indicator handles
${handleDecls.join("\n")}
int g_hAtrRef = INVALID_HANDLE;

//--- Engine
CTrade           g_trade;
CSequential     *g_model = NULL;
CInferenceEngine g_engine;
${feedbackDecl}vector g_lastFeatures;
string g_wFile = "";
string g_wKey  = "";
bool   g_ready = false;

//+------------------------------------------------------------------+
//| Copy one buffer value from the last closed bar                   |
//+------------------------------------------------------------------+
bool Buffer1(const int handle, const int buffer, double &value)
{
   if(handle == INVALID_HANDLE) return false;
   double buf[];
   ArraySetAsSeries(buf, true);
   if(CopyBuffer(handle, buffer, 1, 1, buf) != 1) return false;
   value = buf[0];
   return MathIsValidNumber(value);
}

//+------------------------------------------------------------------+
double LastClose()
{
   double c[];
   ArraySetAsSeries(c, true);
   if(CopyClose(_Symbol, (ENUM_TIMEFRAMES)_Period, 1, 1, c) != 1) return 0.0;
   return c[0];
}

//+------------------------------------------------------------------+
bool NormalizeVolume(double &vol)
{
   double vmin = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double vmax = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(step <= 0.0) step = 0.01;
   if(vol <= 0.0) vol = vmin;
   if(vol <= 0.0) return false;
   vol = MathRound(vol / step) * step;
   if(vol < vmin) vol = vmin;
   if(vmax > 0.0 && vol > vmax) vol = vmax;
   return (vol > 0.0);
}

//+------------------------------------------------------------------+
//| SL/TP respecting the broker stop level                           |
//+------------------------------------------------------------------+
bool ComputeStops(const int dir, const double price, double &sl, double &tp)
{
   sl = 0.0;
   tp = 0.0;

   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   if(point <= 0.0) return false;

   long stopsLevel = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   double minDist  = MathMax((double)stopsLevel * point, 10.0 * point);
   int    digits   = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);

   if(InpStopLossPoints > 0.0)
   {
      double d = MathMax(InpStopLossPoints * point, minDist);
      sl = NormalizeDouble(price - (double)dir * d, digits);
   }
   if(InpTakeProfitPoints > 0.0)
   {
      double d = MathMax(InpTakeProfitPoints * point, minDist);
      tp = NormalizeDouble(price + (double)dir * d, digits);
   }
   return true;
}

//+------------------------------------------------------------------+
//| Positions that belong to this EA                                 |
//+------------------------------------------------------------------+
int CountOurPositions(int &buys, int &sells)
{
   buys  = 0;
   sells = 0;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)InpMagic) continue;

      long type = PositionGetInteger(POSITION_TYPE);
      if(type == POSITION_TYPE_BUY)       buys++;
      else if(type == POSITION_TYPE_SELL) sells++;
   }
   return buys + sells;
}

//+------------------------------------------------------------------+
void CloseSide(const long type)
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)InpMagic) continue;
      if(PositionGetInteger(POSITION_TYPE) != type) continue;

      if(!g_trade.PositionClose(ticket))
         PrintFormat("[ForgeAI] Close failed #%I64u retcode=%d", ticket, g_trade.ResultRetcode());
   }
}

//+------------------------------------------------------------------+
//| Feature vector (${spec.featureCount} inputs)                     |
//+------------------------------------------------------------------+
bool ExtractFeatures(vector &f)
{
   f.Init(${spec.featureCount});
   f.Fill(0.0);

${extractBlocks.join("\n")}
   return true;
}

//+------------------------------------------------------------------+
//| Inference + decision (task=${spec.task})                         |
//+------------------------------------------------------------------+
bool PredictSignal(int &dir, double &strength)
{
   dir      = 0;
   strength = 0.0;

   vector f;
   if(!ExtractFeatures(f)) return false;
   g_lastFeatures = f;

   vector out;
   if(!g_engine.PredictFastVector(f, out) || out.Size() < 1) return false;

${predictBody}
}

//+------------------------------------------------------------------+
//| Money-based exits (same semantics as the manual EA)              |
//+------------------------------------------------------------------+
void ManagePositions()
{
   if(InpProfitTarget <= 0.0 && InpLossLimit <= 0.0) return;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)InpMagic) continue;

      double profit = PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
      bool hitTP = (InpProfitTarget > 0.0 && profit >= InpProfitTarget);
      bool hitSL = (InpLossLimit    > 0.0 && profit <= -MathAbs(InpLossLimit));
      if(!hitTP && !hitSL) continue;

      long type = PositionGetInteger(POSITION_TYPE);
      PrintFormat("[ForgeAI] Money exit #%I64u (%s) profit=%.2f",
                  ticket, (type == POSITION_TYPE_BUY ? "BUY" : "SELL"), profit);
      CloseSide(type);
      return;
   }
}

//+------------------------------------------------------------------+
void TryOpenPosition()
{
   int buys = 0, sells = 0;
   if(CountOurPositions(buys, sells) > 0) return;

   if(InpMaxSpreadPoints > 0.0 &&
      (double)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD) > InpMaxSpreadPoints) return;

   int    dir      = 0;
   double strength = 0.0;
   if(!PredictSignal(dir, strength) || dir == 0) return;
   if(dir < 0 && !InpAllowShort) return;

   double vol = InpLotSize;
   if(!NormalizeVolume(vol))
   {
      Print("[ForgeAI] Cannot resolve order volume");
      return;
   }

   double price = (dir > 0) ? SymbolInfoDouble(_Symbol, SYMBOL_ASK)
                            : SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(price <= 0.0) return;

   double sl = 0.0, tp = 0.0;
   if(!ComputeStops(dir, price, sl, tp)) return;

   bool ok = (dir > 0)
             ? g_trade.Buy(vol, _Symbol, 0.0, sl, tp, "ForgeAI MCP")
             : g_trade.Sell(vol, _Symbol, 0.0, sl, tp, "ForgeAI MCP");

   if(!ok || g_trade.ResultRetcode() != TRADE_RETCODE_DONE)
   {
      PrintFormat("[ForgeAI] Entry failed dir=%d retcode=%d comment=%s",
                  dir, g_trade.ResultRetcode(), g_trade.ResultComment());
      return;
   }
${feedbackRegister}
   PrintFormat("[ForgeAI] Opened %s vol=%.2f strength=%.3f",
               (dir > 0 ? "BUY" : "SELL"), vol, strength);
}

//+------------------------------------------------------------------+
int OnInit()
{
   if(InpTimerSeconds < 1) return INIT_PARAMETERS_INCORRECT;

${symbolCheck}${timeframeCheck}
   g_trade.SetExpertMagicNumber(InpMagic);
   g_trade.SetDeviationInPoints(10);
   g_trade.SetTypeFillingBySymbol(_Symbol);
   g_trade.LogLevel(LOG_LEVEL_ERRORS);

${handleInits.join("\n")}
   g_hAtrRef = iATR(_Symbol, (ENUM_TIMEFRAMES)_Period, 14);
   if(g_hAtrRef == INVALID_HANDLE)
   {
      Print("[ForgeAI] Cannot create the reference ATR handle");
      return INIT_FAILED;
   }
${handleChecks.join("\n")}

   g_model = new CSequential();
${layerInits.join("\n")}

   g_model.Compile(new ${spec.optimizer}(${spec.learningRate}),
                   new ${spec.loss}(),
                   new ${spec.metric}());
   g_model.Build(${spec.featureCount});

   if(!g_engine.Freeze(g_model))
   {
      Print("[ForgeAI] CInferenceEngine freeze failed: check the layer/output shape");
      return INIT_FAILED;
   }

   g_wFile = ForgeAI_GetBinaryFilename("${spec.name}", _Symbol, (ENUM_TIMEFRAMES)_Period, InpMagic);
   g_wKey  = StringFormat("${spec.name}|%s|%I64u", _Symbol, InpMagic);
   if(!g_model.LoadWeightsSecure(g_wFile, g_wKey, "${spec.name}"))
      Print("[ForgeAI] WARNING: no trained weights found. Train and validate the model before live trading.");
${feedbackInit}
   EventSetTimer(InpTimerSeconds);
   g_ready = true;

   PrintFormat("[ForgeAI] ${spec.name} ready | input=%d output=%d | task=${spec.task}",
               g_engine.InputSize(), g_engine.OutputSize());
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   EventKillTimer();

   if(g_model != NULL && g_engine.IsFrozen())
      g_model.SaveWeightsSecure(g_wFile, g_wKey, "${spec.name}");

${handleReleases.join("\n")}
   if(g_hAtrRef != INVALID_HANDLE) IndicatorRelease(g_hAtrRef);

   if(g_model != NULL)
   {
      delete g_model;
      g_model = NULL;
   }
}

//+------------------------------------------------------------------+
void OnTick()
{
   // Signals are evaluated on the timer, keeping per-tick cost at zero.
}

//+------------------------------------------------------------------+
void OnTimer()
{
   if(!g_ready || !g_engine.IsFrozen()) return;

${feedbackTick}   ManagePositions();
   TryOpenPosition();
}
${feedbackHandler}`;

  return {
    success: true,
    file_name: `${spec.name}_EA.mq5`,
    code,
    warnings,
    strategy_info: {
      name: spec.name,
      symbol: spec.symbol,
      timeframe: spec.timeframe,
      task: spec.task,
      features_extracted: spec.featureCount,
      layers_count: spec.layers.length,
      output_dim: spec.outDim,
      loss: spec.loss,
      optimizer: spec.optimizer
    }
  };
}

// Tool Implementation: System Info
function handleSystemInfo() {
  return {
    version: "0.7.0",
    framework: "ForgeAI Deep Learning Framework (Pure MQL5)",
    model_engines: ["CSequential (linear stack)", "CModel (functional DAG)"],
    inference_latency: {
      dense_mlp: "1.20-1.58 us (632k-833k preds/s)",
      conv1d: "3.19-4.08 us (245k-313k preds/s)",
      attention: "2.26-2.76 us (362k-443k preds/s)",
      bilstm: "21.78-25.30 us (39.5k-45.9k preds/s)"
    },
    supported_layers: [
      "CDenseLayer", "CLSTMLayer", "CGRULayer", "CBidirectionalLSTM",
      "CBidirectionalGRU", "CConv1DLayer", "CMaxPool1DLayer",
      "CLayerNorm", "CAttentionLayer", "CDropoutLayer", "CSoftmaxLayer"
    ],
    optimizers: ["CAdam", "CAdamW", "CRMSProp", "CSGD"],
    schedulers: ["CCosineAnnealingLR", "CReduceLROnPlateau", "CStepLR"],
    gradient_clipping: ["CLIP_BY_VALUE", "CLIP_BY_NORM"],
    losses: ["CMSE", "CMAE", "CBinaryCrossEntropy", "CCategoricalCrossEntropy (with SetClassWeights)"],
    metrics: ["CAccuracy", "CCategoricalAccuracy", "CRSquared", "CSharpeRatio", "CSortinoRatio", "CMaxDrawdown", "CProfitFactor", "CExpectancy", "CRecoveryFactor"],
    validation_engines: ["CPurgedKFold (purge + embargo)", "CWalkForwardEngine (expanding/sliding OOS)", "Permutation FeatureImportance"],
    continual_learning: ["CAutoFeedback (FixMatch confidence filtering + anchors)", "CChampionChallenger (Sharpe rollback protection)", "CReplayBuffer"],
    persistence: ["CSecureIO (v3 authenticated binary storage: SHA-256 counter-mode + tag)", "CDatabaseManager (SQLite agent logging)"]
  };
}

// Tool Implementation: Inspect Architecture
function handleInspectArchitecture(layers, inputDim = 8) {
  const warnings = [];
  const trace = [];

  if (typeof layers === "string") {
    try {
      layers = JSON.parse(layers);
    } catch (e) {
      return { status: "ERROR", error: "layers argument is an invalid JSON string: " + e.message };
    }
  }

  const dim = Math.round(finiteNumber(inputDim, 8));
  if (!Number.isFinite(dim) || dim < 1) {
    return { status: "ERROR", error: "input_dim must be an integer >= 1." };
  }
  if (!Array.isArray(layers) || layers.length === 0) {
    return { status: "ERROR", error: "layers must be a non-empty array of layer configuration objects." };
  }

  let paramsCount = 0;
  let flops = 0;
  let currentDim = dim;

  for (let idx = 0; idx < layers.length; idx++) {
    const l = layers[idx];
    if (!l || typeof l !== "object" || !l.type) {
      return { status: "ERROR", error: `Layer at index ${idx} is missing required field 'type'.` };
    }
    if (!LAYER_TYPES.includes(l.type)) {
      return {
        status: "ERROR",
        error: `Unsupported layer type '${l.type}' at index ${idx}. Valid types: ${LAYER_TYPES.join(", ")}.`
      };
    }

    const type = l.type;
    let layerParams = 0;
    let layerFlops = 0;
    let nextDim = currentDim;

    if (type === "CDenseLayer") {
      const units = Math.round(finiteNumber(l.units, 16));
      if (units < 1) return { status: "ERROR", error: `Layer ${idx} (CDenseLayer) needs 'units' >= 1.` };
      layerParams = currentDim * units + units;
      layerFlops = currentDim * units;
      nextDim = units;

    } else if (type === "CLSTMLayer" || type === "CGRULayer" || type === "CBidirectionalLSTM" || type === "CBidirectionalGRU") {
      const units = Math.round(finiteNumber(l.units, 16));
      if (units < 1) return { status: "ERROR", error: `Layer ${idx} (${type}) needs 'units' >= 1.` };
      const isLstm = type.indexOf("LSTM") >= 0;
      const bidirectional = type.indexOf("Bidirectional") >= 0;
      const gates = isLstm ? 4 : 3;
      const perDirection = gates * (currentDim * units + units * units + units);
      layerParams = (bidirectional ? 2 : 1) * perDirection;
      layerFlops = layerParams;
      nextDim = bidirectional ? units * 2 : units;

    } else if (type === "CConv1DLayer") {
      const filters = Math.round(finiteNumber(l.filters, 8));
      const kSize = Math.round(finiteNumber(l.kernel_size, 3));
      if (filters < 1) return { status: "ERROR", error: `Layer ${idx} (CConv1DLayer) needs 'filters' >= 1.` };
      if (kSize < 1) return { status: "ERROR", error: `Layer ${idx} (CConv1DLayer) needs 'kernel_size' >= 1.` };
      layerParams = filters * (currentDim * kSize + 1);
      layerFlops = layerParams;
      nextDim = filters;

    } else if (type === "CMaxPool1DLayer") {
      layerParams = 0;
      layerFlops = currentDim;

    } else if (type === "CLayerNorm") {
      layerParams = 2 * currentDim;
      layerFlops = currentDim;

    } else if (type === "CAttentionLayer") {
      // q, k, v projections + bias
      layerParams = 3 * (currentDim * currentDim + currentDim);
      layerFlops = 2 * currentDim * currentDim;

    } else if (type === "CDropoutLayer") {
      const rate = finiteNumber(l.rate, 0.5);
      if (rate < 0 || rate >= 1) return { status: "ERROR", error: `Layer ${idx} (CDropoutLayer) needs 'rate' in [0, 1).` };
      if (rate >= 0.5) warnings.push(`Layer ${idx}: dropout rate ${rate} is aggressive for financial time series.`);
      layerParams = 0;

    } else if (type === "CSoftmaxLayer") {
      layerParams = 0;
      layerFlops = currentDim;
    }

    paramsCount += layerParams;
    flops += layerFlops;

    trace.push({
      layer_index: idx,
      type,
      input_dim: currentDim,
      output_dim: nextDim,
      trainable_parameters: layerParams
    });

    currentDim = nextDim;
  }

  const lastLayer = layers[layers.length - 1];
  if (lastLayer.type === "CSoftmaxLayer" && layers.length > 1) {
    const beforeLast = layers[layers.length - 2];
    if (beforeLast.type !== "CDenseLayer") {
      warnings.push("CSoftmaxLayer should follow a CDenseLayer head (linear logits).");
    }
  }
  const softmaxIndex = layers.findIndex((l) => l.type === "CSoftmaxLayer");
  if (softmaxIndex >= 0 && softmaxIndex !== layers.length - 1) {
    warnings.push("CSoftmaxLayer is not the last layer: softmax mid-stack destroys the gradient signal.");
  }
  if (paramsCount === 0) {
    warnings.push("The stack has no trainable parameters.");
  }
  if (currentDim < 1) {
    warnings.push("The stack produces an empty output.");
  }

  const memoryKb = (paramsCount * 4) / 1024; // float32 weights + gradient/optimizer state is ~4x this

  return {
    status: "OK",
    input_dimension: dim,
    output_dimension: currentDim,
    total_trainable_parameters: paramsCount,
    estimated_memory_kb: Math.round(memoryKb * 100) / 100,
    estimated_flops_per_prediction: flops,
    estimated_flops_per_tick: flops,
    warnings,
    architecture_trace: trace,
    notes: "FLOPs and memory are forward-pass estimates; training keeps ~4x the weight memory for gradients and Adam state."
  };
}

// Tool Implementation: Dataset & Validation Pipeline Inspector
function handleInspectDatasetPipeline(sampleCount = 5000, featureCount = 8, purgeCandles = 10, embargoCandles = 20, scalerType = "MinMax") {
  const total = Math.max(1, Math.round(finiteNumber(sampleCount, 5000)));
  const feats = Math.max(1, Math.round(finiteNumber(featureCount, 8)));
  const purge = Math.max(0, Math.round(finiteNumber(purgeCandles, 10)));
  const embargo = Math.max(0, Math.round(finiteNumber(embargoCandles, 20)));
  const scaler = ["MinMax", "Standard", "Robust"].includes(scalerType) ? scalerType : "MinMax";

  const folds = 5;
  const testSamples = Math.floor(total / folds);
  const trainSamples = total - testSamples;
  // Indices dropped around every test block: purge (both sides) + embargo after the block.
  const droppedPerFold = Math.min(trainSamples, 2 * purge + embargo);
  const purgedTrainSamples = Math.max(0, trainSamples - droppedPerFold);
  const dataMemoryKb = Math.round((total * feats * 8) / 1024 * 100) / 100;

  const scalerClass = {
    MinMax: "CMinMaxNormalizer (single series) / COutOfSampleScaler (matrix, per feature)",
    Standard: "COutOfSampleScaler (z-score on the train slice)",
    Robust: "COutOfSampleScaler (winsorise outliers before Fit)"
  }[scaler];

  const codeSnippet = `// MQL5: purged split + scaler fitted on the train slice only
#include <ForgeAI/ForgeAI.mqh>

// 1) Indices with purge + embargo (CPurgedKFold lives in validation/PurgedCV.mqh)
CPurgedKFold cv(${folds}, ${purge}, ${embargo});
SCVFold folds[];
if(!cv.Split(${total}, folds))
{
   Print("[ForgeAI] Not enough samples for ${folds} purged folds");
   return;
}

for(int k = 0; k < ArraySize(folds); k++)
{
   matrix X_train, y_train, X_val, y_val;
   BuildFoldMatrices(X_raw, y_raw, folds[k].trainIndices, folds[k].testIndices,
                     X_train, y_train, X_val, y_val); // tu helper de indexado

   // 2) Scaler: Fit SOLO con train, luego Transform a train y val (cero fuga)
   COutOfSampleScaler scaler;              // utils/DataPipeline.mqh
   if(!scaler.Fit(X_train)) continue;
   scaler.Transform(X_train);
   scaler.Transform(X_val);

   g_model.Fit(X_train, y_train, 32, 60, 0.0);   // valFraction 0: la validacion es el fold
   PrintFormat("[ForgeAI] Fold %d/%d  val loss=%.5f", k + 1, ArraySize(folds),
               g_model.EvaluateLoss(X_val, y_val));
}
`;

  return {
    status: "OK",
    dataset_summary: {
      total_samples: total,
      folds,
      test_samples_per_fold: testSamples,
      train_samples_per_fold: trainSamples,
      purged_effective_train: purgedTrainSamples,
      dropped_indices_per_fold: droppedPerFold,
      memory_usage_kb: dataMemoryKb
    },
    validation_pipeline: {
      purge_window_candles: purge,
      embargo_window_candles: embargo,
      look_ahead_leakage_prevented: true,
      scaler_selected: scaler,
      scaler_class: scalerClass
    },
    notes: [
      "CPurgedKFold.Split(nSamples, folds) fills SCVFold.trainIndices/testIndices.",
      "Fit the scaler on the train indices only; transforming the full matrix first leaks the future.",
      "Never shuffle time series: CSequential with SetTemporalSplit(true) keeps the last samples for validation."
    ],
    mql5_code_snippet: codeSnippet
  };
}

// Tool Implementation: Continual Learning Configuration
function handleConfigureContinualLearning(confidence = 0.70, anchorSamples = 10, bufferCapacity = 500, rollbackSharpe = 1.0) {
  const conf = clampNumber(finiteNumber(confidence, 0.70), 0.50, 0.99);
  const anchors = clampNumber(Math.round(finiteNumber(anchorSamples, 10)), 0, 500);
  const capacity = clampNumber(Math.round(finiteNumber(bufferCapacity, 500)), 10, 100000);
  const sharpeMin = finiteNumber(rollbackSharpe, 1.0);

  // FixMatch window: probabilities inside (low, high) are considered ambiguous
  const low = Math.round((1.0 - conf) * 100) / 100;

  const codeSnippet = `// MQL5: continual learning with the real ForgeAI v0.7.0 API
#include <ForgeAI/ForgeAI.mqh>

CReplayBuffer       g_replayBuffer(${capacity});            // feedback/ReplayBuffer.mqh
CAutoFeedback       g_feedback;                             // constructor takes NO arguments
CChampionChallenger g_guard("ForgeAI_Champion.bin", "ForgeAI_Challenger.bin");

int OnInit()
{
   g_model = new CSequential();
   // ... g_model.Add(...); g_model.Compile(new CAdam(0.001), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());
   g_model.Build(FEATURE_COUNT);

   // 1) Bind the model and the persistent replay buffer (per symbol/TF/magic file)
   if(!g_feedback.Init(g_model, _Symbol, InpMagic, "", (ENUM_TIMEFRAMES)_Period))
      return INIT_FAILED;

   g_feedback.Enable(true);
   g_feedback.SetReplayCapacity(${capacity});
   g_feedback.SetMinBufferToTrain(8);                 // muestras minimas antes de reentrenar
   g_feedback.SetBatchSize(8);
   g_feedback.SetOnlineEpochs(3);
   g_feedback.SetOnlineLearningRate(0.0005);          // 1/2 del LR base
   g_feedback.SetAnchorRatio(0.30);                   // 30% anclas historicas en cada refit
   g_feedback.SetConfidenceThresholds(${low}, ${conf}); // FixMatch: descarta prob en (${low}, ${conf})

   // 2) Ground truth anti-colapso (etiqueta 1/0 calculada con resultado futuro)
   for(int i = 0; i < ${anchors}; i++)
      g_feedback.AddAnchorExperience(anchorFeatures[i], anchorLabels[i], anchorDirs[i]);

   // 3) Champion inicial = pesos actuales
   if(!g_guard.Init(g_model)) Print("[ForgeAI] ChampionChallenger no inicializado");

   return INIT_SUCCEEDED;
}

// Registro obligatorio tras cada apertura real (guarda features + direccion + probabilidad)
void RegisterEntry(const ulong ticket, const vector &features, const int dir, const double prob)
{
   if(!g_feedback.RegisterTrade(ticket, features, dir, prob))
      PrintFormat("[ForgeAI] Trade #%I64u descartado por certeza ambigua", ticket);
}

// Etiquetado automatico al cerrar: por transaccion o por escaneo de respaldo
void OnTradeTransaction(const MqlTradeTransaction &trans, const MqlTradeRequest &request, const MqlTradeResult &result)
{
   g_feedback.OnTradeTransaction(trans, request, result);
}

void OnTimer()
{
   g_feedback.CheckClosedTrades();   // respaldo si el evento no llego
   EvaluateChampion();
}

// 4) Promocion / rollback cada N operaciones cerradas
void EvaluateChampion()
{
   matrix Xv, yv;
   if(!g_feedback.GetMixedReplayMatrices(Xv, yv)) return;   // online + anclas
   if(Xv.Rows() < 32) return;

   // Sharpe de la curva de PnL (g_pnlHistory: vector propio, alimentado en cada cierre)

   g_feedback.GetPnLHistory(pnlHistory);                    // o manten tu propio vector de PnL
   CSharpeRatio sharpeCalc(0.0, 252.0);
   double sharpe = (pnlHistory.Size() > 1) ? sharpeCalc.ComputeReturns(pnlHistory) : 0.0;

   if(sharpe < ${sharpeMin})
   {
      PrintFormat("[ForgeAI] Sharpe %.2f < ${sharpeMin}: rollback al Champion", sharpe);
      g_guard.RollbackToChampion();
      return;
   }

   g_guard.EvaluateAndPromote(Xv, yv);   // PROMOTE_BY_LOSS por defecto
}
`;

  return {
    status: "OK",
    feedback_config: {
      confidence_filtering_threshold: conf,
      fixmatch_reject_window: [low, conf],
      anchor_grounding_samples: anchors,
      replay_buffer_capacity: capacity,
      rollback_protection_sharpe_min: sharpeMin
    },
    real_api_notes: [
      "CAutoFeedback() has no constructor arguments: configure it with Init() + setters.",
      "CReplayBuffer.Add(ticket, direction, pnl, label, features, maxDrawdown) is called internally by ApplyFeedback/CheckClosedTrades; do not call it by hand for live trades.",
      "EvaluateAndPromote(X_val, y_val) saves the challenger, reloads the champion, compares losses and rolls back when the challenger is not better.",
      "GetMixedReplayMatrices returns one-hot-free scalar labels (output_dim = 1); use a sigmoid/BCE head for this pipeline."
    ],
    safeguards: [
      "FixMatch pseudo-label filtering on ambiguous confidence",
      "Anchor grounding against catastrophic forgetting",
      "Replay buffer persisted per symbol/timeframe/magic",
      "Champion/Challenger loss promotion with Sharpe floor rollback"
    ],
    mql5_code_snippet: codeSnippet
  };
}

// Tool Implementation: Module API Reference Catalog
function handleGetModuleReference(moduleName) {
  const modules = {
    core: {
      headers: ["core/Tensor.mqh", "core/MatrixOps.mqh", "core/MathOps.mqh", "core/Activations.mqh", "core/Initializers.mqh", "core/AutoDiff.mqh"],
      description: "Numerical foundations, double-precision matrix operations, activation functions (AF_RELU, AF_SIGMOID, AF_TANH, AF_LEAKY_RELU, AF_LINEAR), weight initializers (INIT_GLOROT_UNIFORM, INIT_HE_NORMAL, INIT_XAVIER_NORMAL), NaN/Inf numerical guards, and automatic differentiation.",
      sample: "vector z; z.Init(3); z.Fill(0.0); SanitizeVector(z);"
    },
    layers: {
      headers: ["layers/DenseLayer.mqh", "layers/LSTMLayer.mqh", "layers/GRULayer.mqh", "layers/Bidirectional.mqh", "layers/Conv1DLayer.mqh", "layers/LayerNorm.mqh", "layers/AttentionLayer.mqh", "layers/SoftmaxLayer.mqh", "layers/DropoutLayer.mqh"],
      description: "Neural network layer primitives with full BPTT for recurrent layers (LSTM, GRU, BiLSTM, BiGRU), 1D temporal self-attention, layer normalization, 1D convolution, max pooling, dropout, and softmax.",
      sample: "model.Add(new CBidirectionalLSTM(16, 10, 4)); model.Add(new CLayerNorm()); model.Add(new CAttentionLayer());"
    },
    models: {
      headers: ["models/Sequential.mqh", "models/Model.mqh"],
      description: "CSequential (Keras-like linear stack) and CModel (functional DAG multi-input/multi-output graph engine). Handles layer stack compilation, loss calculation, evaluation, and atomic weight saving.",
      sample: "CSequential model; model.Add(new CDenseLayer(32)); model.Compile(opt, loss, metric); model.Build(8);"
    },
    optimizers: {
      headers: ["optimizers/SGD.mqh", "optimizers/Adam.mqh", "optimizers/AdamW.mqh", "optimizers/RMSProp.mqh", "optimizers/Schedulers.mqh"],
      description: "Adaptive optimizers with momentum, weight decay, learning rate schedulers (CCosineAnnealingLR, CReduceLROnPlateau, CStepLR), and gradient clipping (CLIP_BY_VALUE, CLIP_BY_NORM).",
      sample: "CAdam opt(0.001); // CAdamW, CRMSProp and CSGD share the same Compile() wiring"
    },
    losses: {
      headers: ["losses/MSE.mqh", "losses/MAE.mqh", "losses/BinaryCrossEntropy.mqh", "losses/CategoricalCrossEntropy.mqh"],
      description: "Loss functions supporting class weights for imbalanced financial data (BUY/SELL/HOLD class imbalance handling).",
      sample: "CCategoricalCrossEntropy loss; loss.SetClassWeights(weights_vec);"
    },
    metrics: {
      headers: ["metrics/Accuracy.mqh", "metrics/CategoricalAccuracy.mqh", "metrics/RSquared.mqh", "metrics/FinancialMetrics.mqh"],
      description: "Classification, regression, and quantitative trading metrics: Sharpe Ratio, Sortino Ratio, Max Drawdown (pct/abs), Profit Factor, Expectancy, and Recovery Factor.",
      sample: "CSharpeRatio sharpe(0.0, 252.0); double s = sharpe.ComputeReturns(returns);"
    },
    validation: {
      headers: ["validation/PurgedCV.mqh", "validation/WalkForwardEngine.mqh", "validation/FeatureImportance.mqh"],
      description: "Time-series validation preventing look-ahead leakage: CPurgedKFold (purge + embargo), CWalkForwardEngine (expanding/sliding windows), and Permutation Feature Importance.",
      sample: "CPurgedKFold cv(5, 10, 20); SCVFold folds[]; cv.Split(nSamples, folds);"
    },
    inference: {
      headers: ["inference/InferenceEngine.mqh"],
      description: "Frozen, allocation-light hotpath inference engine (1.2-1.6 us) designed specifically for OnTick() execution without dynamic memory allocation.",
      sample: "CInferenceEngine engine; engine.Freeze(&model); engine.PredictFastVector(features, probs);"
    },
    feedback: {
      headers: ["feedback/ReplayBuffer.mqh", "feedback/AutoFeedback.mqh", "feedback/ChampionChallenger.mqh"],
      description: "Continual online learning and feedback anti-collapse engine: CAutoFeedback (FixMatch pseudo-labeling confidence filtering + anchor grounding), CReplayBuffer, and CChampionChallenger metric rollback safeguards.",
      sample: "CAutoFeedback fb; fb.Init(&model, _Symbol, magic); fb.RegisterTrade(ticket, features, dir, prob);"
    },
    persistence: {
      headers: ["core/Serialization.mqh", "core/SecureIO.mqh", "utils/DatabaseManager.mqh"],
      description: "Persistence engine v3 with atomic binary write guards, SHA-256 counter-mode keystream (not AES) plus an authentication tag, and SQLite CDatabaseManager agent logging.",
      sample: "model.SaveWeightsSecure(filename, key, label); model.LoadWeightsSecure(filename, key, label);"
    },
    utils: {
      headers: ["utils/DataUtils.mqh", "utils/Normalizer.mqh", "utils/DataPipeline.mqh", "utils/DatabaseManager.mqh"],
      description: "Data preprocessing utilities: CMinMaxNormalizer, CStandardScaler, CRobustScaler, CDataPipeline, and SQLite database logging.",
      sample: "CMinMaxNormalizer norm; norm.Fit(series, n); norm.TransformArray(series, n);"
    }
  };

  const mod = modules[moduleName.toLowerCase()];
  if (!mod) {
    return { status: "ERROR", error: `Module '${moduleName}' not found. Valid modules: ${Object.keys(modules).join(", ")}` };
  }

  return {
    status: "OK",
    module: moduleName,
    headers: mod.headers,
    description: mod.description,
    mql5_usage_example: mod.sample
  };
}

// JSON-RPC Request Handler
async function processJsonRpcRequest(rpcReq) {
  if (!rpcReq || typeof rpcReq !== "object" || Array.isArray(rpcReq) || typeof rpcReq.method !== "string") {
    return {
      jsonrpc: "2.0",
      id: (rpcReq && typeof rpcReq === "object" && rpcReq.id !== undefined) ? rpcReq.id : null,
      error: { code: -32600, message: "Invalid Request: 'method' must be a string." }
    };
  }

  const { id, method, params } = rpcReq;

  switch (method) {
    case "initialize":
      return {
        jsonrpc: "2.0",
        id,
        result: {
          protocolVersion: "2024-11-05",
          capabilities: {
            tools: {},
            prompts: {},
            resources: {}
          },
          serverInfo: SERVER_INFO
        }
      };

    case "notifications/initialized":
      return null;

    case "ping":
      return { jsonrpc: "2.0", id, result: {} };

    case "tools/list":
      return {
        jsonrpc: "2.0",
        id,
        result: { tools: TOOLS }
      };

    case "tools/call": {
      const toolName = params?.name;
      const args = params?.arguments || {};
      let contentResult = null;
      try {

      if (toolName === "forgeai_install_framework") {
        contentResult = handleInstallFramework(args.target_path, args.force_download);
      } else if (toolName === "forgeai_validate_fss") {
        contentResult = handleValidateFSS(args.fss_json);
      } else if (toolName === "forgeai_generate_ea") {
        contentResult = handleGenerateEA(args.fss_json);
      } else if (toolName === "forgeai_get_system_info") {
        contentResult = handleSystemInfo();
      } else if (toolName === "forgeai_inspect_architecture") {
        contentResult = handleInspectArchitecture(args.layers, args.input_dim);
      } else if (toolName === "forgeai_inspect_dataset_pipeline") {
        contentResult = handleInspectDatasetPipeline(args.sample_count, args.feature_count, args.purge_candles, args.embargo_candles, args.scaler_type);
      } else if (toolName === "forgeai_configure_continual_learning") {
        contentResult = handleConfigureContinualLearning(args.confidence_threshold, args.anchor_samples_per_class, args.buffer_capacity, args.rollback_sharpe_min);
      } else if (toolName === "forgeai_get_module_reference") {
        contentResult = handleGetModuleReference(args.module_name);
      } else {
        return {
          jsonrpc: "2.0",
          id,
          error: { code: -32601, message: `Tool '${toolName}' not found.` }
        };
      }

      } catch (toolError) {
        return {
          jsonrpc: "2.0",
          id,
          error: { code: -32603, message: "Tool execution failed: " + (toolError && toolError.message ? toolError.message : String(toolError)) }
        };
      }

      return {
        jsonrpc: "2.0",
        id,
        result: {
          isError: !!(contentResult && (contentResult.success === false || contentResult.valid === false || contentResult.status === "ERROR")),
          content: [
            {
              type: "text",
              text: typeof contentResult === "string" ? contentResult : JSON.stringify(contentResult, null, 2)
            }
          ]
        }
      };
    }

    case "prompts/list":
      return {
        jsonrpc: "2.0",
        id,
        result: { prompts: PROMPTS }
      };

    case "prompts/get": {
      const name = params?.name;
      const args = params?.arguments || {};
      if (name === "forgeai_strategy_assistant") {
        return {
          jsonrpc: "2.0",
          id,
          result: {
            description: "High-Frequency Deep Learning Strategy Assistant",
            messages: [
              {
                role: "user",
                content: {
                  type: "text",
                  text: `You are an expert Senior Quant & MQL5 Developer using ForgeAI v0.7.0. Design a high-frequency trading strategy for ${args.asset_type || "Gold"} on timeframe ${args.timeframe || "M1"}. Use ${args.architecture || "Conv1D + CAttentionLayer"} and output valid FSS JSON.`
                }
              }
            ]
          }
        };
      }
      if (name === "forgeai_mql5_code_review") {
        return {
          jsonrpc: "2.0",
          id,
          result: {
            description: "MQL5 Deep Learning Code Auditor",
            messages: [
              {
                role: "user",
                content: {
                  type: "text",
                  text: `Audit the following MQL5 code for CInferenceEngine safety, array allocation leaks, and indicator handle releases:\n\n\`\`\`mql5\n${args.mql5_code || "// MQL5 code snippet"}\n\`\`\``
                }
              }
            ]
          }
        };
      }
      if (name === "forgeai_debug_ea") {
        return {
          jsonrpc: "2.0",
          id,
          result: {
            description: "ForgeAI EA Compiler & Runtime Debugger",
            messages: [
              {
                role: "user",
                content: {
                  type: "text",
                  text: `Diagnose the following MetaEditor compilation or execution error:\n\n${args.error_message || "Error code"}`
                }
              }
            ]
          }
        };
      }
      if (name === "forgeai_online_learning_setup") {
        return {
          jsonrpc: "2.0",
          id,
          result: {
            description: "ForgeAI Online Learning & Champion/Challenger Setup",
            messages: [
              {
                role: "user",
                content: {
                  type: "text",
                  text: `Provide complete MQL5 integration code for online fine-tuning and Champion/Challenger rollback protection for Expert Advisor '${args.ea_name || "ForgeAI_EA"}'.`
                }
              }
            ]
          }
        };
      }
      return {
        jsonrpc: "2.0",
        id,
        error: { code: -32601, message: `Prompt '${name}' not found.` }
      };
    }

    case "resources/list":
      return {
        jsonrpc: "2.0",
        id,
        result: { resources: RESOURCES }
      };

    case "resources/read": {
      const uri = params?.uri;
      if (uri === "forgeai://fss/schema") {
        return {
          jsonrpc: "2.0",
          id,
          result: {
            contents: [
              {
                uri,
                mimeType: "application/json",
                text: JSON.stringify(FSS_SCHEMA, null, 2)
              }
            ]
          }
        };
      }
      if (uri === "forgeai://docs/architecture") {
        return {
          jsonrpc: "2.0",
          id,
          result: {
            contents: [
              {
                uri,
                mimeType: "text/markdown",
                text: "# ForgeAI v0.7.0 Architecture Overview\n\n- **Frozen CInferenceEngine**: 1.2-1.6 us measured hot path (three-run range, see docs/benchmarks.md).\n- **Temporal Self-Attention**: `CAttentionLayer` for multi-candle context.\n- **Bidirectional Recurrent Layers**: `CBidirectionalLSTM` and `CBidirectionalGRU`.\n- **Time-Series Validation**: `CPurgedKFold` (purge + embargo) and `CWalkForwardEngine`.\n- **Continual Learning**: `CAutoFeedback` with FixMatch confidence filtering & `CChampionChallenger` rollback.\n"
              }
            ]
          }
        };
      }
      if (uri === "forgeai://docs/benchmarks") {
        return {
          jsonrpc: "2.0",
          id,
          result: {
            contents: [
              {
                uri,
                mimeType: "text/markdown",
                text: "# ForgeAI CInferenceEngine Latency Benchmarks (MT5 x64 CPU, three runs, min-max)\n\n| Architecture | Latency (µs) | Throughput (preds/s) |\n|---|---|---|\n| Dense MLP 20-64-32-3 | 1.20-1.58 µs | 632k-833k |\n| Self-Attention + LN | 2.26-2.76 µs | 362k-443k |\n| Conv1D 10x4 | 3.19-4.08 µs | 245k-313k |\n| BiLSTM 10x4 | 21.78-25.30 µs | 39.5k-45.9k |\n"
              }
            ]
          }
        };
      }
      if (uri === "forgeai://docs/modules") {
        return {
          jsonrpc: "2.0",
          id,
          result: {
            contents: [
              {
                uri,
                mimeType: "text/markdown",
                text: "# ForgeAI Complete 10-Module Catalog\n\n1. **Core & Math**: Tensor, MatrixOps, MathOps, Activations, Initializers, AutoDiff\n2. **Layers**: Dense, LSTM, GRU, BiLSTM, BiGRU, Conv1D, MaxPool1D, LayerNorm, Attention, Softmax, Dropout\n3. **Models**: CSequential, CModel (Functional DAG)\n4. **Optimizers**: SGD, Adam, AdamW, RMSProp, CosineAnnealing, ReduceLROnPlateau, StepLR\n5. **Losses & Metrics**: MSE, MAE, Binary/Categorical CrossEntropy, Accuracy, Sharpe, Sortino, MaxDD, ProfitFactor\n6. **Validation**: PurgedKFold, WalkForwardEngine, FeatureImportance, Normalizer\n7. **Inference**: CInferenceEngine (frozen hotpath 1.2-1.6 us)\n8. **Feedback**: ReplayBuffer, AutoFeedback, ChampionChallenger\n9. **Persistence**: CSecureIO (v3 authenticated binary storage: SHA-256 counter-mode + tag), CDatabaseManager\n10. **Utils**: CMinMaxNormalizer, CStandardScaler, CRobustScaler, CDataPipeline\n"
              }
            ]
          }
        };
      }
      if (uri === "forgeai://docs/cheat_sheet") {
        return {
          jsonrpc: "2.0",
          id,
          result: {
            contents: [
              {
                uri,
                mimeType: "text/markdown",
                text: "# ForgeAI MQL5 Quick Reference\n\n\u0060\u0060\u0060mql5\n#include <ForgeAI/ForgeAI.mqh>\n\nCSequential model;\nmodel.Add(new CDenseLayer(24, AF_RELU, INIT_GLOROT_UNIFORM, \"d1\"));\nmodel.Add(new CLayerNorm(1e-5, \"ln\"));\nmodel.Add(new CDenseLayer(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, \"out\"));\nmodel.Compile(new CAdam(0.001), new CBinaryCrossEntropy(), new CAccuracy());\nmodel.Build(FEATURE_COUNT);\n\nCInferenceEngine engine;\nengine.Freeze(&model);\nvector out;\nengine.PredictFastVector(features, out);\n\u0060\u0060\u0060\n"
              }
            ]
          }
        };
      }
      if (uri === "forgeai://docs/continual_learning") {
        return {
          jsonrpc: "2.0",
          id,
          result: {
            contents: [
              {
                uri,
                mimeType: "text/markdown",
                text: "# ForgeAI Continual Learning\n\n- \u0060CAutoFeedback.Init(model, symbol, magic, path, tf)\u0060 binds the model and loads the per-symbol replay buffer.\n- \u0060SetConfidenceThresholds(low, high)\u0060 drives the FixMatch filter (ambiguous probabilities are discarded).\n- \u0060RegisterTrade(ticket, features, dir, prob)\u0060 must be called after every successful entry.\n- \u0060CheckClosedTrades()\u0060 labels outcomes and triggers the online refit with rollback on loss degradation.\n- \u0060CChampionChallenger.Init(model)\u0060 + \u0060EvaluateAndPromote(X_val, y_val)\u0060 promote only when the challenger beats the champion.\n"
              }
            ]
          }
        };
      }
      return {
        jsonrpc: "2.0",
        id,
        error: { code: -32602, message: `Resource '${uri}' not found.` }
      };
    }

    default:
      return {
        jsonrpc: "2.0",
        id,
        error: { code: -32601, message: `Method '${method}' not supported.` }
      };
  }
}

// HTML Dashboard Generator for Web Browsers
function renderDashboardHtml() {
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>ForgeAI Remote MCP Server</title>
  <link rel="icon" type="image/svg+xml" href="https://forgeai-blc.pages.dev/favicon.svg">
  <style>
    :root {
      --bg: #090d16;
      --card-bg: #121826;
      --border: #1e293b;
      --primary: #38bdf8;
      --accent: #818cf8;
      --text: #f8fafc;
      --muted: #94a3b8;
      --success: #34d399;
    }
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; }
    body { background: var(--bg); color: var(--text); padding: 2rem 1rem; line-height: 1.6; }
    .container { max-width: 900px; margin: 0 auto; }
    .header { text-align: center; margin-bottom: 3rem; }
    .badge { display: inline-block; background: rgba(56,189,248,0.1); color: var(--primary); border: 1px solid rgba(56,189,248,0.3); padding: 0.25rem 0.75rem; border-radius: 999px; font-size: 0.85rem; font-weight: 600; margin-bottom: 1rem; }
    h1 { font-size: 2.25rem; font-weight: 800; background: linear-gradient(to right, #38bdf8, #818cf8); -webkit-background-clip: text; -webkit-text-fill-color: transparent; margin-bottom: 0.5rem; }
    p.subtitle { color: var(--muted); font-size: 1.1rem; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); gap: 1.5rem; margin-bottom: 2rem; }
    .card { background: var(--card-bg); border: 1px solid var(--border); border-radius: 12px; padding: 1.5rem; }
    .card h3 { font-size: 1.1rem; margin-bottom: 0.75rem; color: var(--primary); display: flex; align-items: center; gap: 0.5rem; }
    .status-dot { width: 10px; height: 10px; background: var(--success); border-radius: 50%; box-shadow: 0 0 10px var(--success); }
    code { background: rgba(15, 23, 42, 0.8); color: #e2e8f0; padding: 0.2rem 0.4rem; border-radius: 6px; font-family: monospace; font-size: 0.9rem; }
    pre { background: #0b0f19; border: 1px solid var(--border); padding: 1rem; border-radius: 8px; overflow-x: auto; color: #a5f3fc; font-size: 0.85rem; margin-top: 0.5rem; }
    .btn { display: inline-block; background: var(--primary); color: #0f172a; font-weight: 700; padding: 0.6rem 1.2rem; border-radius: 8px; text-decoration: none; transition: opacity 0.2s; }
    .btn:hover { opacity: 0.9; }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <span class="badge">Model Context Protocol v2024-11-05</span>
      <h1>ForgeAI MCP Remote Server</h1>
      <p class="subtitle">Official Cloudflare Serverless MCP Engine for MetaTrader 5 Deep Learning</p>
    </div>

    <div class="grid">
      <div class="card">
        <h3><span class="status-dot"></span> Server Status</h3>
        <p>Endpoint: <code>/mcp-server</code></p>
        <p>Version: <code>v0.7.0 (100% Primitive Engine)</code></p>
        <p>Runtime: Cloudflare Pages Functions</p>
        <p>Transport: JSON-RPC 2.0 & SSE Stream</p>
      </div>

      <div class="card">
        <h3>🛠️ Active MCP Tools (100% Coverage)</h3>
        <ul style="padding-left: 1.2rem; color: var(--muted); font-size: 0.9rem;">
          <li><code>forgeai_validate_fss</code></li>
          <li><code>forgeai_generate_ea</code></li>
          <li><code>forgeai_get_system_info</code></li>
          <li><code>forgeai_inspect_architecture</code></li>
          <li><code>forgeai_inspect_dataset_pipeline</code></li>
          <li><code>forgeai_configure_continual_learning</code></li>
          <li><code>forgeai_get_module_reference</code></li>
        </ul>
      </div>
    </div>

    <div class="card" style="margin-bottom: 1.5rem;">
      <h3>🤖 How to Connect (Cursor / Claude Code / Gemini CLI)</h3>
      <p style="color: var(--muted); margin-bottom: 0.5rem;">Add the remote MCP server URL to your AI Assistant configuration file:</p>
      <pre><code>{
  "mcpServers": {
    "forgeai": {
      "url": "https://forgeai-blc.pages.dev/mcp-server"
    }
  }
}</code></pre>
    </div>

    <div style="text-align: center; margin-top: 2rem;">
      <a href="https://forgeai-blc.pages.dev" class="btn">Return to ForgeAI Web Portal 🌐</a>
    </div>
  </div>
</body>
</html>`;
}

// Cloudflare Pages Function Request Entrypoint
export async function onRequest(context) {
  const { request } = context;
  const url = new URL(request.url);

  if (request.method === "OPTIONS") {
    return new Response(null, {
      status: 204,
      headers: corsHeaders()
    });
  }

  if (request.method === "GET") {
    const isSse = url.pathname.endsWith("/sse") ||
      (request.headers.get("accept") || "").includes("text/event-stream");

    if (isSse) {
      // This Pages Function is stateless: it cannot hold a push stream per session.
      // Streamable HTTP clients must POST JSON-RPC to /mcp-server and read the JSON reply.
      return new Response(
        JSON.stringify({
          jsonrpc: "2.0",
          id: null,
          error: {
            code: -32600,
            message: "SSE transport is not supported by this stateless deployment. POST JSON-RPC to /mcp-server (or /mcp) instead."
          }
        }),
        { status: 406, headers: { ...corsHeaders(), "Content-Type": "application/json", "mcp-session-id": mcpSessionId(request) } }
      );
    }

    const acceptHeader = request.headers.get("accept") || "";
    if (acceptHeader.includes("text/html")) {
      return new Response(renderDashboardHtml(), {
        status: 200,
        headers: {
          ...corsHeaders(),
          "Content-Type": "text/html; charset=utf-8"
        }
      });
    }

    return new Response(JSON.stringify(SERVER_INFO, null, 2), {
      status: 200,
      headers: {
        ...corsHeaders(),
        "Content-Type": "application/json"
      }
    });
  }

  if (request.method === "POST") {
    try {
      const declaredLength = Number(request.headers.get("content-length") || 0);
      if (declaredLength > 1048576) {
        return new Response(
          JSON.stringify({ jsonrpc: "2.0", id: null, error: { code: -32600, message: "Request body too large (max 1 MiB)." } }),
          { status: 413, headers: { ...corsHeaders(), "Content-Type": "application/json", "mcp-session-id": mcpSessionId(request) } }
        );
      }

      const payload = await request.json();

      if (Array.isArray(payload)) {
        const responses = await Promise.all(payload.map(processJsonRpcRequest));
        const filtered = responses.filter(r => r !== null);
        return new Response(JSON.stringify(filtered), {
          status: 200,
          headers: { ...corsHeaders(), "Content-Type": "application/json", "mcp-session-id": mcpSessionId(request) }
        });
      }

      const response = await processJsonRpcRequest(payload);
      if (response === null) {
        return new Response(null, { status: 202, headers: { ...corsHeaders(), "mcp-session-id": mcpSessionId(request) } });
      }

      return new Response(JSON.stringify(response), {
        status: 200,
        headers: { ...corsHeaders(), "Content-Type": "application/json", "mcp-session-id": mcpSessionId(request) }
      });
    } catch (err) {
      return new Response(
        JSON.stringify({
          jsonrpc: "2.0",
          id: null,
          error: { code: -32700, message: "Parse error: " + err.message }
        }),
        {
          status: 400,
          headers: { ...corsHeaders(), "Content-Type": "application/json", "mcp-session-id": mcpSessionId(request) }
        }
      );
    }
  }

  return new Response("Method Not Allowed", { status: 405, headers: corsHeaders() });
}
