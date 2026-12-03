# ForgeAI tests

There is **one** canonical place to run a suite: `MQL5/Scripts/ForgeAI_Audit/`.

The **source** of those suites lives in this repository under
`Scripts/ForgeAI_Audit/` (that is `Include/ForgeAI/Scripts/ForgeAI_Audit/` in an
installed terminal). MetaTrader only runs programs from `MQL5/Scripts`, so
`install.ps1` / `install.sh` copy the files there. Edit the repository copy, never
the deployed one, or the next install will overwrite your change.
Everything in this folder is either a reusable body or an isolated unit suite
that is easier to keep next to the library.

## How to run

1. Compile (from `MQL5/`):

   ```
   "C:\Program Files\MetaTrader 5\metaeditor64.exe" /compile:"Scripts\ForgeAI_Audit\Audit10_Coverage.mq5" /log
   ```

2. Drag the resulting script onto any chart. Scripts write their result to
   `MQL5/Files/ForgeAI_Audit_Log.txt` and print the same lines in the
   `Experts` journal.

3. Read the verdict line:

   ```
   AUDIT SUMMARY [<suite>] passed=N failed=M warnings=W => OK|DEFECTS
   ```

`tools/ci/run_audits.ps1` performs the compile gate and the optional execution
stage for every suite.

## Inventory

| Program | Location | Covers |
|---|---|---|
| `Audit01_Core` | Scripts/ForgeAI_Audit | stable softmax/logsumexp, activations, numeric guards, RNG, losses + gradients, optimizers, Adam bias correction |
| `Audit02_Models` | Scripts/ForgeAI_Audit | sequential model, fit/evaluate, persistence |
| `Audit03_Prod` | Scripts/ForgeAI_Audit | production end-to-end behaviour |
| `Audit04_External` | Scripts/ForgeAI_Audit | external data paths / pipeline |
| `Audit05_Recurrent` | Scripts/ForgeAI_Audit | LSTM/GRU forward, exact BPTT, persistence |
| `Audit06_ConvAndFunctional` | Scripts/ForgeAI_Audit | Conv1D/MaxPool1D and the functional `CModel` DAG |
| `Audit07_FinancialML` | Scripts/ForgeAI_Audit | purged CV, feature importance, financial metrics |
| `Audit08_v060` | Scripts/ForgeAI_Audit | LayerNorm, attention, schedulers, clipping, class weights |
| `Audit09_Bidirectional` | Scripts/ForgeAI_Audit | BiLSTM/BiGRU shapes, wiring, gradient checks |
| **`Audit10_Coverage`** | Scripts/ForgeAI_Audit | normalizers, OOS scaler, DataUtils, inference engine, replay buffer, champion/challenger, SQLite, purged CV, walk-forward, schedulers, checkpoint, metrics, plain + encrypted persistence |
| `Bench_Inference` | Scripts/ForgeAI_Audit | latency and training throughput |
| `TestKNNQLearning` | Include/ForgeAI/tests | 13 deterministic checks for the RL module |
| `TestActivations` | Include/ForgeAI/tests | native vector activation mappings |
| `TestTensor` | Include/ForgeAI/tests | legacy `CTensor` behaviour (kept while the class exists) |
| `ArticleSnippetCheck` | Include/ForgeAI/tests | compiles **and runs** every code block published in `docs/mql5_article_draft.md` against the real API. If an article snippet drifts from the library, this stops compiling — which is the point. |

## Evidence artifact

`AuditHarness.mqh::AuditEnd()` appends one line per suite to
`MQL5/Files/ForgeAI_Audit_Matrix.txt` (never truncated):

```
AUDIT SUMMARY [<suite>] passed=N failed=M warnings=W => OK|DEFECTS | build <n> x64 | <timestamp>
```

Run the whole matrix, then hand that one file to a reviewer. It is the
difference between "we have 450 checks" and "here is 450 checks, re-run them".

## Rules

- A new module ships with a suite, or it does not ship.
- No assertion may depend on `MathRand()`; seed with `ForgeAI_SetSeed()` when a
  value must be reproducible, and assert invariants (permutation, sum, bound)
  when it need not be.
- Any suite that writes a file deletes it before returning.
- A suite must report failures through the harness, not only through `Print`,
  so the CI grep keeps working.
