$ErrorActionPreference = 'Stop'
$mobileRoot = Split-Path -Parent $PSScriptRoot
$workspaceRoot = Split-Path -Parent $mobileRoot
$targetDir = Join-Path $workspaceRoot "backend\public\m"

Push-Location $mobileRoot
try {
  Write-Host "Building Flutter Mobile PWA (/m/)..." -ForegroundColor Cyan
  flutter build web --base-href "/m/" --release
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

  if (Test-Path $targetDir) {
    Remove-Item -Recurse -Force $targetDir
  }
  New-Item -ItemType Directory -Force $targetDir | Out-Null
  Copy-Item -Recurse -Force (Join-Path $mobileRoot "build\web\*") $targetDir
  Write-Host "Synced Flutter Mobile PWA -> $targetDir" -ForegroundColor Green
} finally {
  Pop-Location
}
