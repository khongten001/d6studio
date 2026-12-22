<#
  Assembles the payload of D6 Studio's Setup and compiles the Setup.

  D6Studio.iss installs what this script copies into installer\payload and lists in
  installer\payload-files.iss (the [Files] entries, each with its backup). The IDE comes from a
  build made by tools\port\Build-Ide.ps1, bugreport.exe from a source\bugreport build, the
  experts and the Windows 11 packages from their folders in this repository, the Windows 11
  units from that package's build.

  Usage:  .\Make-Installer.ps1 [-IdeDir <folder>] [-D6BuildExe <file>] [-BugReportExe <file>]
                               [-W11DcuDir <folder>] [-Compile] [-Iscc <ISCC.exe>]

  Without -Compile the payload is assembled only. The patch (patch\) and Microsoft's WinHelp
  viewer (installer\redist\winhelp) are copied as they are.
#>
param(
  [string]$IdeDir = 'C:\build\ide-164',
  [string]$D6BuildExe = 'C:\build\d6build\d6build.exe',
  [string]$BugReportExe = 'C:\build\bugreport\bugreport.exe',
  # the folder tools\port\Build-RemoteDebugger.ps1 builds into
  [string]$RemoteDebuggerDir = 'C:\build\d6agent-180',
  [string]$W11DcuDir = 'C:\build\w11-163',
  # the Material controls' packages and units (MaterialControls.dpk compiled: the .bpl, .dcp and units\
  [string]$MaterialDir = 'C:\build\material',
  [switch]$Compile,
  [string]$Iscc = ''
)
$ErrorActionPreference = 'Stop'

$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$installer = Join-Path $repo 'installer'
$payload = Join-Path $installer 'payload'

function Need([string]$Path, [string]$What) {
  if (-not (Test-Path -LiteralPath $Path)) { throw "$What not found: $Path" }
  Get-Item -LiteralPath $Path
}

function CopyTo([string]$From, [string]$ToDir, [string]$Name = '') {
  if ($Name -eq '') { $Name = Split-Path $From -Leaf }
  New-Item -ItemType Directory $ToDir -Force | Out-Null
  Copy-Item -LiteralPath $From -Destination (Join-Path $ToDir $Name) -Force
}

# ---- the payload ----
if (Test-Path -LiteralPath $payload) { Remove-Item -LiteralPath $payload -Recurse -Force }
New-Item -ItemType Directory $payload -Force | Out-Null

$bin = Join-Path $payload 'Bin'
$bpl = Join-Path $payload 'Projects\Bpl'
$w11 = Join-Path $payload 'Components\W11'
$demos = Join-Path $payload 'Demos'
$androidsrc = Join-Path $payload 'Source\Android'
$androidunits = Join-Path $payload 'Components\Android'
$patch = Join-Path $payload 'patch'
$winhelp = Join-Path $payload 'winhelp'
$help = Join-Path $payload 'Help'
foreach ($d in $bin, $bpl, $w11, $demos, $androidsrc, $androidunits, $patch, $winhelp, $help) { New-Item -ItemType Directory $d -Force | Out-Null }

# the IDE
Need (Join-Path $IdeDir 'D6Studio.exe') 'D6Studio.exe' | Out-Null
CopyTo (Join-Path $IdeDir 'D6Studio.exe') $bin
if (Test-Path (Join-Path $IdeDir 'D6Studio.map')) { CopyTo (Join-Path $IdeDir 'D6Studio.map') $bin }

# Scintilla and its license
CopyTo (Join-Path $repo 'scintilla\Scintilla.dll') $bin
CopyTo (Join-Path $repo 'scintilla\Lexilla.dll') $bin
CopyTo (Join-Path $repo 'scintilla\License.txt') $bin 'Scintilla-License.txt'

# the command-line build
$d6b = Need $D6BuildExe 'd6build.exe'
CopyTo $d6b.FullName $bin

