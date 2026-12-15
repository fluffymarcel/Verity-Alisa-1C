[CmdletBinding()]
param(
  [string]$InstallDir = "$env:LOCALAPPDATA\VERITY ALISA AI",
  [string]$InfobaseDir = "$env:LOCALAPPDATA\VERITY ALISA AI\Infobase",
  [string]$PlatformExe = '',
  [switch]$UseExistingPlatform,
  [switch]$SkipChecksums,
  [switch]$SkipShortcut,
  [switch]$SkipDiagnostics
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$log = Join-Path $root 'install.log'
function Log($m){ $line = "$(Get-Date -Format o) $m"; Write-Host $line; Add-Content -Path $log -Value $line }
function Assert($ok,$msg){ if(-not $ok){ Log "ERROR: $msg"; throw $msg } }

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

if ([string]::IsNullOrWhiteSpace($PlatformExe) -and $UseExistingPlatform) {
  foreach($p in @("$env:ProgramFiles\1cv8\8.3.27.1859\bin\1cv8.exe","${env:ProgramFiles(x86)}\1cv8\8.3.27.1859\bin\1cv8.exe","D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8.exe")){
    if(Test-Path $p){ $PlatformExe=$p; break }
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

# Idempotency: preserve previous VERITY-owned directory once per run only when different.
if (Test-Path $InstallDir) {
  $backup = "$InstallDir.backup-$(Get-Date -Format yyyyMMdd_HHmmss)"
  if (-not (Test-Path $backup)) {
    Copy-Item $InstallDir $backup -Recurse -Force
    Log "Backed up previous application directory to $backup"
  }
} else {
  Log 'Fresh installation (no previous VERITY directory)'
}
[System.IO.Directory]::CreateDirectory($InstallDir)|Out-Null
$configSrc = "$root\..\..\src\1c"
if (-not (Test-Path $configSrc)) { $configSrc = "$root\Configuration\src\1c" }
Copy-Item $configSrc "$InstallDir\src\1c" -Recurse -Force
$assetsSrc = "$root\..\..\Assets\verity_expressions"
if (-not (Test-Path $assetsSrc)) { $assetsSrc = "$root\Assets\verity_expressions" }
if (-not (Test-Path $assetsSrc)) { $assetsSrc = "$root\..\Assets\verity_expressions" }
[System.IO.Directory]::CreateDirectory("$InstallDir\Assets\verity_expressions") | Out-Null
Copy-Item "$assetsSrc\*" "$InstallDir\Assets\verity_expressions" -Recurse -Force
if (-not (Test-Path "$InstallDir\Assets\verity_expressions\verity.ico")) {
  Copy-Item "$root\..\..\apps\desktop\icons\icon.ico" "$InstallDir\Assets\verity_expressions\verity.ico" -Force
}
Assert (Test-Path "$InstallDir\Assets\verity_expressions\verity.ico") 'Shortcut icon missing after deployment'
$pictureOk = Test-Path "$InstallDir\src\1c\CommonPictures\VerityMascot\Ext\Picture\Picture.png"
foreach($n in @('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked')){
  $pictureOk = $pictureOk -and (Test-Path "$InstallDir\src\1c\CommonPictures\VerityExpression$n\Ext\Picture\Picture.png")
}
Assert $pictureOk 'Missing expression or mascot picture resource (13 expected)'

# Never overwrite an existing infobase: user conversation data is preserved.
if (-not (Test-Path "$InfobaseDir\1Cv8.1CD")) {
  Log 'Creating clean local infobase'
  [System.IO.Directory]::CreateDirectory($InfobaseDir)|Out-Null
  & $PlatformExe CREATEINFOBASE "File=$InfobaseDir"
  Assert ($LASTEXITCODE -eq 0 -or $null -eq $LASTEXITCODE) 'Infobase creation failed'
} else {
  Log 'Existing infobase preserved; configuration update will not delete user data'
}
foreach($args in @(
  @('DESIGNER','/F',$InfobaseDir,'/LoadConfigFromFiles',"$InstallDir\src\1c",'/DisableStartupDialogs','/DisableStartupMessages'),
  @('DESIGNER','/F',$InfobaseDir,'/CheckConfig','/DisableStartupDialogs','/DisableStartupMessages','/Out',"$InstallDir\checkconfig.log"),
  @('DESIGNER','/F',$InfobaseDir,'/UpdateDBCfg','/DisableStartupDialogs','/DisableStartupMessages','/Out',"$InstallDir\updatedb.log")
)){
  Log ("Running 1cv8 " + ($args -join ' '))
  & $PlatformExe @args
  Assert ($LASTEXITCODE -eq 0 -or $null -eq $LASTEXITCODE) "1C step failed: $($args -join ' ')"
}

if (-not $SkipShortcut) {
  $shell=New-Object -ComObject WScript.Shell
  $shortcut=$shell.CreateShortcut("$env:USERPROFILE\Desktop\VERITY ALISA AI.lnk")
  $shortcut.TargetPath=$PlatformExe
  $shortcut.Arguments='ENTERPRISE /F "' + $InfobaseDir + '"'
  $shortcut.WorkingDirectory=Split-Path $PlatformExe
  $shortcut.IconLocation="$InstallDir\Assets\verity_expressions\verity.ico,0"
  $shortcut.Save()
  Log "Shortcut created: $env:USERPROFILE\Desktop\VERITY ALISA AI.lnk"
} else { Log 'Shortcut creation skipped (test mode)' }

$licenseState = if (Test-Path "$root\Diagnostics\license-state.txt") {
  (Get-Content "$root\Diagnostics\license-state.txt" -Raw -Encoding UTF8).Trim()
} else { 'owner-action-required' }
$bslState = 'skipped'
if (-not $SkipDiagnostics -and (Test-Path "$root\Runtime\Invoke-VerityComTests.ps1")) {
  $probe = Join-Path $env:TEMP 'verity-install-probe'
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
  "Platform=$PlatformExe`nVersion=$v`nInfobase=$InfobaseDir`nLicenseState=$licenseState`nBSLBridge=$bslState`nTime=$(Get-Date -Format o)`n")
Log "Installation complete. LICENSE_STATE=$licenseState BSL_BRIDGE=$bslState"
