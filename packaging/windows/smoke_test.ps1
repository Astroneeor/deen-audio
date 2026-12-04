# Unpacks the portable zip into an empty folder, starts deen_audio.exe from
# there (so a file missing from the package is caught) and checks, using the
# app's own log file (lib/core/logging), that it really came up:
#
#   1. the files the app cannot start without are in the zip, including the
#      Visual C++ runtime, SQLite and libmpv;
#   2. the app reaches "startup: first frame" and is still running 15 s later;
#   3. the audio backend (libmpv) loaded;
#   4. starting it a second time does not start a second copy: the second
#      process exits by itself and the first keeps running.
#
#   pwsh packaging\windows\smoke_test.ps1 -Zip dist\deen-audio-0.1.0-windows-x64.zip
#
# The log is %APPDATA%\Deen Audio\Deen Audio\logs\deen_audio.log (the folder
# comes from CompanyName\ProductName in windows\runner\Runner.rc).
param(
  [Parameter(Mandatory = $true)][string]$Zip
)
$ErrorActionPreference = 'Stop'

$dir = Join-Path ([System.IO.Path]::GetTempPath()) 'deen-audio-smoke'
if (Test-Path $dir) { Remove-Item -Recurse -Force $dir }
Expand-Archive -Path $Zip -DestinationPath $dir

$required = @(
  'deen_audio.exe', 'flutter_windows.dll', 'data\app.so', 'data\icudtl.dat',
  'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll',
  'sqlite3.dll', 'libmpv-2.dll'
)
foreach ($file in $required) {
  if (-not (Test-Path (Join-Path $dir $file))) { throw "The portable zip has no $file" }
}

$exe = Join-Path $dir 'deen_audio.exe'
$log = Join-Path $env:APPDATA 'Deen Audio\Deen Audio\logs\deen_audio.log'
if (Test-Path $log) { Remove-Item -Force $log }

function Test-Log([string]$text) {
  return (Test-Path $log) -and [bool](Select-String -Path $log -SimpleMatch $text -Quiet)
}

$app = Start-Process -FilePath $exe -PassThru
$second = $null
try {
  # 2. First frame, within 60 s.
  $deadline = (Get-Date).AddSeconds(60)
  while (-not (Test-Log 'startup: first frame')) {
    if ($app.HasExited) { throw 'The app exited during startup' }
    if ((Get-Date) -gt $deadline) { throw "No 'startup: first frame' in the log after 60 s" }
    Start-Sleep -Milliseconds 500
  }
  Start-Sleep -Seconds 15
  if ($app.HasExited) { throw 'The app exited within 15 s of its first frame' }

  # 3. Audio backend.
  if (-not (Test-Log 'startup: audio backend ok')) { throw 'The audio backend (libmpv) did not load' }

  # 4. Single instance.
  $second = Start-Process -FilePath $exe -PassThru
  if (-not $second.WaitForExit(20000)) { throw 'A second launch kept running as a second copy' }
  Start-Sleep -Seconds 2
  if ($app.HasExited) { throw 'The running copy exited when the app was started again' }
  $frames = @(Select-String -Path $log -SimpleMatch 'startup: first frame').Count
  if ($frames -ne 1) { throw "Expected one 'first frame' line in the log, found $frames" }

  Write-Host 'Smoke test passed: first frame, audio backend ok, single instance.'
}
catch {
  Write-Host '----- log file -----'
  if (Test-Path $log) { Get-Content $log } else { Write-Host "(no log file at $log)" }
  throw
}
finally {
  foreach ($p in @($app, $second)) {
    if ($null -ne $p -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force }
  }
}