# the bug report, the UTF-8 compiler's manifest, the default settings
$bug = Need $BugReportExe 'bugreport.exe'
CopyTo $bug.FullName $bin

# the remote debugger, the agent another computer runs: the 32-bit one and, for
# Win64 programs, the 64-bit one (tools\port\Build-RemoteDebugger.ps1 builds both)
foreach ($n in 'D6RemoteDebugger.exe', 'D6RemoteDebugger64.exe') {
  $agent = Need (Join-Path $RemoteDebuggerDir $n) $n
  CopyTo $agent.FullName $bin
}
CopyTo (Join-Path $installer 'static\dcc32u8.exe.manifest') $bin
CopyTo (Join-Path $repo 'source\D6Studio.default.ini') $bin 'D6Studio.ini'

# the documents Setup installs into Bin
CopyTo (Join-Path $repo 'source\README.md') $bin 'README.md'
CopyTo (Join-Path $repo 'source\FEATURES.md') $bin 'FEATURES.md'
CopyTo (Join-Path $repo 'source\D6BUILD.md') $bin 'D6BUILD.md'
CopyTo (Join-Path $repo 'source\THIRD-PARTY-NOTICES.md') $bin 'THIRD-PARTY-NOTICES.md'
CopyTo (Join-Path $repo 'RELEASE-NOTES.md') $bin 'RELEASE-NOTES.md'
CopyTo (Join-Path $repo 'patch\MODERNIZATION.md') $bin 'MODERNIZATION.md'
CopyTo (Join-Path $repo 'patch\PATCH-AUDIT.md') $bin 'PATCH-AUDIT.md'
CopyTo (Join-Path $repo 'LICENSE.txt') $bin 'LICENSE.txt'
CopyTo (Join-Path $repo 'source\ANDROID.md') $bin 'ANDROID.md'

# D6 Studio's WinHelp file and its contents, into Delphi 6's Help folder
foreach ($n in 'D6Studio.hlp', 'D6Studio.cnt') {
  CopyTo (Join-Path $repo "bin\Help\$n") $help
}

# the experts
foreach ($e in 'source\experts\aiharness\AiHarness.bpl', 'source\experts\git\GitExpert.bpl',
               'components\W11\W11Components60.bpl', 'components\W11\W11Components.dcp',
               'components\W11\dclW11Components60.bpl',
               'components\ImageCollection\dclImageCollection60.bpl') {
  $f = Need (Join-Path $repo $e) (Split-Path $e -Leaf)
  CopyTo $f.FullName $bpl
}
$dcus = @(Get-ChildItem -LiteralPath $W11DcuDir -Filter '*.dcu' -File |
  Where-Object { $_.Name -like 'W11*.dcu' -and $_.Name -ne 'W11Components.dcu' })
if ($dcus.Count -lt 40) { throw "not a Windows 11 units folder (few .dcu): $W11DcuDir" }
foreach ($d in $dcus) { CopyTo $d.FullName $w11 }

# the Material controls: their packages, their palette page and the units a Windows program uses
foreach ($n in 'MaterialControls60.bpl', 'MaterialControls.dcp', 'dclMaterialControls60.bpl', 'dclMaterialControls.dcp') {
  $f = Need (Join-Path $MaterialDir $n) $n
  CopyTo $f.FullName $bpl
}
foreach ($n in 'MaterialRoles.dcu', 'MaterialCtrls.dcu') {
  $f = Need (Join-Path (Join-Path $MaterialDir 'units') $n) $n
  CopyTo $f.FullName $androidunits
}

