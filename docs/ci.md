# ForgeAI CI — compile gate, unit test runner and audit runner

ForgeAI ships nine numerical suites, unit tests, and no DLLs. This directory contains
the runners that turn compilation, unit test execution, and suite results into a pass/fail gate.

| File | Purpose |
|---|---|
| `run_audits.ps1` | Compiles every ForgeAI program with `metaeditor64.exe` and, optionally, runs each audit suite through a terminal startup config. Writes `artifacts/ci/summary.json`. |
| `run_tests.ps1` | Executes unit tests and examples in MT5 terminal, verifying output incrementally from journal logs to avoid reading historical results from previous runs. |
| `check_version.py` | Compares the version declared in `ForgeAI.mqh` against the README badge, the newest CHANGELOG heading, `SECURITY.md` and the MCP server constant. Exits non-zero on drift. |
| `../../.github/workflows/forgeai-ci.yml` | GitHub Actions workflow: static checks on Ubuntu, MetaEditor compile gate (`compile-gate`), and execution gate (`test-gate`) when MT5 runtime environment is configured. |

## Stage 0 — version gate

Documentation that lies is a defect, so the runner starts by checking that the
version is declared in exactly one place. `ForgeAI.mqh`
(`FORGEAI_VERSION_MAJOR/MINOR/PATCH` and `FORGEAI_VERSION_STRING`) is the source of
truth; the README badge, the newest `CHANGELOG.md` heading, `SECURITY.md` and
`FORGEAI_FRAMEWORK_VERSION` in the MCP server are copies:

```powershell
python tools\ci\check_version.py            # 0 = coherent, 1 = drift, 2 = bad header
```

The stage is skipped with a warning when no `python` is available, so the compile
gate still works on a machine without Python.

## Stage 1 — compile gate (always available)

`metaeditor64.exe /compile` is a headless compiler. The gate fails unless **every**
program reports `0 errors, 0 warnings`:

```powershell
powershell -ExecutionPolicy Bypass -File tools\ci\run_audits.ps1 -SkipRun
```

Targets discovered automatically:

- `MQL5\Scripts\ForgeAI_Audit\*.mq5` (the nine suites)
- `tests\*.mq5` (`TestTensor`, `TestActivations`, `Bench_Inference`, `TestKernel`, `TestReplayBuffer`, `TestFeedback`, etc.)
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

## Stage 2 — unit tests and suite execution

Unit test runner (`run_tests.ps1`) runs each compiled test executable in terminal and parses journal logs **incrementally** starting from the exact line position when the test started. This prevents false positives from stale journal logs created earlier in the day.

```powershell
powershell -ExecutionPolicy Bypass -File tools\ci\run_tests.ps1 `
    -Terminal "C:\MetaTrader 5\terminal64.exe" -Symbol GOLD -Period M5 -TimeoutSec 120
```

To run audit suites:

```powershell
powershell -ExecutionPolicy Bypass -File tools\ci\run_audits.ps1 `
    -Terminal "C:\MetaTrader 5\terminal64.exe" -Symbol GOLD -Period M5 -TimeoutSec 600
```

Requirements and limitations:

- **Close MetaTrader 5 first.** The terminal is a single-instance application; if one is
  already running, `/config:` is delivered to that instance and the process started by the
  runner exits immediately.
- The runner force-stops the process it spawned after the summary appears.
- Stage 2 needs a symbol with history available (`-Symbol`).
- Logs land in `artifacts\ci\logs\<Suite>.txt`.

## GitHub Actions

```yaml
- name: Compile gate
  shell: powershell
  run: ./tools/ci/run_audits.ps1 -MetaEditor "${{ vars.METAEDITOR_PATH }}" -Mql5Root "${{ github.workspace }}" -SkipRun

- name: Execution gate
  shell: powershell
  run: ./tools/ci/run_tests.ps1 -Terminal "${{ vars.TERMINAL_PATH }}" -Mql5Root "${{ github.workspace }}"
```

Set repository variables `METAEDITOR_PATH` and `TERMINAL_PATH` (Settings → Secrets and variables → Actions → Variables) or use a self-hosted Windows runner with MetaTrader 5 installed.

Status badge:

```
![ForgeAI CI](https://github.com/ikhode/forgeai/actions/workflows/forgeai-ci.yml/badge.svg)
```
