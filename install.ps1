# ForgeAI One-Line Installer & Auto-Updater Script for MetaTrader 5
# Usage in PowerShell / CMD:
#   irm https://raw.githubusercontent.com/ikhode/forgeai/main/install.ps1 | iex

$ErrorActionPreference = "Stop"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "         ForgeAI Framework Installer for MT5              " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# 1. Locate MT5 Terminal Data Folder
$TerminalBase = "$env:APPDATA\MetaQuotes\Terminal"
if (-not (Test-Path $TerminalBase)) {
    Write-Host "[!] MetaTrader 5 Terminal data folder not found at: $TerminalBase" -ForegroundColor Red
    exit 1
}

$Terminals = Get-ChildItem -Path $TerminalBase -Directory | Where-Object { Test-Path (Join-Path $_.FullName "MQL5") }

if ($Terminals.Count -eq 0) {
    Write-Host "[!] No MQL5 installations found inside $TerminalBase" -ForegroundColor Red
    exit 1
}

Write-Host "[+] Detected $($Terminals.Count) MetaTrader 5 MQL5 environment(s):" -ForegroundColor Yellow
foreach ($t in $Terminals) {
    Write-Host "    -> $($t.FullName)\MQL5" -ForegroundColor Gray
}

# 2. Download latest framework zip from GitHub
$TempZip = Join-Path $env:TEMP "forgeai_latest.zip"
$TempExtract = Join-Path $env:TEMP "forgeai_extract"

if (Test-Path $TempExtract) { Remove-Item -Recurse -Force $TempExtract }
if (Test-Path $TempZip) { Remove-Item -Force $TempZip }

Write-Host "`n[+] Downloading latest ForgeAI framework from GitHub..." -ForegroundColor Yellow
$RepoZipUrl = "https://github.com/ikhode/forgeai/archive/refs/heads/main.zip"
$ProgressPreference = 'SilentlyContinue'
Invoke-WebRequest -Uri $RepoZipUrl -OutFile $TempZip -UseBasicParsing

Write-Host "[+] Extracting archive..." -ForegroundColor Yellow
Expand-Archive -Path $TempZip -DestinationPath $TempExtract -Force

$SourceDir = Join-Path $TempExtract "forgeai-main"

# 3. Install into each MQL5 directory
foreach ($t in $Terminals) {
    $Mql5Dir = Join-Path $t.FullName "MQL5"
    $TargetInclude = Join-Path $Mql5Dir "Include\ForgeAI"

    Write-Host "`n[+] Installing/Updating ForgeAI in: $TargetInclude" -ForegroundColor Cyan

    if (-not (Test-Path $TargetInclude)) {
        New-Item -ItemType Directory -Path $TargetInclude -Force | Out-Null
    }

    Copy-Item -Recurse -Force -Path "$SourceDir\*" -Destination $TargetInclude
}

# Cleanup temp files
Remove-Item -Recurse -Force $TempExtract -ErrorAction SilentlyContinue
Remove-Item -Force $TempZip -ErrorAction SilentlyContinue

Write-Host "`n==========================================================" -ForegroundColor Green
Write-Host "   SUCCESS! ForgeAI installed/updated successfully!        " -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "`nTo use ForgeAI in your Expert Advisor or Indicator:" -ForegroundColor White
Write-Host "   #include <ForgeAI/ForgeAI.mqh>" -ForegroundColor Yellow
Write-Host "`nTo update at any time in the future, run:" -ForegroundColor White
Write-Host "   irm https://raw.githubusercontent.com/ikhode/forgeai/main/install.ps1 | iex`n" -ForegroundColor Cyan