# the demos, sources only
function Copy-Demo([string]$From, [string]$Name) {
  $to = Join-Path (Join-Path $demos 'D6Studio') $Name
  New-Item -ItemType Directory $to -Force | Out-Null
  Get-ChildItem -LiteralPath $From -File | Where-Object {
    $_.Extension -notin '.dcu', '.exe', '.dll', '.bpl', '.map', '.dcp', '.identcache', '.local', '.forms', '.apk', '.aar', '.cfg'
  } | ForEach-Object { CopyTo $_.FullName $to }
}
Copy-Demo (Join-Path $repo 'demos\modern') 'ModernDemo'
Copy-Demo (Join-Path $repo 'demos\ota') 'OtaDemo'
# the Android demos: AndroidDemos.bpg and the programs and the library in a folder each, in Demos\D6Studio\AndroidDemo
$androidDemoSrc = Join-Path $repo 'demos\android'
$androidDemos = Join-Path (Join-Path $demos 'D6Studio') 'AndroidDemo'
New-Item -ItemType Directory $androidDemos -Force | Out-Null
Get-ChildItem -LiteralPath $androidDemoSrc -Recurse -File | Where-Object {
  $_.Extension -notin '.dcu', '.exe', '.dll', '.bpl', '.map', '.dcp', '.identcache', '.local', '.apk', '.dex', '.aar', '.forms', '.cfg'
} | ForEach-Object {
  $rel = $_.FullName.Substring($androidDemoSrc.Length + 1)
  $parent = Split-Path $rel -Parent
  $to = if ($parent -eq '') { $androidDemos } else { Join-Path $androidDemos $parent }
  CopyTo $_.FullName $to
}
Copy-Demo (Join-Path $repo 'components\W11\demo') 'W11Demo'

# the Android runtime's units, into Delphi 6's Source\Android (the compiler compiles them)
Get-ChildItem -LiteralPath (Join-Path $repo 'source\android\rtl') -File -Filter '*.pas' |
  ForEach-Object { CopyTo $_.FullName $androidsrc }

# the patch and the two scripts
foreach ($n in 'README.md', 'MODERNIZATION.md', 'PATCH-AUDIT.md', 'patch.ps1') {
  CopyTo (Join-Path $repo "patch\$n") $patch
}
Copy-Item -LiteralPath (Join-Path $repo 'patch\Update2') -Destination $patch -Recurse -Force
CopyTo (Join-Path $installer 'inuse.ps1') $payload
CopyTo (Join-Path $installer 'winhelp.ps1') $payload

# Microsoft's WinHelp viewer
$winhelpSrc = Join-Path $installer 'redist\winhelp'
Get-ChildItem -LiteralPath $winhelpSrc -Recurse -File | ForEach-Object {
  $rel = $_.FullName.Substring($winhelpSrc.Length + 1)
  $parent = Split-Path $rel -Parent
  $to = if ($parent -eq '') { $winhelp } else { Join-Path $winhelp $parent }
  CopyTo $_.FullName $to
}

# ---- the [Files] entries ----
$lines = New-Object System.Collections.Generic.List[string]

function Add-Tree([string]$RelDir, [string]$DestDir, [string]$Task, [string]$BackupPrefix) {
  $root = Join-Path $payload $RelDir
  Get-ChildItem -LiteralPath $root -Recurse -File | Sort-Object FullName | ForEach-Object {
    $rel = $_.FullName.Substring($root.Length + 1)
    Add-One $rel $RelDir $DestDir $Task $BackupPrefix
  }
}

