# ForgeAI — Performance & Hardware Benchmark Matrix

**Version:** 0.7.0 numerics (unchanged in 0.8.0: same layers, same kernels)
**Harness script:** `MQL5/Scripts/ForgeAI_Audit/Bench_Inference.mq5`
**Platform:** MetaTrader 5 build 6230, x64 native build

---

## Methodology

- Latency is measured with `GetMicrosecondCount()` over **10,000 iterations** per
  architecture, after a 100-iteration warm-up pass.
- The model is built once and frozen into `CInferenceEngine` (`Freeze()`), so the
  measured path carries no gradient bookkeeping and no dropout: it is the same
  call an Expert Advisor makes from `OnTick()`. Note that "frozen" is not the same
  as "provably allocation-free" — the layer forwards may still resize their own
  scratch vectors. What is measured is the real call, not a theoretical one.
- `Mean latency` is `elapsed_microseconds / iterations`; throughput is the
  reciprocal. The model weights are random (the benchmark measures compute, not
  accuracy).
- Training throughput is measured on the dense MLP with a random 3-class dataset
  (2,000 samples, 20 features, 3 epochs, `batchSize = 32`, `valFraction = 0.2`).
- Every run prints the hardware it ran on, so a number can never be quoted
  without its context.

Reference hardware (printed by the harness itself, identical in all three runs):

```
INFO | Environment: MetaTrader 5 build 6230 | x64 | 16 CPU cores | RAM 16069 MB | OpenCL no
```

---

## Why this page publishes a range and not a single number

The first version of this document quoted one run and claimed that differences
under ~5% were noise. That claim was wrong, and re-measuring on the same machine
proved it: three consecutive runs of the same binary spread by **20–32%**, not 5%.

A desktop Windows host is not a measurement instrument. Background processes,
CPU frequency scaling, thermal state and the terminal's own activity all move the
number. Publishing the best observed value and calling it "the" latency is how
benchmark tables become marketing.

So the table below reports **three independent runs** of the same compiled
harness on the same machine, and every figure is given as a min–max range.

| Run | Date (local) | Notes |
| --- | --- | --- |
| A | 2026-12-02 01:xx | original recorded run (v0.7.0 release notes) |
| B | 2026-12-03 16:32 | first re-run during the publication audit |
| C | 2026-12-03 16:33 | immediate second re-run, same session |

---

## Frozen inference latency — 10,000 calls per architecture

| Architecture (topology) | Input | Run A | Run B | Run C | Range (µs) | Spread |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Dense MLP (20-64-32-3) + Softmax | 20 features | 1.201 | 1.582 | 1.301 | **1.20 – 1.58** | 32% |
| LayerNorm + Self-Attention (40 → 40 → 3) | 40 (10×4) | 2.260 | 2.732 | 2.764 | **2.26 – 2.76** | 22% |
| Conv1D (10 steps × 4 feats → 8 filters → 3) | 40 (10×4) | 3.191 | 3.615 | 4.081 | **3.19 – 4.08** | 28% |
| LSTM (10 steps × 4 feats → 16 → 16 → 3) | 40 (10×4) | 10.887 | 14.163 | 12.046 | **10.89 – 14.16** | 30% |
| GRU (10 steps × 4 feats → 16 → 16 → 3) | 40 (10×4) | 11.258 | 13.343 | 13.537 | **11.26 – 13.54** | 20% |
| BiLSTM (10 steps × 4 feats → 2×16 → 3) | 40 (10×4) | 21.776 | 24.656 | 25.295 | **21.78 – 25.30** | 16% |
| BiGRU (10 steps × 4 feats → 2×16 → 3) | 40 (10×4) | 22.368 | 27.209 | 26.851 | **22.37 – 27.21** | 22% |

Throughput, for the same three runs (predictions per second):

| Architecture | Run A | Run B | Run C | Range |
| --- | ---: | ---: | ---: | ---: |
| Dense MLP | 832,501 | 632,231 | 768,699 | 632k – 833k |
| LayerNorm + Attention | 442,576 | 366,005 | 361,742 | 362k – 443k |
| Conv1D | 313,411 | 276,648 | 245,032 | 245k – 313k |
| LSTM | 91,851 | 70,608 | 83,018 | 70.6k – 91.9k |
| GRU | 88,829 | 74,947 | 73,872 | 73.9k – 88.8k |
| BiLSTM | 45,922 | 40,557 | 39,534 | 39.5k – 45.9k |
| BiGRU | 44,706 | 36,752 | 37,242 | 36.8k – 44.7k |

## Training throughput

| Run | Operation | Workload | Time | Throughput |
| --- | --- | --- | ---: | ---: |
| A | `CSequential::Fit` (Adam, dense 20-64-32-3) | 3 epochs × 2,000 samples | 26.7 ms | 224,391 samples/s |
| B | same | same | 35.6 ms | 168,435 samples/s |
| C | same | same | 42.7 ms | 140,367 samples/s |

**Range: 27 – 43 ms for 6,000 sample-updates.** That is the honest envelope for
weekly or daily retraining inside the terminal on this class of machine.

---

## Reading these numbers honestly

1. **Quote the range, never the minimum.** The best of three runs is not the
   latency you will get. If a figure is used in a comparison, it must carry the
   hardware line and the spread.
2. **A tick is not a benchmark.** `OnTick()` usually has a few milliseconds of
   budget; even the slowest architecture here (BiGRU, ≤ 27.2 µs) consumes a
   fraction of a percent of it. But the harness measures the *frozen inference
   path only* — feature extraction, history copies and trading logic are not
   included.
3. **Recurrent layers cost roughly 8–10× the dense layer**, because the
   projection is applied once per timestep. Bidirectional variants cost ~2× their
   unidirectional counterpart. If a flattened window fits your problem, it is
   cheaper.
4. **GRU became slower in 0.6.1 on purpose.** Before the fix the reset gate was
   never applied, so the candidate projection could skip the gated input; now it
   cannot. The old 9.06 µs number was measuring a broken forward pass.
5. **No GPU.** `TERMINAL_OPENCL_SUPPORT` was `no` on this machine and ForgeAI has
   no OpenCL path; everything is CPU.
6. **These figures are not a specification.** Re-run the harness on your own VPS
   and paste the two printed lines (environment + INFO rows) into your issue or
   PR. A benchmark you cannot reproduce on your own hardware is not a benchmark.

---

## Reproducing

1. Compile `MQL5/Scripts/ForgeAI_Audit/Bench_Inference.mq5` (0 errors, 0 warnings
   expected).
2. Drag it onto any chart (contract and timeframe are irrelevant; no tick data is
   read).
3. Read the `Experts` journal or `MQL5/Files/ForgeAI_Audit_Log.txt`.
4. The last line must read
   `AUDIT SUMMARY [Bench_Inference v0.7.0] passed=15 failed=0 warnings=0 => OK`.
5. Run it at least three times and compare. If your spread is much smaller than
   the one published here, say so — that is a useful data point about your host.

The `InpIterations` input allows 1,000 (fast sanity check) to 100,000 (stable
measurement) iterations.
