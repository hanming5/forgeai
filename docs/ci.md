# ForgeAI CI — compile gate and audit runner

ForgeAI ships nine numerical suites and no DLLs, but "it compiles on my machine" is
not evidence. This directory contains the runner that turns compilation and suite
results into a pass/fail gate.

| File | Purpose |
|---|---|
| `run_audits.ps1` | Compiles every ForgeAI program with `metaeditor64.exe` and, optionally, runs each audit suite through a terminal startup config. Writes `artifacts/ci/summary.json`. |
| `../../.github/workflows/forgeai-ci.yml` | GitHub Actions workflow: static checks on Ubuntu, MetaEditor compile gate on a Windows runner when `METAEDITOR_PATH` is configured. |

## Stage 1 — compile gate (always available)

`metaeditor64.exe /compile` is a headless compiler. The gate fails unless **every**
program reports `0 errors, 0 warnings`:

```powershell
powershell -ExecutionPolicy Bypass -File tools\ci\run_audits.ps1 -SkipRun
```

Targets discovered automatically:

- `MQL5\Scripts\ForgeAI_Audit\*.mq5` (the nine suites)
- `tests\*.mq5` (`TestTensor`, `TestActivations`, `Bench_Inference`)
- `examples\*.mq5`

Options:

| Option | Default | Meaning |
|---|---|---|
| `-MetaEditor <path>` | auto-detect in `Program Files` | compiler binary |
| `-Mql5Root <path>` | four levels above `tools\ci` | folder that contains `Scripts\` and `Files\` |
| `-ArtifactsDir <path>` | `artifacts\ci` | where compiler logs and `summary.json` go |
| `-SkipCompile` | off | skip stage 1 |
| `-SkipRun` | off | skip stage 2 |

Exit code is `0` only when nothing failed, so the same command works as a CI step or
a pre-release check.

## Stage 2 — run the suites (optional)

Scripts cannot be executed from the command line, so the runner drives them through a
terminal startup config (`[StartUp] Script=...`), waits for the harness summary line in
`MQL5\Files\ForgeAI_Audit_Log.txt`, then kills the terminal instance **it started**.

```powershell
powershell -ExecutionPolicy Bypass -File tools\ci\run_audits.ps1 `
    -Terminal "C:\MetaTrader 5\terminal64.exe" -Symbol GOLD -Period M5 -TimeoutSec 600
```

Requirements and limitations:

- **Close MetaTrader 5 first.** The terminal is a single-instance application; if one is
  already running, `/config:` is delivered to that instance and the process started by the
  runner exits immediately. The runner detects this and reports `BLOCKED` instead of
  pretending the suite ran.
- The runner force-stops the process it spawned after the summary appears. Use a
  dedicated or portable installation, not the terminal you trade with.
- Stage 2 needs a symbol with history available (`-Symbol`). The audit scripts are
  non-trading, but they do need the terminal to be logged in to load.
- Logs land in `artifacts\ci\logs\<Suite>.txt`; stage 2 is not part of the GitHub
  workflow because hosted runners have no MT5 installation and no broker login.

## GitHub Actions

```yaml
- name: Compile gate
  shell: powershell
  run: ./tools/ci/run_audits.ps1 -MetaEditor "${{ vars.METAEDITOR_PATH }}" -Mql5Root "${{ github.workspace }}" -SkipRun
```

Set the repository variable `METAEDITOR_PATH` (Settings → Secrets and variables →
Actions → Variables) or use a self-hosted Windows runner that already has MetaTrader 5
installed. Without it the `compile-gate` job is skipped, and only the static job
(Python syntax + `schemas/fss_schema.json` + required docs) runs.

Status badge:

```
![ForgeAI CI](https://github.com/ikhode/forgeai/actions/workflows/forgeai-ci.yml/badge.svg)
```

## Adding a suite

1. Create `MQL5\Scripts\ForgeAI_Audit\AuditNN_<Name>.mq5` using `AuditHarness.mqh`.
2. Make sure it compiles with 0 errors / 0 warnings.
3. Nothing else: the runner picks up `Audit*.mq5` automatically and the workflow gates it.
