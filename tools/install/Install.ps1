[CmdletBinding()]
param(
  [string]$InstallDir = "$env:LOCALAPPDATA\VERITY ALISA AI",
  [string]$InfobaseDir = "$env:LOCALAPPDATA\VERITY ALISA AI\Infobase",
  [string]$PlatformExe = '',
  [string]$ShortcutPath = "$env:USERPROFILE\Desktop\VERITY ALISA AI.lnk",
  [switch]$UseExistingPlatform,
  [switch]$SkipChecksums,
  [switch]$SkipShortcut,
  [switch]$SkipDiagnostics
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$log = Join-Path $env:TEMP ("verity-install-" + (Get-Date -Format 'yyyyMMdd_HHmmss') + "-" + $PID + ".log")
function Log($m){ $line = "$(Get-Date -Format o) $m"; Write-Host $line; Add-Content -Path $log -Value $line }
function Assert($ok,$msg){ if(-not $ok){ Log "ERROR: $msg"; throw $msg } }
function Get-TreeHash([string]$dir){
  $dir = (Resolve-Path -LiteralPath $dir).Path.TrimEnd('\')
  $sha = [Security.Cryptography.SHA256]::Create()
  $lines = @()
  foreach($f in (Get-ChildItem $dir -Recurse -File | Sort-Object FullName)){
    $rel = $f.FullName.Substring($dir.Length).TrimStart('\')
    $fh = [IO.File]::OpenRead($f.FullName)
    try { $h = [BitConverter]::ToString($sha.ComputeHash($fh)).Replace('-','').ToLower() } finally { $fh.Dispose() }
    $lines += "$h  $rel"
  }
  $sha.Dispose()
  $sha2 = [Security.Cryptography.SHA256]::Create()
  return [BitConverter]::ToString($sha2.ComputeHash([Text.Encoding]::UTF8.GetBytes(($lines -join "`n")))).Replace('-','').ToLower()
}

function Invoke-Platform([string[]]$platformArgs) {
  # 1cv8.exe is a GUI-subsystem executable: PowerShell '&' returns immediately without waiting.
  # Start-Process -Wait -PassThru gives a real exit code for each stock platform step.
  $quoted = @($platformArgs | ForEach-Object { if ($_ -match '[\s"]') { '"' + ($_ -replace '"','\"') + '"' } else { $_ } })
  $p = Start-Process -FilePath $PlatformExe -ArgumentList ($quoted -join ' ') -Wait -PassThru
  Log ("1cv8 exited with code " + $p.ExitCode + ": " + ($platformArgs -join ' '))
  Assert ($p.ExitCode -eq 0) ("1C step failed with exit code " + $p.ExitCode + ": " + ($platformArgs -join ' '))
}

Log 'VERITY ALISA AI private installation started'
Assert ([Environment]::Is64BitOperatingSystem) 'Windows x64 is required'
$drive = [System.IO.Path]::GetPathRoot($root)
$free = [System.IO.DriveInfo]::new($drive).AvailableFreeSpace
Assert ($free -gt 2GB) 'At least 2 GB free space is required'

if (-not $SkipChecksums -and (Test-Path "$root\Checksums\SHA256SUMS.txt")) {
  Log 'Verifying bundle checksums'
  foreach($line in Get-Content "$root\Checksums\SHA256SUMS.txt"){
    if($line -match '^([0-9a-f]{64})  (.+)$'){
      $p=Join-Path $root $matches[2]
      Assert (Test-Path $p) "Missing bundle file: $($matches[2])"
      Assert ((Get-FileHash $p -Algorithm SHA256).Hash.ToLower() -eq $matches[1]) "Checksum mismatch: $($matches[2])"
    }
  }
}

# Platform discovery: only standard Windows install locations; no machine-specific paths.
if ([string]::IsNullOrWhiteSpace($PlatformExe) -and $UseExistingPlatform) {
  foreach($pf in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
    if ([string]::IsNullOrWhiteSpace($pf)) { continue }
    $base = Join-Path $pf '1cv8'
    if (Test-Path $base) {
      foreach($d in (Get-ChildItem $base -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)) {
        $cand = Join-Path $d.FullName 'bin\1cv8.exe'
        if ((Test-Path $cand) -and ((Get-Item $cand).VersionInfo.FileVersion -like '8.3.27.*')) { $PlatformExe = $cand; break }
      }
    }
    if (-not [string]::IsNullOrWhiteSpace($PlatformExe)) { break }
  }
}
if ([string]::IsNullOrWhiteSpace($PlatformExe)) {
  Log 'No compatible installed platform selected. Run Installer\setup.exe (standard licensed install), then rerun with -UseExistingPlatform.'
  Log "Installer: $root\Installer\setup.exe"
  Log 'LICENSE_STATE=owner-action-required'
  return
}
Assert (Test-Path $PlatformExe) "Platform executable not found: $PlatformExe"
$v=(Get-Item $PlatformExe).VersionInfo.FileVersion
Assert ($v -like '8.3.27.*') "Incompatible platform version: $v"
Log "Using stock platform $PlatformExe version $v"

# Bundle-first content lookup; repository fallbacks only for development runs.
$configSrc = "$root\Configuration\src\1c"
if (-not (Test-Path "$configSrc\Configuration.xml")) { $configSrc = "$root\..\..\src\1c" }
Assert (Test-Path "$configSrc\Configuration.xml") 'Configuration source not found in bundle or repository'
$assetsSrc = "$root\Assets\verity_expressions"
if (-not (Test-Path "$assetsSrc\verity.ico")) { $assetsSrc = "$root\..\..\assets\verity_expressions" }
if (-not (Test-Path "$assetsSrc\verity.ico")) { $assetsSrc = "$root\..\..\apps\desktop\icons" }
Assert (Test-Path "$assetsSrc\verity.ico") 'Shortcut icon not found in bundle or repository'

# Idempotency: only create a single backup when the installed configuration actually differs.
$deployed = "$InstallDir\src\1c"
if (Test-Path "$deployed\Configuration.xml") {
  $backup = "$InstallDir.previous"
  if ((Get-TreeHash $deployed) -ne (Get-TreeHash $configSrc)) {
    if (Test-Path $backup) { [System.IO.Directory]::Delete($backup,$true) }
    Copy-Item $InstallDir $backup -Recurse -Force
    Log "Installed configuration differs from bundle; previous directory backed up to $backup"
  } else {
    Log 'Installed configuration already matches bundle; no backup needed'
  }
} else {
  Log 'Fresh installation (no previous VERITY configuration)'
}
[System.IO.Directory]::CreateDirectory("$InstallDir\src")|Out-Null
if (Test-Path $deployed) { [System.IO.Directory]::Delete($deployed,$true) }
Copy-Item $configSrc $deployed -Recurse -Force
Assert ((Get-TreeHash $deployed) -eq (Get-TreeHash $configSrc)) 'Deployed configuration does not match bundle'
Log 'Configuration deployed and verified identical to bundle'
if (Test-Path "$InstallDir\Assets\verity_expressions") { [System.IO.Directory]::Delete("$InstallDir\Assets\verity_expressions",$true) }
[System.IO.Directory]::CreateDirectory("$InstallDir\Assets\verity_expressions") | Out-Null
Copy-Item "$assetsSrc\*" "$InstallDir\Assets\verity_expressions" -Recurse -Force
Assert (Test-Path "$InstallDir\Assets\verity_expressions\verity.ico") 'Shortcut icon missing after deployment'
$pictureOk = Test-Path "$deployed\CommonPictures\VerityMascot\Ext\Picture\Picture.png"
foreach($n in @('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked')){
  $pictureOk = $pictureOk -and (Test-Path "$deployed\CommonPictures\VerityExpression$n\Ext\Picture\Picture.png")
}
Assert $pictureOk 'Missing expression or mascot picture resource (13 expected)'

# Never overwrite an existing infobase: user conversation data is preserved.
if (-not (Test-Path "$InfobaseDir\1Cv8.1CD")) {
  Log 'Creating clean local infobase'
  [System.IO.Directory]::CreateDirectory($InfobaseDir)|Out-Null
  Invoke-Platform @('CREATEINFOBASE',"File=$InfobaseDir")
  Assert (Test-Path "$InfobaseDir\1Cv8.1CD") 'Infobase creation did not produce 1Cv8.1CD'
} else {
  Log 'Existing infobase preserved; configuration update will not delete user data'
}
foreach($step in @(
  @('DESIGNER','/F',$InfobaseDir,'/LoadConfigFromFiles',$deployed,'/DisableStartupDialogs','/DisableStartupMessages'),
  @('DESIGNER','/F',$InfobaseDir,'/CheckConfig','/DisableStartupDialogs','/DisableStartupMessages','/Out',"$InstallDir\checkconfig.log"),
  @('DESIGNER','/F',$InfobaseDir,'/UpdateDBCfg','/DisableStartupDialogs','/DisableStartupMessages','/Out',"$InstallDir\updatedb.log")
)){
  Log ("Running 1cv8 " + ($step -join ' '))
  Invoke-Platform $step
}

if (-not $SkipShortcut) {
  $shell=New-Object -ComObject WScript.Shell
  $shortcut=$shell.CreateShortcut($ShortcutPath)
  $shortcut.TargetPath=$PlatformExe
  $shortcut.Arguments='ENTERPRISE /F "' + $InfobaseDir + '"'
  $shortcut.WorkingDirectory=Split-Path $PlatformExe
  $shortcut.IconLocation="$InstallDir\Assets\verity_expressions\verity.ico,0"
  $shortcut.Save()
  Log "Shortcut created: $ShortcutPath"
} else { Log 'Shortcut creation skipped (test mode)' }

$licenseState = 'owner-action-required'
foreach($ls in @("$root\Diagnostics\license-state.txt","$root\license-state.txt")) {
  if (Test-Path $ls) {
    $txt = (Get-Content $ls -Raw -Encoding UTF8)
    if ($txt -and $txt.Trim()) { $licenseState = $txt.Trim() }
    break
  }
}
$bslState = 'skipped'
if (-not $SkipDiagnostics -and (Test-Path "$root\Runtime\Invoke-VerityComTests.ps1")) {
  $probe = Join-Path $env:TEMP ("verity-install-probe-" + $PID)
  if (Test-Path $probe) { [System.IO.Directory]::Delete($probe,$true) }
  Copy-Item $InfobaseDir $probe -Recurse -Force
  try {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$root\Runtime\Invoke-VerityComTests.ps1" -TestBase $probe -OutDir "$InstallDir\diagnostics" 2>&1 | Out-Null
    $bslState = if ($LASTEXITCODE -eq 0) { 'PASS' } else { 'FAIL' }
    Log "BSL bridge diagnostics: $bslState (disposable copy used; user data untouched)"
  } finally {
    if (Test-Path $probe) { [System.IO.Directory]::Delete($probe,$true) }
  }
}
[System.IO.File]::WriteAllText("$InstallDir\install-report.txt",
  "Platform=$PlatformExe`nVersion=$v`nInfobase=$InfobaseDir`nLicenseState=$licenseState`nBSLBridge=$bslState`nTime=$(Get-Date -Format o)`nInstallLog=$log`n")
Log "Installation complete. LICENSE_STATE=$licenseState BSL_BRIDGE=$bslState LOG=$log"
