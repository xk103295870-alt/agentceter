param(
  [int]$Port = 4310,
  [int]$WaitSeconds = 15,
  [switch]$ForceRestart
)

$ErrorActionPreference = 'Stop'
$taskName = 'OpenClaw Control Center'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptDir
$runtimeDir = Join-Path $repoRoot 'runtime'
$logDir = Join-Path $runtimeDir 'logs'
$stdoutLog = Join-Path $logDir 'ui-service.stdout.log'
$stderrLog = Join-Path $logDir 'ui-service.stderr.log'

if ($ForceRestart) {
  & (Join-Path $scriptDir 'control-center-stop.ps1') -Port $Port | Out-Host
}

$existing = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($existing) {
  Write-Host "OpenClaw Control Center is already listening on http://127.0.0.1:$Port"
  exit 0
}

$nodeCommand = if (Get-Command 'node.exe' -ErrorAction SilentlyContinue) {
  (Get-Command 'node.exe').Source
} elseif (Get-Command 'node' -ErrorAction SilentlyContinue) {
  (Get-Command 'node').Source
} else {
  throw 'node was not found in PATH.'
}

New-Item -ItemType Directory -Force -Path $logDir | Out-Null
Start-Process -FilePath $nodeCommand -ArgumentList @('--import', 'tsx', 'scripts/dev-ui.ts') -WorkingDirectory $repoRoot -WindowStyle Hidden -RedirectStandardOutput $stdoutLog -RedirectStandardError $stderrLog | Out-Null
Write-Host 'Started background process directly.'

$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($task) {
  Write-Host "Auto-start task registered: $taskName"
}

$deadline = (Get-Date).AddSeconds($WaitSeconds)
while ((Get-Date) -lt $deadline) {
  try {
    $response = Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:$Port/" -TimeoutSec 3
    if ($response.StatusCode -eq 200) {
      Write-Host "OpenClaw Control Center is ready at http://127.0.0.1:$Port"
      exit 0
    }
  } catch {
    Start-Sleep -Milliseconds 800
  }
}

Write-Host "stdout log: $stdoutLog"
Write-Host "stderr log: $stderrLog"
throw "OpenClaw Control Center did not become ready on http://127.0.0.1:$Port within $WaitSeconds seconds."
