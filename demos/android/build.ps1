<#
  Builds the Android demos of AndroidDemos.bpg with D6 Studio's command-line build (d6build.exe, which D6 Studio's Setup
  installs into Delphi 6's Bin): each program's .dof names Android as its target platform, so D6 Studio's own compiler
  makes its package, signed by D6 Studio's debug key. With -Run <folder> one of them is installed on the device adb
  reaches - a phone with USB debugging on, or an emulator - and started.

  Usage:  .\build.ps1 [-Run Controls|ComCtrls|Canvas|Threads|Forms|Scrolling|MoreControls|Sockets|Device|Database|Actions|Notes|Media|Web|Material]
#>
param([ValidateSet('', 'Controls', 'ComCtrls', 'Canvas', 'Threads', 'Forms', 'Scrolling', 'MoreControls', 'Sockets', 'Device', 'Database', 'Actions', 'Notes', 'Media', 'Web', 'Material')][string]$Run = '')
$ErrorActionPreference = 'Stop'
$d6build = (Get-Command d6build.exe -ErrorAction SilentlyContinue).Source
if (-not $d6build) {
  foreach ($key in 'HKCU:\Software\Borland\Delphi\7.0', 'HKLM:\SOFTWARE\WOW6432Node\Borland\Delphi\7.0',
                   'HKLM:\SOFTWARE\Borland\Delphi\7.0') {
    $p = Get-ItemProperty $key -ErrorAction SilentlyContinue
    if ($p -and $p.RootDir -and (Test-Path (Join-Path $p.RootDir 'Bin\d6build.exe'))) { $d6build = Join-Path $p.RootDir 'Bin\d6build.exe'; break }
  }
}
if (-not $d6build) { throw 'no d6build.exe (D6 Studio installs it into Delphi 6''s Bin)' }
& $d6build (Join-Path $PSScriptRoot 'AndroidDemos.bpg')
if ($LASTEXITCODE -ne 0) { throw "d6build failed ($LASTEXITCODE)" }
if ($Run) {
  $apk = Join-Path $PSScriptRoot "$Run\${Run}Demo.apk"
  $adb = (Get-Command adb.exe -ErrorAction SilentlyContinue).Source
  if (-not $adb) { $adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe' }
  if (-not (Test-Path $adb)) { throw 'no adb.exe: install Android''s platform tools' }
  & $adb install -r $apk
  if ($LASTEXITCODE -ne 0) { throw "adb install failed ($LASTEXITCODE)" }
  & $adb shell am start -n "org.d6studio.demos.$($Run.ToLower())/.Main"
}