function Add-One([string]$Rel, [string]$RelDir, [string]$DestDir, [string]$Task, [string]$BackupPrefix) {
  $src = 'payload\' + $RelDir + '\' + $Rel
  # a tree's files keep their folders under the destination
  $sub = Split-Path $Rel -Parent
  if ($sub) { $DestDir = $DestDir + '\' + $sub }
  $line = 'Source: "' + $src + '"; DestDir: "' + $DestDir + '"'
  if ($Task -ne '') { $line += '; Tasks: ' + $Task }
  $line += "; BeforeInstall: BackupFile('" + $BackupPrefix + $Rel + "')"
  $line += '; Flags: ignoreversion'
  $lines.Add($line)
}

# Bin, but D6 Studio's settings: D6Studio.iss installs them only when Bin has none
$root = Join-Path $payload 'Bin'
Get-ChildItem -LiteralPath $root -File | Where-Object { $_.Name -ne 'D6Studio.ini' } |
  Sort-Object Name | ForEach-Object { Add-One $_.Name 'Bin' '{app}\Bin' '' 'Bin\' }

# the help: Delphi 6's Help folder
Get-ChildItem -LiteralPath $help -File | Sort-Object Name |
  ForEach-Object { Add-One $_.Name 'Help' '{app}\Help' '' 'Help\' }

# the experts and the components: each on its Components page
foreach ($f in 'AiHarness.bpl') { Add-One $f 'Projects\Bpl' '{app}\Projects\Bpl' 'aiharness' 'Projects\Bpl\' }
foreach ($f in 'GitExpert.bpl') { Add-One $f 'Projects\Bpl' '{app}\Projects\Bpl' 'gitexpert' 'Projects\Bpl\' }
foreach ($f in 'W11Components60.bpl', 'W11Components.dcp', 'dclW11Components60.bpl') {
  Add-One $f 'Projects\Bpl' '{app}\Projects\Bpl' 'w11' 'Projects\Bpl\'
}
Add-One 'dclImageCollection60.bpl' 'Projects\Bpl' '{app}\Projects\Bpl' '' 'Projects\Bpl\'
Add-Tree 'Components\W11' '{app}\Components\W11' 'w11' 'Components\W11\'
foreach ($f in 'MaterialControls60.bpl', 'MaterialControls.dcp', 'dclMaterialControls60.bpl', 'dclMaterialControls.dcp') {
  Add-One $f 'Projects\Bpl' '{app}\Projects\Bpl' 'material' 'Projects\Bpl\'
}
Add-Tree 'Components\Android' '{app}\Components\Android' 'material' 'Components\Android\'

# the demos
Add-Tree 'Demos\D6Studio\ModernDemo' '{app}\Demos\D6Studio\ModernDemo' '' 'Demos\D6Studio\ModernDemo\'
Add-Tree 'Demos\D6Studio\OtaDemo' '{app}\Demos\D6Studio\OtaDemo' '' 'Demos\D6Studio\OtaDemo\'
Add-Tree 'Demos\D6Studio\AndroidDemo' '{app}\Demos\D6Studio\AndroidDemo' '' 'Demos\D6Studio\AndroidDemo\'
Add-Tree 'Demos\D6Studio\W11Demo' '{app}\Demos\D6Studio\W11Demo' 'w11' 'Demos\D6Studio\W11Demo\'

# the Android runtime's units: Delphi 6's Source\Android, where the compiler finds them
Add-Tree 'Source\Android' '{app}\Source\Android' '' 'Source\Android\'

$filesIss = Join-Path $installer 'payload-files.iss'
[IO.File]::WriteAllText($filesIss,
  "; Generated by tools\release\Make-Installer.ps1: the files Setup installs, each with the" + [Environment]::NewLine +
  "; backup that keeps the one that was there before." + [Environment]::NewLine +
  ($lines -join [Environment]::NewLine) + [Environment]::NewLine,
  (New-Object -TypeName Text.UTF8Encoding -ArgumentList $false))

"payload: $payload"
"  {0} files in Bin, {1} entries in payload-files.iss" -f (Get-ChildItem $bin -File).Count, $lines.Count

if (-not $Compile) { return }

if ($Iscc -eq '') {
  foreach ($p in "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", 'C:\Program Files (x86)\Inno Setup 6\ISCC.exe') {
    if (Test-Path -LiteralPath $p) { $Iscc = $p; break }
  }
}
if ($Iscc -eq '') { throw 'ISCC.exe not found: pass -Iscc <ISCC.exe> (Inno Setup 6).' }
& $Iscc (Join-Path $installer 'D6Studio.iss')
if ($LASTEXITCODE -ne 0) { throw "ISCC.exe ended with $LASTEXITCODE." }
Get-ChildItem -LiteralPath (Join-Path $repo 'dist') -Filter '*.exe' | Select-Object Name, Length
