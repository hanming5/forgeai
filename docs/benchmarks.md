# ForgeAI — Performance & Hardware Benchmark Matrix

**Version:** 0.7.0
**Harness script:** `MQL5/Scripts/ForgeAI_Audit/Bench_Inference.mq5`
**Platform:** MetaTrader 5 build 6230, x64 native build

---

## Methodology

- Latency is measured with `GetMicrosecondCount()` over **10,000 iterations** per
  architecture, after a 100-iteration warm-up pass.
- The model is built once and frozen into `CInferenceEngine` (`Freeze()`), so the
  measured path contains no dynamic allocation: it is the same call an Expert
  Advisor makes from `OnTick()`.
- `Mean latency` is `elapsed_microseconds / iterations`; throughput is the
  reciprocal. The model weights are random (the benchmark measures compute, not
  accuracy).
- Training throughput is measured on the dense MLP with a random 3-class dataset
  (2,000 samples, 20 features, 3 epochs, `batchSize = 32`, `valFraction = 0.2`).
- Every run prints the hardware it ran on, so a number can never be quoted
  without its context.

Reference hardware for the numbers below (printed by the harness itself):

```
INFO | Environment: MetaTrader 5 build 6230 | x64 | 16 CPU cores | RAM 16069 MB | OpenCL no
```

---

## Measured results (2026-12-02)

| Architecture (topology)                         | Input     | Iterations | Total time | Mean latency  | Throughput       |
| ----------------------------------------------- | --------- | ---------: | ---------: | ------------: | ---------------: |
| Dense MLP (20-64-32-3) + Softmax                | 20 features | 10,000   | 12.01 ms   | **1.201 µs**  | 832,501 preds/s  |
| LSTM (10 steps x 4 feats -> 16 -> 16 -> 3)       | 40 (10x4) | 10,000     | 108.87 ms  | **10.887 µs** | 91,851 preds/s   |
| GRU (10 steps x 4 feats -> 16 -> 16 -> 3)        | 40 (10x4) | 10,000     | 112.58 ms  | **11.258 µs** | 88,829 preds/s   |
| Conv1D (10 steps x 4 feats -> 8 filters -> 3)   | 40 (10x4) | 10,000     | 31.91 ms   | **3.191 µs**  | 313,411 preds/s  |
| LayerNorm + Self-Attention (40 -> 40 -> 3)      | 40 (10x4) | 10,000     | 22.59 ms   | **2.260 µs**  | 442,576 preds/s  |
| BiLSTM (10 steps x 4 feats -> 2x16 -> 3)        | 40 (10x4) | 10,000     | 217.76 ms  | **21.776 µs** | 45,922 preds/s   |
| BiGRU (10 steps x 4 feats -> 2x16 -> 3)         | 40 (10x4) | 10,000     | 223.68 ms  | **22.368 µs** | 44,706 preds/s   |

Training:

| Operation                                            | Workload                    | Result          |
| ---------------------------------------------------- | --------------------------- | --------------: |
| `CSequential::Fit` (Adam, dense 20-64-32-3)          | 3 epochs x 2,000 samples    | **26.7 ms**     |
| Throughput                                           |                             | 224,391 samples/s |

The bidirectional rows are new in 0.7.0 and cost almost exactly two single-direction
passes (21.78 vs 10.89 µs for LSTM), which is what the implementation does: two
independent recurrent stacks over the same input, one of them time-reversed.

Numbers vary a few percent between runs on a desktop OS; treat differences under
~5% as noise and re-run before claiming an improvement.

---

## Reading these numbers honestly

1. **A tick is not a benchmark.** `OnTick()` has a 1-second budget in the worst
   case and usually a few milliseconds; even the slowest architecture here
   (BiGRU, 22.4 µs) consumes ~0.002% of that budget. But the benchmark measures
   the *frozen inference path only* — your feature extraction, history copies and
   trading logic are not included.
2. **Recurrent layers cost ~9x the dense layer**, because the projection is
   applied once per timestep. Bidirectional variants cost ~2x their
   unidirectional counterpart. If a flattened window fits your problem, it is
   cheaper.
3. **GRU became slower in 0.6.1 on purpose.** Before the fix the reset gate was
   never applied, so the candidate projection could skip the gated input; now it
   cannot. The old 9.06 µs number was measuring a broken forward pass.
4. **No GPU.** `TERMINAL_OPENCL_SUPPORT` was `no` on this machine and ForgeAI has
   no OpenCL path; everything is CPU (see Roadmap 0.7.0).
5. **Training speed scales with model width, not with this table.** 26.7 ms for
   6,000 sample-updates on a 20-64-32-3 net is realistic for weekly/daily
   retraining inside the terminal; a 10,000-sample retrain of a small model stays
   in the sub-second range.
6. These figures are indicative, not a specification. Re-run the harness on your
   own VPS: paste the two printed lines (environment + INFO rows) into your issue
   or PR.

---

## Reproducing

1. Compile `MQL5/Scripts/ForgeAI_Audit/Bench_Inference.mq5` (0 errors, 0 warnings
   expected).
2. Drag it onto any chart (contract and timeframe are irrelevant; no tick data is
   read).
3. Read the `Experts` journal or `MQL5/Files/ForgeAI_Audit_Log.txt`.
4. The last line must read
   `AUDIT SUMMARY [Bench_Inference v0.7.0] passed=15 failed=0 warnings=0 => OK`.

The `InpIterations` input allows 1,000 (fast sanity check) to 100,000 (stable
measurement) iterations.
