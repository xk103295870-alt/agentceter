param(
  [int]$Port = 4310
)

$ErrorActionPreference = 'Stop'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

& (Join-Path $scriptDir 'control-center-start.ps1') -Port $Port -WaitSeconds 25
Start-Process "http://127.0.0.1:$Port/?section=overview&lang=zh"
