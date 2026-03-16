param(
  [int]$Port = 4310
)

$ErrorActionPreference = 'Stop'
$taskName = 'OpenClaw Control Center'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptDir
$logPath = Join-Path $repoRoot 'runtime\logs\ui-service.log'

$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($task) {
  $taskInfo = Get-ScheduledTaskInfo -TaskName $taskName
  Write-Host "Task: $taskName"
  Write-Host "Task state: $($task.State)"
  Write-Host "Last run time: $($taskInfo.LastRunTime)"
  Write-Host "Last task result: $($taskInfo.LastTaskResult)"
} else {
  Write-Host "Task: $taskName (not registered)"
}

try {
  $response = Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:$Port/" -TimeoutSec 3
  Write-Host "HTTP: OK ($($response.StatusCode)) -> http://127.0.0.1:$Port/"
} catch {
  Write-Host "HTTP: not responding on http://127.0.0.1:$Port/"
}

$listener = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($listener) {
  Write-Host "Listening PID: $($listener.OwningProcess)"
}

if (Test-Path $logPath) {
  Write-Host "Log: $logPath"
}
