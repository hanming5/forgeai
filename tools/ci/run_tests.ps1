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
$termRoot = Split-Path $Mql5Root -Parent
$logDirs = @(
    (Join-Path $Mql5Root "Logs"),
    (Join-Path $termRoot "Logs")
) | Where-Object { Test-Path -LiteralPath $_ }

New-Item -ItemType Directory -Force -Path $dst | Out-Null

$map = @(
    @{ name = "TestReplayBuffer";  ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestReplayBuffer.ex5") },
    @{ name = "TestFeedback";      ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestFeedback.ex5") },
    @{ name = "TestKernel";        ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestKernel.ex5") },
    @{ name = "TestTensor";        ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestTensor.ex5") },
    @{ name = "TestActivations";   ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestActivations.ex5") },
    @{ name = "TestKNNQLearning";   ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\TestKNNQLearning.ex5") },
    @{ name = "ArticleSnippetCheck"; ex5 = (Join-Path $Mql5Root "Include\ForgeAI\tests\ArticleSnippetCheck.ex5") },
    @{ name = "PluginFeatureDemo"; ex5 = (Join-Path $Mql5Root "Include\ForgeAI\examples\PluginFeatureDemo.ex5") }
)

Write-Host "ForgeAI CI Test Runner" -ForegroundColor Green
Write-Host "  MQL5 folder : $Mql5Root"
Write-Host "  Terminal    : $Terminal"
Write-Host "  Log Dirs    : $($logDirs -join '; ')"
Write-Host "  Scripts Dst : $dst"
Write-Host ""

$failed = 0
$passed = 0

# Helper para capturar el estado inicial de lineas en todos los archivos de log
function Get-LogSnapshot($dirs) {
    $snap = @{}
    foreach ($d in $dirs) {
        $files = Get-ChildItem -LiteralPath $d -Filter *.log -ErrorAction SilentlyContinue
        foreach ($f in $files) {
            $lines = Get-Content -LiteralPath $f.FullName -ErrorAction SilentlyContinue
            $count = 0
            if ($lines) { $count = $lines.Count }
            $snap[$f.FullName] = $count
        }
    }
    return $snap
}

foreach ($m in $map) {
    if (-not (Test-Path -LiteralPath $m.ex5)) {
        Write-Host ("MISSING ex5: " + $m.name) -ForegroundColor Red
        $failed++
        continue
    }
    Copy-Item -LiteralPath $m.ex5 -Destination (Join-Path $dst ($m.name + ".ex5")) -Force

    # Snapshot incremental de los logs antes de lanzar la ejecucion
    $initialSnap = Get-LogSnapshot $logDirs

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

        # Inspeccionar incrementalmente todos los logs despues del snapshot inicial
        foreach ($d in $logDirs) {
            $currentLogs = Get-ChildItem -LiteralPath $d -Filter *.log -ErrorAction SilentlyContinue |
                           Sort-Object LastWriteTime -Descending
            foreach ($cL in $currentLogs) {
                $startLine = 0
                if ($initialSnap.ContainsKey($cL.FullName)) {
                    $startLine = $initialSnap[$cL.FullName]
                }
                $allLines = Get-Content -LiteralPath $cL.FullName -ErrorAction SilentlyContinue
                if ($allLines -and $allLines.Count -gt $startLine) {
                    # Filtrar las lineas de Journal del terminal que corresponden a la ejecucion
                    $newLines = $allLines[$startLine..($allLines.Count - 1)]
                    $filteredJournal = $newLines | Where-Object {
                        $_ -match ("== " + $m.name + ": (PASS|FAIL) \((\d+) fallos\) ==") -or
                        $_ -match ("\b" + [regex]::Escape($m.name) + "\b") -or
                        $_ -match "^\d+\s+\d{2}:\d{2}:\d{2}\.\d{3}"
                    }
                    $newContent = $filteredJournal -join "`n"
                    if ($newContent -match ("== " + $m.name + ": (PASS|FAIL) \((\d+) fallos\) ==")) {
                        $hit = $Matches[0]
                        $verdict = $Matches[1]
                        break
                    }
                }
            }
            if ($hit) { break }
        }

        if ($hit) { break }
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
