param(
  [int]$Port = 4310
)

$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptDir
$runtimeDir = Join-Path $repoRoot 'runtime'
$logDir = Join-Path $runtimeDir 'logs'
$logPath = Join-Path $logDir 'ui-service.log'

New-Item -ItemType Directory -Force -Path $logDir | Out-Null
Set-Location $repoRoot

$listener = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($listener) {
  Write-Host "OpenClaw Control Center already listening on port $Port."
  exit 0
}

$nodeCommand = if (Get-Command 'node.exe' -ErrorAction SilentlyContinue) {
  'node.exe'
} elseif (Get-Command 'node' -ErrorAction SilentlyContinue) {
  'node'
} else {
  throw 'node was not found in PATH.'
}

$env:UI_MODE = 'true'
$env:UI_PORT = [string]$Port

$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
"[$stamp] starting OpenClaw Control Center on port $Port" | Out-File -FilePath $logPath -Encoding utf8 -Append

& $nodeCommand --import tsx scripts/dev-ui.ts *> $logPath
$exitCode = $LASTEXITCODE

$stopStamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
"[$stopStamp] OpenClaw Control Center exited with code $exitCode" | Out-File -FilePath $logPath -Encoding utf8 -Append
exit $exitCode
