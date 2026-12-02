# ForgeAI Security Policy & Safeguards

**Version:** 0.6.0  
**Framework:** ForgeAI Native Machine Learning Infrastructure for MQL5  
**Maintainers:** ForgeAI Open Source Project

---

## 🛡️ Reporting a Vulnerability

The ForgeAI team takes security, model integrity, and memory safety seriously. If you discover a security vulnerability, bug, or memory overflow issue inside ForgeAI, please follow responsible disclosure practices:

1. **Do NOT open a public GitHub issue for zero-day vulnerabilities.**
2. Email security vulnerability details directly to the core maintainers at `security@forgeai.org` or open a private advisory on GitHub.
3. Include:
   - Affected module or layer (`SecureIO`, `CTensor`, `CInferenceEngine`, etc.)
   - MetaTrader 5 terminal build version
   - Minimal reproducible MQL5 code snippet
   - Expected vs observed behavior

We aim to acknowledge receipt within 48 hours and release a patch release within 14 days.

---

## 🔐 Model Persistence & Security Architecture (`SecureIO`)

ForgeAI v0.6.0 includes authenticated and encrypted binary model serialization (`SecureIO.mqh`):

1. **AES-256 Payload Encryption**: Encrypts layer weight matrices and architecture configurations to prevent strategy decompilation or parameter tampering.
2. **HMAC Integrity Authentication**: Validates binary model checksums before loading weights into memory. Corrupt or modified files are automatically rejected without executing invalid memory writes.
3. **Architecture Match Verification**: Verifies that binary weight matrices match the memory layout of the initialized model before applying weights.

---

## 🔒 Memory Safety & Runtime Guards

- **Defensive Index Bounds**: All tensor operations in `CTensor` sanitize index queries and return `0.0` or safe clamped values on out-of-bounds queries.
- **NaN / Inf Sanitization**: Activation functions and loss calculations clamp extreme numerical inputs to prevent gradient explosions or `NaN` propagation across layers.
- **Zero Allocation Hot-Path**: `CInferenceEngine` freezes model graphs into pre-allocated memory buffers, eliminating heap allocations during `OnTick()` execution.
