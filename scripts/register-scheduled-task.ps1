param(
  [int]$Port = 4310
)

$ErrorActionPreference = 'Stop'
$taskName = 'OpenClaw Control Center'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$runScript = Join-Path $scriptDir 'control-center-run.ps1'
$userId = "$env:USERDOMAIN\$env:USERNAME"
$powerShellPath = Join-Path $PSHOME 'powershell.exe'
$argument = "-NoProfile -ExecutionPolicy Bypass -File `"$runScript`" -Port $Port"

$action = New-ScheduledTaskAction -Execute $powerShellPath -Argument $argument
$trigger = New-ScheduledTaskTrigger -AtLogOn
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -StartWhenAvailable
$principal = New-ScheduledTaskPrincipal -UserId $userId -LogonType Interactive -RunLevel Limited

Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force | Out-Null
Write-Host "Registered scheduled task '$taskName' for $userId on port $Port."
