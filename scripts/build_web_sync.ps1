$ErrorActionPreference = 'Stop'
$mobileRoot = Split-Path -Parent $PSScriptRoot
$workspaceRoot = Split-Path -Parent $mobileRoot
$targetDir = Join-Path $workspaceRoot "backend\public\m"

Push-Location $mobileRoot
try {
  $gitSha = (git rev-parse --short HEAD 2>$null)
  if (-not $gitSha) { $gitSha = "local" }
  $buildId = (Get-Date).ToUniversalTime().ToString("yyyyMMdd-HHmmss") + "-" + $gitSha.Trim()
  $builtAt = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")

  Write-Host "Building Flutter Mobile PWA (/m/) [build: $buildId]..." -ForegroundColor Cyan
  flutter build web --base-href "/m/" --pwa-strategy=none --release
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

  if (Test-Path $targetDir) {
    Remove-Item -Recurse -Force $targetDir
  }
  New-Item -ItemType Directory -Force $targetDir | Out-Null
  Copy-Item -Recurse -Force (Join-Path $mobileRoot "build\web\*") $targetDir

  # 1. Stamp version.json with unique build_id
  $versionPath = Join-Path $targetDir "version.json"
  $versionObj = [ordered]@{
    app_name     = "bawabet_mobile"
    version      = "1.0.0"
    build_number = $buildId
    build_id     = $buildId
    built_at     = $builtAt
    package_name = "bawabet_mobile"
  }
  $versionObj | ConvertTo-Json | Set-Content -Path $versionPath -Encoding UTF8

  # 2. Stamp __BAWABET_BUILD_ID__ inside sw.js (our custom Cache-First Service Worker)
  $swPath = Join-Path $targetDir "sw.js"
  if (Test-Path $swPath) {
    $sw = Get-Content -Path $swPath -Raw -Encoding UTF8
    $sw = $sw.Replace("__BAWABET_BUILD_ID__", $buildId)
    Set-Content -Path $swPath -Value $sw -Encoding UTF8
  }

  # 3. Stamp __BAWABET_BUILD_ID__ inside index.html & cache-bust flutter_bootstrap.js
  $indexPath = Join-Path $targetDir "index.html"
  if (Test-Path $indexPath) {
    $html = Get-Content -Path $indexPath -Raw -Encoding UTF8
    $html = $html.Replace("__BAWABET_BUILD_ID__", $buildId)
    $html = $html.Replace('src="flutter_bootstrap.js"', "src=`"flutter_bootstrap.js?v=$buildId`"")
    Set-Content -Path $indexPath -Value $html -Encoding UTF8
  }

  # 4. Cache-bust main.dart.js inside flutter_bootstrap.js
  $bootstrapPath = Join-Path $targetDir "flutter_bootstrap.js"
  if (Test-Path $bootstrapPath) {
    $bs = Get-Content -Path $bootstrapPath -Raw -Encoding UTF8
    $bs = $bs.Replace('"main.dart.js"', "`"main.dart.js?v=$buildId`"")
    Set-Content -Path $bootstrapPath -Value $bs -Encoding UTF8
  }

  Write-Host "Synced Flutter Mobile PWA -> $targetDir (build_id: $buildId)" -ForegroundColor Green
} finally {
  Pop-Location
}
