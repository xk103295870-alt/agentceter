param(
  [int]$Port = 4310
)

$ErrorActionPreference = 'Stop'
$taskName = 'OpenClaw Control Center'

$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($task) {
  try {
    Stop-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue | Out-Null
  } catch {
    # ignore and fall back to schtasks/end below if needed
  }
  try {
    schtasks /End /TN $taskName | Out-Null
  } catch {
    # ignore task end failures
  }
}

$killed = @()
$listener = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($listener) {
  Stop-Process -Id $listener.OwningProcess -Force -ErrorAction SilentlyContinue
  $killed += $listener.OwningProcess
}

Get-CimInstance Win32_Process |
  Where-Object {
    ($_.CommandLine -like '*openclaw-control-center*' -and $_.CommandLine -like '*control-center-run.ps1*') -or
    ($_.CommandLine -like '*openclaw-control-center*' -and $_.CommandLine -like '*src/index.ts*')
  } |
  ForEach-Object {
    try {
      Stop-Process -Id $_.ProcessId -Force -ErrorAction Stop
      $killed += $_.ProcessId
    } catch {
      # ignore per-process failures
    }
  }

$uniqueKilled = $killed | Sort-Object -Unique
if ($uniqueKilled.Count -gt 0) {
  Write-Host ("Stopped process id(s): {0}" -f ($uniqueKilled -join ', '))
} else {
  Write-Host 'No running OpenClaw Control Center process found.'
}
