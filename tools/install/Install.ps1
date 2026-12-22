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
$sourceRoot = (Resolve-Path -LiteralPath (Join-Path $root '..\..')).Path
$log = Join-Path $env:TEMP ("verity-install-" + (Get-Date -Format 'yyyyMMdd_HHmmss') + "-" + $PID + ".log")
function Log($m){ $line = "$(Get-Date -Format o) $m"; Write-Host $line; Add-Content -Path $log -Value $line }
function Assert($ok,$msg){ if(-not $ok){ Log "ERROR: $msg"; throw $msg } }
function Get-TreeHash([string]$dir){
  $dir = (Resolve-Path -LiteralPath $dir).Path.TrimEnd('\')
  $sha = [Security.Cryptography.SHA256]::Create()
  $lines = @()
  foreach($f in (Get-ChildItem -LiteralPath $dir -Recurse -File | Sort-Object FullName)){
    $rel = $f.FullName.Substring($dir.Length).TrimStart('\')
    $fh = [IO.File]::OpenRead($f.FullName)
    try { $h = [BitConverter]::ToString($sha.ComputeHash($fh)).Replace('-','').ToLower() } finally { $fh.Dispose() }
    $lines += "$h  $rel"
  }
  $sha.Dispose()
  $sha2 = [Security.Cryptography.SHA256]::Create()
  return [BitConverter]::ToString($sha2.ComputeHash([Text.Encoding]::UTF8.GetBytes(($lines -join "`n")))).Replace('-','').ToLower()
}
function Resolve-PlatformExecutable([string]$Candidate) {
  if ([string]::IsNullOrWhiteSpace($Candidate)) { return '' }
  $p = $Candidate.Trim().Trim('"')
  if ($p -match '^(.*?),\s*-?\d+$') { $p = $matches[1].Trim().Trim('"') }
  if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { return '' }
  $full = (Resolve-Path -LiteralPath $p).Path
  $leaf = Split-Path -Path $full -Leaf
  if ($leaf -ieq '1cv8c.exe' -or $leaf -ieq '1cv8s.exe') {
    $thick = Join-Path (Split-Path -Parent $full) '1cv8.exe'
    if (Test-Path -LiteralPath $thick -PathType Leaf) { $full = (Resolve-Path -LiteralPath $thick).Path } else { return '' }
  }
  if ((Split-Path -Path $full -Leaf) -ine '1cv8.exe') { return '' }
  return $full
}
function Get-InstalledPlatformCandidates {
  $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
  $found = New-Object System.Collections.Generic.List[string]
  function Add-Candidate([string]$Path) {
    $resolved = Resolve-PlatformExecutable $Path
    if ($resolved -and $seen.Add($resolved)) { $found.Add($resolved) }
  }
  # Standard per-machine and per-user install roots (read-only discovery).
  $roots = @()
  foreach ($pf in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramW6432)) {
    if (-not [string]::IsNullOrWhiteSpace($pf)) {
      $roots += (Join-Path $pf '1cv8')
      $roots += (Join-Path $pf '1C\1cv8')
    }
  }
  if (-not [string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
    $roots += (Join-Path $env:LOCALAPPDATA 'Programs\1cv8')
  }
  foreach ($base in ($roots | Where-Object { $_ } | Select-Object -Unique)) {
    if (-not (Test-Path -LiteralPath $base -PathType Container)) { continue }
    Add-Candidate (Join-Path $base 'bin\1cv8.exe')
    foreach ($d in (Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue)) {
      Add-Candidate (Join-Path $d.FullName 'bin\1cv8.exe')
      Add-Candidate (Join-Path $d.FullName '1cv8.exe')
    }
  }
  # Registered installations (for example a licensed copy installed outside Program Files).
  $uninstallRoots = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
  )
  foreach ($ur in $uninstallRoots) {
    foreach ($entry in (Get-ItemProperty -Path $ur -ErrorAction SilentlyContinue)) {
      $isOneC = ($entry.Publisher -match '1[CС]') -or ($entry.DisplayName -match '1[CС]') -or ($entry.InstallLocation -match '(?i)1cv8') -or ($entry.DisplayIcon -match '(?i)1cv8') -or ($entry.DisplayVersion -like '8.3.27.*')
      if (-not $isOneC) { continue }
      $loc = [string]$entry.InstallLocation
      if (-not [string]::IsNullOrWhiteSpace($loc)) {
        $loc = $loc.Trim().Trim('"')
        Add-Candidate (Join-Path $loc 'bin\1cv8.exe')
        Add-Candidate (Join-Path $loc '1cv8.exe')
        if (Test-Path -LiteralPath $loc -PathType Container) {
          foreach ($d in (Get-ChildItem -LiteralPath $loc -Directory -ErrorAction SilentlyContinue)) {
            Add-Candidate (Join-Path $d.FullName 'bin\1cv8.exe')
          }
        }
      }
      $icon = [string]$entry.DisplayIcon
      if (-not [string]::IsNullOrWhiteSpace($icon)) {
        Add-Candidate $icon
      }
    }
  }
  return @($found | Sort-Object)
}
function Invoke-Platform([string[]]$platformArgs) {
  # 1cv8.exe is a GUI-subsystem executable: PowerShell '&' returns immediately without waiting.
  # Start-Process -Wait -PassThru gives a real exit code for each platform step.
  $quoted = @($platformArgs | ForEach-Object { if ($_ -match '[\s"]') { '"' + ($_ -replace '"','\"') + '"' } else { $_ } })
  $p = Start-Process -FilePath $Script:SelectedPlatformExe -ArgumentList ($quoted -join ' ') -Wait -PassThru
  Log ("1cv8 exited with code " + $p.ExitCode + ": " + ($platformArgs -join ' '))
  Assert ($p.ExitCode -eq 0) ("1C step failed with exit code " + $p.ExitCode + ": " + ($platformArgs -join ' '))
  if ($platformArgs -contains '/CheckConfig') {
    $checkLog = $platformArgs[$platformArgs.IndexOf('/Out') + 1]
    if (Test-Path -LiteralPath $checkLog) {
      $checkBytes = [IO.File]::ReadAllBytes($checkLog)
      $checkText = if ($checkBytes.Length -ge 3 -and $checkBytes[0] -eq 0xEF -and $checkBytes[1] -eq 0xBB -and $checkBytes[2] -eq 0xBF) {
        [Text.Encoding]::UTF8.GetString($checkBytes, 3, $checkBytes.Length - 3)
      } else {
        [Text.Encoding]::Default.GetString($checkBytes)
      }
      Assert (-not ($checkText -match '(?im)^.*(ошиб|Помил|error|fail).*$')) "1C CheckConfig reported validation errors in $checkLog"
    }
  }
}

Log 'VERITY ALISA AI public source installation started'
Assert ([Environment]::Is64BitOperatingSystem) 'Windows x64 is required'
$targetVolume = [System.IO.Path]::GetPathRoot([System.IO.Path]::GetFullPath($InstallDir))
Assert (-not [string]::IsNullOrWhiteSpace($targetVolume)) 'Install target must be on a local drive'
Assert ([System.IO.DriveInfo]::new($targetVolume).AvailableFreeSpace -gt 2GB) 'At least 2 GB free space is required on the install target drive'

if (-not $SkipChecksums) {
  $sumFile = Join-Path $sourceRoot 'SHA256SUMS.txt'
  if (Test-Path -LiteralPath $sumFile -PathType Leaf) {
    Log 'Verifying public source package checksums'
    $rootWithSep = $sourceRoot.TrimEnd('\') + '\'
    $checked = 0
    foreach ($line in (Get-Content -LiteralPath $sumFile -Encoding UTF8)) {
      if ($line -notmatch '^([0-9a-fA-F]{64})  (.+)$') { continue }
      $expected = $matches[1].ToLower()
      $rel = $matches[2].Trim()
      $p = [System.IO.Path]::GetFullPath((Join-Path $sourceRoot ($rel -replace '/', '\')))
      Assert ($p.StartsWith($rootWithSep, [System.StringComparison]::OrdinalIgnoreCase)) "Checksum path escapes the package root: $rel"
      Assert (Test-Path -LiteralPath $p -PathType Leaf) "Missing package file: $rel"
      $actual = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()
      Assert ($actual -eq $expected) "Checksum mismatch: $rel"
      $checked++
    }
    Assert ($checked -gt 0) 'SHA256SUMS.txt contains no verifiable entries'
    Log "Verified $checked package file checksums"
  } else {
    Log 'No SHA256SUMS.txt at source root; checksum verification skipped for a development source tree'
  }
}

# Platform resolution: explicit -PlatformExe wins; otherwise discover a locally installed licensed platform.
$Script:SelectedPlatformExe = ''
$otherPlatforms = @()
if (-not [string]::IsNullOrWhiteSpace($PlatformExe)) {
  $resolved = Resolve-PlatformExecutable $PlatformExe
  if (-not $resolved) {
    Log "ERROR: -PlatformExe does not point to a usable 1C:Enterprise 1cv8.exe: $PlatformExe"
    Log 'Provide the path to a locally installed, properly licensed 1C:Enterprise 8.3.27.x platform (1cv8.exe).'
    exit 2
  }
  $Script:SelectedPlatformExe = $resolved
  Log "Using explicit platform executable: $Script:SelectedPlatformExe"
} else {
  $supported = @()
  foreach ($cand in (Get-InstalledPlatformCandidates)) {
    $fv = (Get-Item -LiteralPath $cand).VersionInfo.FileVersion
    if ($fv -like '8.3.27.*') {
      $supported += [pscustomobject]@{ Path = $cand; Version = [string]$fv }
    } else {
      $otherPlatforms += [pscustomobject]@{ Path = $cand; Version = [string]$fv }
    }
  }
  if ($supported.Count -gt 0) {
    $pick = $supported | Sort-Object @{ Expression = { try { [version]($_.Version -replace '[^0-9.].*$','') } catch { [version]'0.0' } }; Descending = $true }, Path | Select-Object -First 1
    $Script:SelectedPlatformExe = $pick.Path
    Log ("Discovered locally installed 1C platform: " + $pick.Path + " (version " + $pick.Version + ")")
  } else {
    Log 'ERROR: No supported 1C:Enterprise platform was found on this computer.'
    Log 'VERITY ALISA AI requires a locally installed, properly licensed 1C:Enterprise 8.3.27.x platform (Designer and Thin Client).'
    Log 'Install and license 1C:Enterprise 8.3.27.x from your own 1C distribution, or pass -PlatformExe <path to 1cv8.exe>.'
    if ($otherPlatforms.Count -gt 0) {
      Log ('Detected unsupported 1C platform version(s): ' + (($otherPlatforms | ForEach-Object { "$($_.Path) [$($_.Version)]" }) -join '; '))
    }
    Log 'No application files were installed and no license activation was attempted.'
    exit 2
  }
}
Assert (Test-Path -LiteralPath $Script:SelectedPlatformExe -PathType Leaf) "Platform executable not found: $Script:SelectedPlatformExe"
$v = [string](Get-Item -LiteralPath $Script:SelectedPlatformExe).VersionInfo.FileVersion
Assert ($v -like '8.3.27.*') ("Incompatible platform version '$v'. Supported platform: 1C:Enterprise 8.3.27.x. Use -PlatformExe <path to a supported 1cv8.exe>.")
Log "Using locally installed licensed platform $Script:SelectedPlatformExe version $v"

# Source configuration (public source package layout: <root>/src/1c).
$configSrc = Join-Path $sourceRoot 'src\1c'
if (-not (Test-Path -LiteralPath (Join-Path $configSrc 'Configuration.xml') -PathType Leaf)) {
  $configSrc = Join-Path $root '..\src\1c'
}
Assert (Test-Path -LiteralPath (Join-Path $configSrc 'Configuration.xml') -PathType Leaf) 'Configuration source not found under src\1c'

# Optional shortcut icon: public source packages do not include unverified artwork/icons.
$iconSrc = ''
foreach ($cand in @(
  (Join-Path $sourceRoot 'assets\verity_expressions\verity.ico'),
  (Join-Path $sourceRoot 'apps\desktop\icons\icon.ico')
)) {
  if (Test-Path -LiteralPath $cand -PathType Leaf) { $iconSrc = $cand; break }
}
if ($iconSrc) { Log "Shortcut icon asset available: $iconSrc" } else { Log 'No shortcut icon asset is included; the shortcut will use the platform default icon' }

# Idempotency: only create a single backup when the installed configuration actually differs.
$deployed = "$InstallDir\src\1c"
if (Test-Path -LiteralPath "$deployed\Configuration.xml" -PathType Leaf) {
  $backup = "$InstallDir.previous"
  if ((Get-TreeHash $deployed) -ne (Get-TreeHash $configSrc)) {
    if (Test-Path -LiteralPath $backup) { [System.IO.Directory]::Delete($backup,$true) }
    Copy-Item -LiteralPath $InstallDir -Destination $backup -Recurse -Force
    Log "Installed configuration differs from the package; previous directory backed up to $backup"
  } else {
    Log 'Installed configuration already matches the package; no backup needed'
  }
} else {
  Log 'Fresh installation (no previous VERITY configuration)'
}
[System.IO.Directory]::CreateDirectory("$InstallDir\src")|Out-Null
if (Test-Path -LiteralPath $deployed) { [System.IO.Directory]::Delete($deployed,$true) }
Copy-Item -LiteralPath $configSrc -Destination $deployed -Recurse -Force
Assert ((Get-TreeHash $deployed) -eq (Get-TreeHash $configSrc)) 'Deployed configuration does not match the package'
Log 'Configuration deployed and verified identical to the source package'

if ($iconSrc) {
  $iconDir = "$InstallDir\Assets\verity_expressions"
  if (Test-Path -LiteralPath $iconDir) { [System.IO.Directory]::Delete($iconDir,$true) }
  [System.IO.Directory]::CreateDirectory($iconDir) | Out-Null
  Copy-Item -LiteralPath $iconSrc -Destination (Join-Path $iconDir 'verity.ico') -Force
  Assert (Test-Path -LiteralPath (Join-Path $iconDir 'verity.ico') -PathType Leaf) 'Shortcut icon missing after deployment'
} else {
  Log 'Optional icon deployment skipped'
}

# Never overwrite an existing infobase: user conversation data is preserved.
if (-not (Test-Path -LiteralPath "$InfobaseDir\1Cv8.1CD" -PathType Leaf)) {
  Log 'Creating clean local infobase'
  [System.IO.Directory]::CreateDirectory($InfobaseDir)|Out-Null
  Invoke-Platform @('CREATEINFOBASE',"File=$InfobaseDir")
  Assert (Test-Path -LiteralPath "$InfobaseDir\1Cv8.1CD" -PathType Leaf) 'Infobase creation did not produce 1Cv8.1CD'
} else {
  Log 'Existing infobase preserved; configuration update will not delete user data'
}
foreach ($step in @(
  @('DESIGNER','/F',$InfobaseDir,'/LoadConfigFromFiles',$deployed,'/DisableStartupDialogs','/DisableStartupMessages'),
  @('DESIGNER','/F',$InfobaseDir,'/CheckConfig','/DisableStartupDialogs','/DisableStartupMessages','/Out',"$InstallDir\checkconfig.log"),
  @('DESIGNER','/F',$InfobaseDir,'/UpdateDBCfg','/DisableStartupDialogs','/DisableStartupMessages','/Out',"$InstallDir\updatedb.log")
)) {
  Log ("Running 1cv8 " + ($step -join ' '))
  Invoke-Platform $step
}
Log 'Configuration loaded, checked and database updated. Public source packages omit mascot/expression artwork; the native shell runs without the artwork image payloads.'

if (-not $SkipShortcut) {
  $shell = New-Object -ComObject WScript.Shell
  $shortcut = $shell.CreateShortcut($ShortcutPath)
  $shortcut.TargetPath = $Script:SelectedPlatformExe
  $shortcut.Arguments = 'ENTERPRISE /F "' + $InfobaseDir + '"'
  $shortcut.WorkingDirectory = Split-Path -Path $Script:SelectedPlatformExe -Parent
  if ($iconSrc) { $shortcut.IconLocation = "$InstallDir\Assets\verity_expressions\verity.ico,0" }
  $shortcut.Save()
  Log "Shortcut created: $ShortcutPath"
} else { Log 'Shortcut creation skipped (test mode)' }

$licenseState = 'owner-action-required'
foreach ($ls in @("$sourceRoot\Diagnostics\license-state.txt", "$sourceRoot\license-state.txt")) {
  if (Test-Path -LiteralPath $ls -PathType Leaf) {
    $txt = (Get-Content -LiteralPath $ls -Raw -Encoding UTF8)
    if ($txt -and $txt.Trim()) { $licenseState = $txt.Trim() }
    break
  }
}
$bslState = 'skipped'
if (-not $SkipDiagnostics -and (Test-Path -LiteralPath "$sourceRoot\Runtime\Invoke-VerityComTests.ps1" -PathType Leaf)) {
  $probe = Join-Path $env:TEMP ("verity-install-probe-" + $PID)
  if (Test-Path -LiteralPath $probe) { [System.IO.Directory]::Delete($probe,$true) }
  Copy-Item -LiteralPath $InfobaseDir -Destination $probe -Recurse -Force
  try {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$sourceRoot\Runtime\Invoke-VerityComTests.ps1" -TestBase $probe -OutDir "$InstallDir\diagnostics" 2>&1 | Out-Null
    $bslState = if ($LASTEXITCODE -eq 0) { 'PASS' } else { 'FAIL' }
    Log "BSL bridge diagnostics: $bslState (disposable copy used; user data untouched)"
  } finally {
    if (Test-Path -LiteralPath $probe) { [System.IO.Directory]::Delete($probe,$true) }
  }
} elseif (-not $SkipDiagnostics) {
  Log 'Optional BSL bridge diagnostic harness is not included in the public source package; diagnostics skipped'
}
[System.IO.File]::WriteAllText("$InstallDir\install-report.txt",
  "Platform=$Script:SelectedPlatformExe`nVersion=$v`nInfobase=$InfobaseDir`nLicenseState=$licenseState`nBSLBridge=$bslState`nTime=$(Get-Date -Format o)`nInstallLog=$log`n",
  (New-Object System.Text.UTF8Encoding($false)))
Log "Installation complete. LICENSE_STATE=$licenseState BSL_BRIDGE=$bslState LOG=$log"
