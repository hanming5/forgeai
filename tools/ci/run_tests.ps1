# ForgeAI CI Test Runner - Run unit tests & examples in MT5 terminal and verify logs incrementally.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File tools\ci\run_tests.ps1
#   powershell -ExecutionPolicy Bypass -File tools\ci\run_tests.ps1 -Terminal "C:\MT5\terminal64.exe"

[CmdletBinding()]
param(
    [string]$Terminal = "",
    [string]$Mql5Root = "",
    [string]$Symbol = "GOLD",
    [string]$Period = "M5",
    [int]$TimeoutSec = 120
)

$ErrorActionPreference = "Continue"

if ($Mql5Root -eq "") {
    $Mql5Root = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..\..")).Path
}

if ($Terminal -eq "") {
    $candidates = @(
        "$env:ProgramFiles\MetaTrader 5\terminal64.exe",
        "${env:ProgramFiles(x86)}\MetaTrader 5\terminal64.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { $Terminal = (Resolve-Path $c).Path; break }
    }
}

if (-not (Test-Path $Terminal)) {
    Write-Host "ERROR: Terminal no encontrado en '$Terminal'. Especifica -Terminal." -ForegroundColor Red
    exit 1
}

$dst  = Join-Path $Mql5Root "Scripts\ForgeAI_Tests"
$logs = Join-Path $Mql5Root "Logs"
New-Item -ItemType Directory -Force -Path $dst | Out-Null

$map = @(
    @{ name = "TestReplayBuffer";  ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestReplayBuffer.ex5") },
    @{ name = "TestFeedback";      ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestFeedback.ex5") },
    @{ name = "TestKernel";        ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestKernel.ex5") },
    @{ name = "TestTensor";        ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestTensor.ex5") },
    @{ name = "TestActivations";   ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestActivations.ex5") },
    @{ name = "PluginFeatureDemo"; ex5 = (Join-Path $Mql5Root "Include\ForgeAI\examples\PluginFeatureDemo.ex5") }
)

Write-Host "ForgeAI CI Test Runner" -ForegroundColor Green
Write-Host "  MQL5 folder : $Mql5Root"
Write-Host "  Terminal    : $Terminal"
Write-Host "  Scripts Dst : $dst"
Write-Host ""

$failed = 0
$passed = 0

foreach ($m in $map) {
    if (-not (Test-Path -LiteralPath $m.ex5)) {
        Write-Host ("MISSING ex5: " + $m.name) -ForegroundColor Red
        $failed++
        continue
    }
    Copy-Item -LiteralPath $m.ex5 -Destination (Join-Path $dst ($m.name + ".ex5")) -Force

    # Registrar el recuento inicial de lineas en el journal mas reciente para lectura incremental
    $latestLog = Get-ChildItem -LiteralPath $logs -Filter *.log -ErrorAction SilentlyContinue |
                 Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $startLineCount = 0
    if ($latestLog) {
        $initialLines = Get-Content -LiteralPath $latestLog.FullName -ErrorAction SilentlyContinue
        if ($initialLines) { $startLineCount = $initialLines.Count }
    }

    $ini = Join-Path $Mql5Root ("Files\Temp\ci_test_" + $m.name + ".ini")
    $iniDir = Split-Path $ini -Parent
    if (-not (Test-Path $iniDir)) { New-Item -ItemType Directory -Force -Path $iniDir | Out-Null }

    $body = "[Common]`r`nLogin=`r`n[StartUp]`r`nSymbol=$Symbol`r`nPeriod=$Period`r`nScript=ForgeAI_Tests\" + $m.name + "`r`n"
    Set-Content -LiteralPath $ini -Value $body -Encoding ASCII

    $proc = Start-Process -FilePath $Terminal -PassThru -ArgumentList @("/config:$ini")
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    $hit = $null
    $verdict = $null

    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 1000
        $currentLog = Get-ChildItem -LiteralPath $logs -Filter *.log -ErrorAction SilentlyContinue |
                     Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($currentLog) {
            $allLines = Get-Content -LiteralPath $currentLog.FullName -ErrorAction SilentlyContinue
            if ($allLines -and $allLines.Count -gt 0) {
                # Si es un nuevo archivo de log creado hoy, leer desde linea 0; si es el mismo, leer desde $startLineCount
                $offset = 0
                if ($latestLog -and $currentLog.FullName -eq $latestLog.FullName) {
                    $offset = $startLineCount
                }
                if ($allLines.Count -gt $offset) {
                    $newContent = ($allLines[$offset..($allLines.Count - 1)]) -join "`n"
                    if ($newContent -match ("== " + $m.name + ": (PASS|FAIL) \((\d+) fallos\) ==")) {
                        $hit = $Matches[0]
                        $verdict = $Matches[1]
                        break
                    }
                }
            }
        }
        if ($proc.HasExited) { Start-Sleep -Seconds 1; break }
    }

    if (-not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
    Remove-Item -LiteralPath $ini -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1

    if ($hit -and $verdict -eq "PASS") {
        Write-Host ($m.name + " -> " + $hit) -ForegroundColor Green
        $passed++
    } elseif ($hit -and $verdict -eq "FAIL") {
        Write-Host ($m.name + " -> " + $hit) -ForegroundColor Red
        $failed++
    } else {
        Write-Host ($m.name + " -> TIMEOUT / NO RESULT") -ForegroundColor Red
        $failed++
    }
}

Write-Host ""
Write-Host "== TEST SUMMARY ==" -ForegroundColor Cyan
Write-Host "  Passed : $passed"
Write-Host "  Failed : $failed"

if ($failed -gt 0) {
    Write-Host "RESULT: FAIL" -ForegroundColor Red
    exit 1
}
Write-Host "RESULT: PASS" -ForegroundColor Green
exit 0
