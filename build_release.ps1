# ForgeAI Automated Release Zip Packager Script
# Usage: powershell -ExecutionPolicy Bypass -File build_release.ps1

# Version: single source of truth is ForgeAI.mqh (FORGEAI_VERSION_STRING).
$HeaderPath = Join-Path $PSScriptRoot "ForgeAI.mqh"
$Version = ""
if (Test-Path -LiteralPath $HeaderPath) {
    $m = Select-String -LiteralPath $HeaderPath -Pattern '#define\s+FORGEAI_VERSION_STRING\s+"([^"]+)"'
    if ($m) { $Version = "v" + $m.Matches[0].Groups[1].Value }
}
if ([string]::IsNullOrWhiteSpace($Version)) {
    throw "No se pudo leer FORGEAI_VERSION_STRING de $HeaderPath. Abortando el empaquetado."
}
$BuildDir = Join-Path ([System.IO.Path]::GetTempPath()) "ForgeAI_build_release_tmp"
$ZipName = "ForgeAI-$Version.zip"
$ZipPath = Join-Path $PSScriptRoot $ZipName

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Building ForgeAI Release Package: $Version" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# Cleanup old build directory and zip
if (Test-Path $BuildDir) { Remove-Item -Recurse -Force $BuildDir }
if (Test-Path $ZipPath) { Remove-Item -Force $ZipPath }

# Create temporary structure
New-Item -ItemType Directory -Path (Join-Path $BuildDir "Include/ForgeAI") | Out-Null
New-Item -ItemType Directory -Path (Join-Path $BuildDir "Scripts") | Out-Null
New-Item -ItemType Directory -Path (Join-Path $BuildDir "docs") | Out-Null

# Copy Include/ForgeAI headers preserving directory structure
Write-Host "[1/4] Copying framework headers..." -ForegroundColor Yellow
$TargetIncludeDir = Join-Path $BuildDir "Include/ForgeAI"
Get-ChildItem -Path $PSScriptRoot -Recurse -Filter "*.mqh" | ForEach-Object {
    $RelPath = $_.FullName.Substring($PSScriptRoot.Length).TrimStart("\", "/")
    if ($RelPath -notlike "website*" -and $RelPath -notlike "build_release_tmp*" -and $RelPath -notlike "Scripts*") {
        $DestFile = Join-Path $TargetIncludeDir $RelPath
        $DestFolder = Split-Path -Path $DestFile -Parent
        if (-not (Test-Path $DestFolder)) {
            New-Item -ItemType Directory -Path $DestFolder -Force | Out-Null
        }
        Copy-Item -Path $_.FullName -Destination $DestFile -Force
    }
}

# Copy Documentation
Write-Host "[2/4] Copying documentation & license..." -ForegroundColor Yellow
Copy-Item (Join-Path $PSScriptRoot "README.md") (Join-Path $BuildDir "docs") -ErrorAction SilentlyContinue
Copy-Item (Join-Path $PSScriptRoot "CHANGELOG.md") (Join-Path $BuildDir "docs") -ErrorAction SilentlyContinue
Copy-Item (Join-Path $PSScriptRoot "LICENSE") (Join-Path $BuildDir "docs") -ErrorAction SilentlyContinue
Copy-Item (Join-Path $PSScriptRoot "FEATURE_STATUS.md") (Join-Path $BuildDir "docs") -ErrorAction SilentlyContinue

# Copy Audit Scripts
Write-Host "[3/4] Copying audit test suite..." -ForegroundColor Yellow
# The canonical audit sources ship inside the repository. Older checkouts kept
# them only in the terminal (MQL5/Scripts), so keep that as a fallback.
$AuditSource = Join-Path $PSScriptRoot "Scripts/ForgeAI_Audit"
if (-not (Test-Path $AuditSource)) { $AuditSource = Join-Path $PSScriptRoot "../../Scripts/ForgeAI_Audit" }
if (Test-Path $AuditSource) {
    Copy-Item -Recurse -Path $AuditSource -Destination (Join-Path $BuildDir "Scripts")
}

# Compress into Release Zip
Write-Host "[4/4] Creating $ZipName archive..." -ForegroundColor Yellow
Compress-Archive -Path "$BuildDir/*" -DestinationPath $ZipPath -Force

# Cleanup temp
Remove-Item -Recurse -Force $BuildDir

Write-Host "==========================================================" -ForegroundColor Green
Write-Host " BUILD SUCCESSFUL! Archive created at:" -ForegroundColor Green
Write-Host " $ZipPath" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Green
