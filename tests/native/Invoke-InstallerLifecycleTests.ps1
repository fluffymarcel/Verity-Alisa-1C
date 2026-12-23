[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][string]$Package,
  [string]$PlatformExe = '',
  [string]$RunRoot = '',
  [string]$OutFile = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

if ([string]::IsNullOrWhiteSpace($RunRoot)) {
  $RunRoot = Join-Path $env:TEMP ('verity-stage056-lifecycle-' + [guid]::NewGuid().ToString('N'))
}
$results = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$name, [string]$status, [string]$detail, $evidence) {
  $script:results.Add([pscustomobject][ordered]@{ name=$name; status=$status; detail=$detail; evidence=$evidence })
}
function Invoke-PsScript([string]$file, [string[]]$arguments) {
  # Windows PowerShell 5.1 turns redirected stderr into terminating errors under
  # ErrorActionPreference=Stop; relax it only while capturing child output.
  $prev = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $file @arguments 2>&1 | Out-String
    $code = $LASTEXITCODE
  } finally {
    $ErrorActionPreference = $prev
  }
  return [pscustomobject]@{ exit=$code; output=$out }
}
function Get-TreeHash([string]$dir) {
  $dir = (Resolve-Path -LiteralPath $dir).Path.TrimEnd('\')
  $sha = [Security.Cryptography.SHA256]::Create()
  $lines = @()
  foreach ($f in (Get-ChildItem -LiteralPath $dir -Recurse -File | Sort-Object FullName)) {
    $rel = $f.FullName.Substring($dir.Length).TrimStart('\')
    $fh = [IO.File]::OpenRead($f.FullName)
    try { $h = [BitConverter]::ToString($sha.ComputeHash($fh)).Replace('-','').ToLower() } finally { $fh.Dispose() }
    $lines += "$h  $rel"
  }
  $sha.Dispose()
  $s2 = [Security.Cryptography.SHA256]::Create()
  return [BitConverter]::ToString($s2.ComputeHash([Text.Encoding]::UTF8.GetBytes(($lines -join "`n")))).Replace('-','').ToLower()
}
function Get-FileSha256([string]$path) {
  return (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-PackageRoot([string]$extractDir) {
  $dirs = @(Get-ChildItem -LiteralPath $extractDir -Directory)
  if ($dirs.Count -ne 1) { throw "Expected one top-level directory in package extract, got $($dirs.Count)" }
  return $dirs[0].FullName
}
function B($Conn, $Name, $Arguments) {
  return [string]($Conn.GetType().InvokeMember($Name, [System.Reflection.BindingFlags]::InvokeMethod, $null, $Conn, $Arguments))
}
function Parse-KV([string]$Text) {
  $d = @{}
  foreach ($p in ($Text -split '\|')) { $i = $p.IndexOf('='); if ($i -gt 0) { $d[$p.Substring(0,$i)] = $p.Substring($i+1) } }
  return $d
}
function Parse-Records([string]$Text) {
  $list = New-Object System.Collections.Generic.List[object]
  foreach ($rec in ($Text -split '~')) {
    if ([string]::IsNullOrWhiteSpace($rec)) { continue }
    $d = @{}
    foreach ($field in ($rec -split ';')) {
      $i = $field.IndexOf('=')
      if ($i -gt 0) { $d[$field.Substring(0,$i)] = $field.Substring($i+1).Replace('%7E','~').Replace('%3B',';').Replace('%7C','|') }
    }
    $list.Add($d)
  }
  return ,$list.ToArray()
}
function Close-VerityConn($conn, $c) {
  try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($conn) } catch {}
  try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($c) } catch {}
  [GC]::Collect(); [GC]::WaitForPendingFinalizers()
}
function Seed-Conversation([string]$Base, [string]$Marker, [string[]]$PrefArgs) {
  $c = New-Object -ComObject V83.COMConnector
  $conn = $c.Connect('File="' + $Base + '";')
  try {
    $id = (Parse-KV (B $conn 'VerityBridge_NewConversation' @()))['ConversationId']
    $send = Parse-KV (B $conn 'VerityBridge_SendMessageTo' @($id, $Marker))
    $pref = Parse-KV (B $conn 'VerityBridge_SavePreferences' @($PrefArgs))
    return [pscustomobject]@{ id=$id; sendError=$send['Error']; pref=$pref }
  } finally { Close-VerityConn $conn $c }
}
function Get-State([string]$Base, [string]$Id) {
  $c = New-Object -ComObject V83.COMConnector
  $conn = $c.Connect('File="' + $Base + '";')
  try {
    $prefs = Parse-KV (B $conn 'VerityBridge_LoadPreferences' @())
    $dets = Parse-Records (B $conn 'VerityBridge_ListConversationsDetailed' @())
    $hist = B $conn 'VerityBridge_GetHistoryFor' @($Id)
    $recs = Parse-Records $hist
    return [pscustomobject]@{ prefs=$prefs; dets=$dets; hist=$hist; histCount=@($recs).Count }
  } finally { Close-VerityConn $conn $c }
}
function Get-Shortcut([string]$path) {
  if (-not (Test-Path -LiteralPath $path)) { return $null }
  $sh = New-Object -ComObject WScript.Shell
  $sc = $sh.CreateShortcut($path)
  return [pscustomobject]@{ target=[string]$sc.TargetPath; arguments=[string]$sc.Arguments; icon=[string]$sc.IconLocation }
}

$packagePath = (Resolve-Path -LiteralPath $Package).Path
$packageHash = Get-FileSha256 $packagePath
$packageName = Split-Path -Leaf $packagePath
if (Test-Path -LiteralPath $RunRoot) { [IO.Directory]::Delete($RunRoot, $true) }
[IO.Directory]::CreateDirectory($RunRoot) | Out-Null
$desktopDir = Join-Path $RunRoot 'desktop'
[IO.Directory]::CreateDirectory($desktopDir) | Out-Null
$lnk = Join-Path $desktopDir 'VERITY ALISA AI.lnk'
$preservedRoot = Join-Path $RunRoot 'preserved'
[IO.Directory]::CreateDirectory($preservedRoot) | Out-Null
$app = Join-Path $RunRoot 'app'
$base = Join-Path $RunRoot 'base'
$unrelated = Join-Path $RunRoot 'unrelated'
[IO.Directory]::CreateDirectory($unrelated) | Out-Null
[IO.File]::WriteAllText((Join-Path $unrelated 'keep.txt'), 'unrelated user data - must survive', (New-Object Text.UTF8Encoding($false)))

try {
  $extractV1 = Join-Path $RunRoot 'package-v1'
  [IO.Compression.ZipFile]::ExtractToDirectory($packagePath, $extractV1)
  $pkgRoot = Get-PackageRoot $extractV1
  $install = Join-Path $pkgRoot 'tools\install\Install.ps1'
  $uninstall = Join-Path $pkgRoot 'tools\install\Uninstall.ps1'
  $diagnose = Join-Path $pkgRoot 'tools\install\Diagnose-License.ps1'
  $pkgConfig = Join-Path $pkgRoot 'src\1c'
  $pkgConfigHash = Get-TreeHash $pkgConfig
  $pkgTreeBefore = Get-TreeHash $pkgRoot
  Add-Result 'candidate_package_extracted' $(if((Test-Path $install) -and (Test-Path $uninstall) -and (Test-Path $diagnose) -and (Test-Path (Join-Path $pkgRoot 'SHA256SUMS.txt'))){'PASS'}else{'FAIL'}) 'candidate source archive extracted with installer, uninstaller, diagnostic and checksums' @{ package=$packageName; packageSha256=$packageHash; packageBytes=(Get-Item -LiteralPath $packagePath).Length }

  # T1: clean installation into disposable directories using automatic platform discovery.
  $r1 = Invoke-PsScript $install @('-InstallDir',$app,'-InfobaseDir',$base,'-ShortcutPath',$lnk)
  $report1 = if (Test-Path (Join-Path $app 'install-report.txt')) { Get-Content (Join-Path $app 'install-report.txt') -Raw } else { '' }
  $sc1 = Get-Shortcut $lnk
  $platformReported = if ($report1 -match '(?m)^Platform=(.+)$') { $matches[1].Trim() } else { '' }
  if ([string]::IsNullOrWhiteSpace($PlatformExe)) { $PlatformExe = $platformReported }
  $deployedConfigHash = if (Test-Path (Join-Path $app 'src\1c')) { Get-TreeHash (Join-Path $app 'src\1c') } else { '' }
  $binaryArtifacts = @(Get-ChildItem -LiteralPath $app -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in @('.png','.ico','.jpg','.jpeg','.gif','.webp','.bmp') })
  $picturePayload = @(Get-ChildItem -LiteralPath (Join-Path $app 'src\1c\CommonPictures') -Recurse -Force -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match '\\Ext\\Picture(\.xml|\\|$)' })
  $logLine = if ($report1 -match '(?m)^InstallLog=(.+)$') { $matches[1].Trim() } else { '' }
  $r1Tail = (($r1.output -split "`n") | Select-Object -Last 5) -join ' '
  Add-Result 'fresh_install_auto_discovery' $(if($r1.exit -eq 0 -and (Test-Path (Join-Path $base '1Cv8.1CD')) -and $platformReported -and (Test-Path -LiteralPath $platformReported) -and $logLine -and (Test-Path -LiteralPath $logLine)){'PASS'}else{'FAIL'}) 'automatic read-only platform discovery installed into disposable dirs; no explicit -PlatformExe supplied' @{ exit=$r1.exit; infobaseCreated=(Test-Path (Join-Path $base '1Cv8.1CD')); platformReportedVersion=(Get-Item -LiteralPath $platformReported -ErrorAction SilentlyContinue).VersionInfo.FileVersion; installLogExists=($logLine -and (Test-Path -LiteralPath $logLine)); outputTail=$r1Tail }
  Add-Result 'fresh_install_config_matches_no_artwork' $(if($deployedConfigHash -eq $pkgConfigHash -and $binaryArtifacts.Count -eq 0 -and $picturePayload.Count -eq 0 -and -not (Test-Path (Join-Path $app 'Assets'))){'PASS'}else{'FAIL'}) 'deployed src/1c matches extracted package; no artwork, icons or 1C picture payload deployed' @{ treeHashMatches=($deployedConfigHash -eq $pkgConfigHash); binaryArtifacts=$binaryArtifacts.Count; picturePayload=$picturePayload.Count; assetsDirPresent=(Test-Path (Join-Path $app 'Assets')) }
  Add-Result 'fresh_install_license_report' $(if($r1.exit -eq 0 -and $report1 -match '(?m)^LicenseState=owner-action-required$' -and $report1 -match '(?m)^BSLBridge=skipped$' -and $r1.output -match 'diagnostic harness is not included in the public source package; diagnostics skipped'){'PASS'}else{'FAIL'}) 'unactivated environment reported owner-action-required; absent optional BSL diagnostics skipped safely' @{ licenseOwnerAction=($report1 -match '(?m)^LicenseState=owner-action-required$'); bslBridgeSkipped=($report1 -match '(?m)^BSLBridge=skipped$'); packageDiagnosticsNotice=($r1.output -match 'not included in the public source package; diagnostics skipped') }
  Add-Result 'fresh_install_shortcut_disposable' $(if($sc1 -and ($sc1.target -ieq $platformReported) -and $sc1.arguments -like "*$base*" -and $sc1.icon -notlike '*verity.ico*'){'PASS'}else{'FAIL'}) 'disposable shortcut targets the discovered licensed platform and infobase, with no unverified icon' @{ exists=($null -ne $sc1); targetMatchesReportedPlatform=($sc1 -and ($sc1.target -ieq $platformReported)); argumentsContainInfobase=($sc1 -and ($sc1.arguments -like "*$base*")); customIconUsed=($sc1 -and ($sc1.icon -like '*verity.ico*')) }

  # T2: seed user data, then repeat the identical installation.
  $marker = 'stage056-lifecycle-preserve-marker-' + [guid]::NewGuid().ToString('N').Substring(0,8)
  $prefArgs = @('Calm',$true,$true,'Russian',$true,$true)
  $seed = $null
  try {
    $seed = Seed-Conversation $base $marker $prefArgs
    $st0 = Get-State $base $seed.id
    $seeded = ($seed.id -like 'vc-*') -and ($seed.sendError -eq '') -and ($st0.hist -like "*$marker*") -and ($st0.prefs['ThemeMode'] -eq 'Calm') -and ($st0.prefs['LanguageMode'] -eq 'Russian') -and ($st0.prefs['CharacterVisibility'] -eq 'true') -and ($st0.prefs['ReducedMotion'] -eq 'true')
    Add-Result 'seed_user_data' $(if($seeded){'PASS'}else{'FAIL'}) 'conversation, message and preferences written through production COM bridge' @{ conversationCreated=($seed.id -like 'vc-*'); sendError=$seed.sendError; historyContainsMarker=($st0.hist -like "*$marker*"); historyCount=$st0.histCount; theme=$st0.prefs['ThemeMode']; language=$st0.prefs['LanguageMode'] }
  } catch { Add-Result 'seed_user_data' 'FAIL' $_.Exception.Message $null }

  $explicitArgs = @('-InstallDir',$app,'-InfobaseDir',$base,'-PlatformExe',$PlatformExe,'-ShortcutPath',$lnk)
  $r2 = Invoke-PsScript $install $explicitArgs
  $report2 = if (Test-Path (Join-Path $app 'install-report.txt')) { Get-Content (Join-Path $app 'install-report.txt') -Raw } else { '' }
  Add-Result 'repeat_install_idempotent' $(if($r2.exit -eq 0 -and -not (Test-Path ($app + '.previous')) -and $r2.output -match 'already matches the package; no backup needed' -and $r2.output -match 'Verified \d+ package file checksums' -and $report2 -match ('(?m)^Platform=' + [regex]::Escape($PlatformExe) + '$')){'PASS'}else{'FAIL'}) 'identical reinstall with explicit -PlatformExe verified checksums, created no backup and kept the override in the report' @{ exit=$r2.exit; previousBackupExists=(Test-Path ($app + '.previous')); identicalMessage=($r2.output -match 'already matches the package; no backup needed'); checksumsVerified=($r2.output -match 'Verified \d+ package file checksums'); explicitOverrideReported=($report2 -match ('(?m)^Platform=' + [regex]::Escape($PlatformExe) + '$')) }
  if ($seed) {
    try {
      $st1 = Get-State $base $seed.id
      $rec1 = @($st1.dets | Where-Object { $_.id -eq $seed.id })
      $prefsKept = ($st1.prefs['ThemeMode'] -eq 'Calm' -and $st1.prefs['LanguageMode'] -eq 'Russian' -and $st1.prefs['CharacterVisibility'] -eq 'true' -and $st1.prefs['ReducedMotion'] -eq 'true' -and $st1.prefs['ShowTimestamps'] -eq 'true' -and $st1.prefs['ShowStatus'] -eq 'true')
      Add-Result 'repeat_install_preserves_user_data' $(if($rec1.Count -eq 1 -and $rec1[0]['count'] -eq '2' -and $st1.hist -like "*$marker*" -and $prefsKept -and @($st1.dets).Count -eq 1){'PASS'}else{'FAIL'}) 'existing infobase conversation, history and all six preferences survive identical reinstall' @{ conversations=@($st1.dets).Count; messageCount=$rec1[0]['count']; historyContainsMarker=($st1.hist -like "*$marker*"); preferencesPreserved=$prefsKept }
    } catch { Add-Result 'repeat_install_preserves_user_data' 'FAIL' $_.Exception.Message $null }
  } else { Add-Result 'repeat_install_preserves_user_data' 'FAIL' 'seed data unavailable' $null }

  # T3: upgrade using a disposable changed package fixture with updated checksum.
  $extractV2 = Join-Path $RunRoot 'package-v2'
  Copy-Item -LiteralPath $pkgRoot -Destination $extractV2 -Recurse -Force
  # Locate the copied package root containing tools/install/Install.ps1.
  $v2Install = @(Get-ChildItem -LiteralPath $extractV2 -Recurse -Filter 'Install.ps1' | Where-Object { $_.FullName -match '\\tools\\install\\Install\.ps1$' } | Select-Object -First 1)
  if ($v2Install.Count -eq 0) { throw 'Unable to locate v2 installer in upgrade fixture' }
  $pkgRootV2 = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $v2Install[0].FullName))
  $v2Config = Join-Path $pkgRootV2 'src\1c'
  $v2Rel = 'src/1c/CommonModules/VerityConversationCore/Ext/Module.bsl'
  $v2File = Join-Path $pkgRootV2 ($v2Rel -replace '/', '\')
  $comment = "`n// Stage 056 disposable upgrade fixture`n"
  [IO.File]::AppendAllText($v2File, $comment, (New-Object Text.UTF8Encoding($false)))
  $sumPathV2 = Join-Path $pkgRootV2 'SHA256SUMS.txt'
  $sumLines = @([IO.File]::ReadAllLines($sumPathV2, (New-Object Text.UTF8Encoding($false))))
  $updated = $false
  for ($i = 0; $i -lt $sumLines.Count; $i++) {
    if ($sumLines[$i] -match '^([0-9a-f]{64})  (.+)$' -and $matches[2] -eq $v2Rel) {
      $sumLines[$i] = (Get-FileSha256 $v2File) + '  ' + $v2Rel
      $updated = $true
    }
  }
  if (-not $updated) { throw 'Unable to update SHA256SUMS entry for upgrade fixture' }
  [IO.File]::WriteAllText($sumPathV2, (($sumLines -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false)))
  $v2ConfigHash = Get-TreeHash $v2Config
  $rU = Invoke-PsScript (Join-Path $pkgRootV2 'tools\install\Install.ps1') @('-InstallDir',$app,'-InfobaseDir',$base,'-SkipShortcut')
  $prevExists = Test-Path ($app + '.previous')
  $prevHash = if ($prevExists -and (Test-Path (Join-Path ($app + '.previous') 'src\1c'))) { Get-TreeHash (Join-Path ($app + '.previous') 'src\1c') } else { '' }
  $newHash = if (Test-Path (Join-Path $app 'src\1c')) { Get-TreeHash (Join-Path $app 'src\1c') } else { '' }
  $prevMarker = if ($prevExists) { (Get-Content (Join-Path ($app + '.previous') 'src\1c\CommonModules\VerityConversationCore\Ext\Module.bsl') -Raw -Encoding UTF8) -match 'Stage 056 disposable upgrade fixture' } else { $null }
  Add-Result 'upgrade_changed_package_creates_single_backup' $(if($rU.exit -eq 0 -and $prevExists -and $prevHash -eq $pkgConfigHash -and $newHash -eq $v2ConfigHash -and $prevMarker -eq $false){'PASS'}else{'FAIL'}) 'changed disposable package upgraded the deployment and created one .previous backup of the prior configuration' @{ exit=$rU.exit; previousBackupExists=$prevExists; backupMatchesPreviousConfig=($prevHash -eq $pkgConfigHash); deployedMatchesNewConfig=($newHash -eq $v2ConfigHash); backupContainsNewFixtureMarker=$prevMarker }
  if ($seed) {
    try {
      $stU = Get-State $base $seed.id
      $recU = @($stU.dets | Where-Object { $_.id -eq $seed.id })
      $prefsU = ($stU.prefs['ThemeMode'] -eq 'Calm' -and $stU.prefs['LanguageMode'] -eq 'Russian' -and $stU.prefs['CharacterVisibility'] -eq 'true' -and $stU.prefs['ReducedMotion'] -eq 'true' -and $stU.prefs['ShowTimestamps'] -eq 'true' -and $stU.prefs['ShowStatus'] -eq 'true')
      Add-Result 'upgrade_preserves_user_data' $(if($rU.exit -eq 0 -and $recU.Count -eq 1 -and $recU[0]['count'] -eq '2' -and $stU.hist -like "*$marker*" -and $prefsU -and @($stU.dets).Count -eq 1){'PASS'}else{'FAIL'}) 'existing conversation, message and preferences survived the configuration upgrade' @{ conversations=@($stU.dets).Count; messageCount=$recU[0]['count']; historyContainsMarker=($stU.hist -like "*$marker*"); preferencesPreserved=$prefsU }
    } catch { Add-Result 'upgrade_preserves_user_data' 'FAIL' $_.Exception.Message $null }
  } else { Add-Result 'upgrade_preserves_user_data' 'FAIL' 'seed data unavailable' $null }

  # T4: uninstall preserves the infobase, prior backup and unrelated paths.
  $r4 = Invoke-PsScript $uninstall @('-InstallDir',$app,'-InfobaseDir',$base,'-ShortcutPath',$lnk,'-PreservedRoot',$preservedRoot)
  $preservedDirs = @(Get-ChildItem -LiteralPath $preservedRoot -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'VERITY-ALISA-AI-Infobase-preserved-*' })
  $preservedBase = if ($preservedDirs.Count -eq 1) { Join-Path $preservedDirs[0].FullName '1Cv8.1CD' } else { '' }
  Add-Result 'uninstall_preserves_infobase_and_backup' $(if($r4.exit -eq 0 -and -not (Test-Path $app) -and -not (Test-Path $lnk) -and $preservedDirs.Count -eq 1 -and (Test-Path $preservedBase) -and (Test-Path ($app + '.previous')) -and (Test-Path (Join-Path $unrelated 'keep.txt'))){'PASS'}else{'FAIL'}) 'default uninstall removed app and matching shortcut, preserved recoverable infobase, .previous backup and unrelated directory' @{ exit=$r4.exit; appRemoved=(-not (Test-Path $app)); shortcutRemoved=(-not (Test-Path $lnk)); preservedInfobaseDirs=$preservedDirs.Count; preservedBaseExists=($preservedBase -and (Test-Path $preservedBase)); previousBackupRetained=(Test-Path ($app + '.previous')); unrelatedDirectoryIntact=(Test-Path (Join-Path $unrelated 'keep.txt')) }
  if ($preservedDirs.Count -eq 1 -and $seed) {
    try {
      $stP = Get-State $preservedDirs[0].FullName $seed.id
      $recP = @($stP.dets | Where-Object { $_.id -eq $seed.id })
      $prefsP = ($stP.prefs['ThemeMode'] -eq 'Calm' -and $stP.prefs['LanguageMode'] -eq 'Russian' -and $stP.prefs['CharacterVisibility'] -eq 'true' -and $stP.prefs['ReducedMotion'] -eq 'true')
      Add-Result 'preserved_infobase_data_readable' $(if($recP.Count -eq 1 -and $recP[0]['count'] -eq '2' -and $stP.hist -like "*$marker*" -and $prefsP){'PASS'}else{'FAIL'}) 'preserved infobase remains readable through COM with conversation, history and preferences intact' @{ conversations=@($stP.dets).Count; messageCount=$recP[0]['count']; historyContainsMarker=($stP.hist -like "*$marker*"); preferencesPreserved=$prefsP }
    } catch { Add-Result 'preserved_infobase_data_readable' 'FAIL' $_.Exception.Message $null }
  } else { Add-Result 'preserved_infobase_data_readable' 'FAIL' 'preserved infobase unavailable' $null }

  $decoy = Join-Path $RunRoot 'decoy-not-verity'
  [IO.Directory]::CreateDirectory($decoy) | Out-Null
  [IO.File]::WriteAllText((Join-Path $decoy 'keep.txt'), 'do not delete', (New-Object Text.UTF8Encoding($false)))
  $foreignLnk = Join-Path $desktopDir 'FOREIGN.lnk'
  $sh = New-Object -ComObject WScript.Shell
  $fsc = $sh.CreateShortcut($foreignLnk)
  $fsc.TargetPath = 'C:\Windows\System32\notepad.exe'
  $fsc.Save()
  $r4b = Invoke-PsScript $uninstall @('-InstallDir',$decoy,'-InfobaseDir',(Join-Path $RunRoot 'no-such-base'),'-ShortcutPath',$foreignLnk,'-PreservedRoot',$preservedRoot)
  Add-Result 'uninstall_refuses_unrelated_paths' $(if($r4b.exit -eq 0 -and (Test-Path (Join-Path $decoy 'keep.txt')) -and (Test-Path $foreignLnk) -and $r4b.output -match 'left untouched'){'PASS'}else{'FAIL'}) 'uninstall leaves a non-VERITY directory and an unrelated shortcut untouched' @{ exit=$r4b.exit; decoyIntact=(Test-Path (Join-Path $decoy 'keep.txt')); foreignShortcutIntact=(Test-Path $foreignLnk); leftUntouchedMessage=($r4b.output -match 'left untouched'); unrelatedDirectoryIntact=(Test-Path (Join-Path $unrelated 'keep.txt')) }

  # T5: reinstall with the restored preserved infobase preserves user data.
  $restored = $false
  if ($preservedDirs.Count -eq 1) {
    Move-Item -LiteralPath $preservedDirs[0].FullName -Destination $base
    $restored = Test-Path (Join-Path $base '1Cv8.1CD')
  }
  $r5 = Invoke-PsScript $install @('-InstallDir',$app,'-InfobaseDir',$base,'-ShortcutPath',$lnk)
  $hash5 = if (Test-Path (Join-Path $app 'src\1c')) { Get-TreeHash (Join-Path $app 'src\1c') } else { '' }
  $sc5 = Get-Shortcut $lnk
  $report5 = if (Test-Path (Join-Path $app 'install-report.txt')) { Get-Content (Join-Path $app 'install-report.txt') -Raw } else { '' }
  $reinstallDataOk = $false; $reinstallEvidence = @{}
  if ($restored -and $seed) {
    try {
      $st5 = Get-State $base $seed.id
      $rec5 = @($st5.dets | Where-Object { $_.id -eq $seed.id })
      $prefs5 = ($st5.prefs['ThemeMode'] -eq 'Calm' -and $st5.prefs['LanguageMode'] -eq 'Russian' -and $st5.prefs['CharacterVisibility'] -eq 'true' -and $st5.prefs['ReducedMotion'] -eq 'true')
      $reinstallDataOk = ($rec5.Count -eq 1 -and $rec5[0]['count'] -eq '2' -and $st5.hist -like "*$marker*" -and $prefs5 -and @($st5.dets).Count -eq 1)
      $reinstallEvidence = @{ conversations=@($st5.dets).Count; messageCount=$rec5[0]['count']; historyContainsMarker=($st5.hist -like "*$marker*"); preferencesPreserved=$prefs5 }
    } catch { $reinstallEvidence = @{ error=$_.Exception.Message } }
  }
  Add-Result 'reinstall_restores_preserved_user_data' $(if($r5.exit -eq 0 -and $restored -and $hash5 -eq $pkgConfigHash -and $sc5 -and $report5 -and $reinstallDataOk){'PASS'}else{'FAIL'}) 'reinstall over a restored preserved infobase recreated app and shortcut while keeping conversation and preferences' ($reinstallEvidence + @{ exit=$r5.exit; preservedBaseRestored=$restored; configMatches=$hash5 -eq $pkgConfigHash; shortcutCreated=($null -ne $sc5) })

  # T6: uninstall with recoverable infobase move, then clean reinstall.
  $r6 = Invoke-PsScript $uninstall @('-InstallDir',$app,'-InfobaseDir',$base,'-ShortcutPath',$lnk,'-PreservedRoot',$preservedRoot,'-ConfirmRemoveInfobase')
  $removedDirs = @(Get-ChildItem -LiteralPath $RunRoot -Directory -Filter 'base.removed-*' -ErrorAction SilentlyContinue)
  Add-Result 'uninstall_confirm_moves_infobase_recoverably' $(if($r6.exit -eq 0 -and -not (Test-Path $app) -and -not (Test-Path $lnk) -and -not (Test-Path $base) -and $removedDirs.Count -eq 1 -and (Test-Path (Join-Path $removedDirs[0].FullName '1Cv8.1CD')) -and (Test-Path (Join-Path $unrelated 'keep.txt'))){'PASS'}else{'FAIL'}) '-ConfirmRemoveInfobase removed the app and matching shortcut and moved the infobase to a recoverable base.removed-* directory' @{ exit=$r6.exit; appRemoved=(-not (Test-Path $app)); shortcutRemoved=(-not (Test-Path $lnk)); sourceInfobaseMoved=(-not (Test-Path $base)); removedInfobaseDirs=$removedDirs.Count; removedBaseExists=($removedDirs.Count -eq 1 -and (Test-Path (Join-Path $removedDirs[0].FullName '1Cv8.1CD'))); unrelatedDirectoryIntact=(Test-Path (Join-Path $unrelated 'keep.txt')) }

  $r7 = Invoke-PsScript $install @('-InstallDir',$app,'-InfobaseDir',$base,'-ShortcutPath',$lnk)
  $report7 = if (Test-Path (Join-Path $app 'install-report.txt')) { Get-Content (Join-Path $app 'install-report.txt') -Raw } else { '' }
  $hash7 = if (Test-Path (Join-Path $app 'src\1c')) { Get-TreeHash (Join-Path $app 'src\1c') } else { '' }
  $sc7 = Get-Shortcut $lnk
  $freshCount = -1
  try {
    $c = New-Object -ComObject V83.COMConnector
    $conn = $c.Connect('File="' + $base + '";')
    try { $freshDets = Parse-Records (B $conn 'VerityBridge_ListConversationsDetailed' @()); $freshCount = @($freshDets).Count } finally { Close-VerityConn $conn $c }
  } catch {}
  Add-Result 'reinstall_after_uninstall_clean' $(if($r7.exit -eq 0 -and $hash7 -eq $pkgConfigHash -and $sc7 -and $report7 -match '(?m)^LicenseState=owner-action-required$' -and $report7 -match '(?m)^BSLBridge=skipped$' -and $freshCount -eq 0 -and (Test-Path (Join-Path $unrelated 'keep.txt'))){'PASS'}else{'FAIL'}) 'reinstall after uninstall recreated app, clean infobase and shortcut with no prior conversations' @{ exit=$r7.exit; configMatches=($hash7 -eq $pkgConfigHash); shortcutCreated=($null -ne $sc7); conversationCount=$freshCount; licenseOwnerAction=($report7 -match '(?m)^LicenseState=owner-action-required$'); bslBridgeSkipped=($report7 -match '(?m)^BSLBridge=skipped$'); unrelatedDirectoryIntact=(Test-Path (Join-Path $unrelated 'keep.txt')) }

  # T7: package integrity, platform error and license diagnostics.
  $tamperExtract = Join-Path $RunRoot 'package-tampered'
  Copy-Item -LiteralPath $pkgRoot -Destination $tamperExtract -Recurse -Force
  $tamperInstall = @(Get-ChildItem -LiteralPath $tamperExtract -Recurse -Filter 'Install.ps1' | Where-Object { $_.FullName -match '\\tools\\install\\Install\.ps1$' } | Select-Object -First 1)[0].FullName
  $tamperRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $tamperInstall))
  [IO.File]::AppendAllText((Join-Path $tamperRoot 'README.md'), "`n<!-- disposable tamper test -->`n", (New-Object Text.UTF8Encoding($false)))
  $tamperApp = Join-Path $RunRoot 'tamper-app'
  $tamperBase = Join-Path $RunRoot 'tamper-base'
  $rt = Invoke-PsScript $tamperInstall @('-InstallDir',$tamperApp,'-InfobaseDir',$tamperBase,'-PlatformExe',$PlatformExe,'-SkipShortcut','-SkipDiagnostics')
  Add-Result 'checksum_mismatch_blocked' $(if($rt.exit -ne 0 -and $rt.output -match 'Checksum mismatch' -and -not (Test-Path $tamperApp) -and -not (Test-Path $tamperBase)){'PASS'}else{'FAIL'}) 'tampered package file was rejected before deployment; no app or infobase directory created' @{ exit=$rt.exit; checksumMismatchReported=($rt.output -match 'Checksum mismatch'); appCreated=(Test-Path $tamperApp); infobaseCreated=(Test-Path $tamperBase) }

  $badApp = Join-Path $RunRoot 'bad-platform-app'
  $badBase = Join-Path $RunRoot 'bad-platform-base'
  $rb = Invoke-PsScript $install @('-InstallDir',$badApp,'-InfobaseDir',$badBase,'-PlatformExe',(Join-Path $RunRoot 'missing.exe'),'-SkipShortcut','-SkipDiagnostics')
  Add-Result 'missing_platform_actionable_exit_2' $(if($rb.exit -eq 2 -and -not (Test-Path $badApp) -and -not (Test-Path $badBase) -and $rb.output -match 'does not point to a usable'){'PASS'}else{'FAIL'}) 'invalid explicit platform exits 2 with actionable message and creates nothing' @{ exit=$rb.exit; appCreated=(Test-Path $badApp); infobaseCreated=(Test-Path $badBase); actionableMessage=($rb.output -match 'does not point to a usable') }

  $diagDir = Join-Path $RunRoot 'diagnostics'
  [IO.Directory]::CreateDirectory($diagDir) | Out-Null
  $dg1 = Invoke-PsScript $diagnose @('-OutFile',(Join-Path $diagDir 'license-default.json'))
  $j1 = if (Test-Path (Join-Path $diagDir 'license-default.json')) { Get-Content (Join-Path $diagDir 'license-default.json') -Raw | ConvertFrom-Json } else { $null }
  $dg2 = Invoke-PsScript $diagnose @('-OutFile',(Join-Path $diagDir 'license-with-platform.json'),'-PlatformExe',$PlatformExe)
  $j2 = if (Test-Path (Join-Path $diagDir 'license-with-platform.json')) { Get-Content (Join-Path $diagDir 'license-with-platform.json') -Raw | ConvertFrom-Json } else { $null }
  $cred1 = if ($j1) { @($j1.findings | Where-Object { $_.check -eq 'credentials_bundled' })[0].value } else { $null }
  $prot1 = if ($j1) { @($j1.findings | Where-Object { $_.check -eq 'protection_dll_modified' })[0].value } else { $null }
  $hosts1 = if ($j1) { @($j1.findings | Where-Object { $_.check -eq 'hosts_redirects' })[0].value } else { $null }
  Add-Result 'license_diagnostics_default' $(if($dg1.exit -eq 0 -and $j1 -and $j1.state -eq 'owner-action-required' -and $cred1 -eq $false -and $prot1 -eq $false -and $hosts1 -eq $false){'PASS'}else{'FAIL'}) 'license diagnostic reports owner-action-required without credentials, protection changes or hosts redirects' @{ exit=$dg1.exit; state=$j1.state; credentialsBundled=$cred1; protectionDllModified=$prot1; hostsRedirects=$hosts1; platformInstalledOnDefaultPath=(@($j1.findings | Where-Object { $_.check -eq 'platform_installed' })[0].value) }
  $platformInstalled2 = if ($j2) { @($j2.findings | Where-Object { $_.check -eq 'platform_installed' })[0].value } else { $null }
  $clientVersion2 = if ($j2) { @($j2.findings | Where-Object { $_.check -eq 'client_version' })[0].value } else { $null }
  Add-Result 'license_diagnostics_explicit_platform' $(if($dg2.exit -eq 0 -and $platformInstalled2 -eq $true -and $clientVersion2 -like '8.3.27.*'){'PASS'}else{'FAIL'}) 'explicit -PlatformExe reports the locally installed 8.3.27.x platform without activating licensing' @{ exit=$dg2.exit; platformInstalled=$platformInstalled2; clientVersion=$clientVersion2 }

  $pkgTreeAfter = Get-TreeHash $pkgRoot
  Add-Result 'package_directory_not_modified' $(if($pkgTreeAfter -eq $pkgTreeBefore){'PASS'}else{'FAIL'}) 'installer, uninstaller and diagnostics did not write into the extracted package directory' @{ treeHashUnchanged=($pkgTreeAfter -eq $pkgTreeBefore) }
  Add-Result 'unrelated_directory_preserved_end_to_end' $(if((Test-Path (Join-Path $unrelated 'keep.txt')) -and ((Get-Content (Join-Path $unrelated 'keep.txt') -Raw) -eq 'unrelated user data - must survive')){'PASS'}else{'FAIL'}) 'unrelated directory and its user file survived the full install/upgrade/uninstall/reinstall lifecycle' @{ intact=(Test-Path (Join-Path $unrelated 'keep.txt')) }
} catch {
  Add-Result 'lifecycle_runner' 'FAIL' $_.Exception.Message $null
} finally {
  if (Test-Path -LiteralPath $RunRoot) { try { [IO.Directory]::Delete($RunRoot, $true) } catch {} }
}

$summary = [pscustomobject][ordered]@{
  timestamp = (Get-Date -Format o)
  package = $packageName
  packageSha256 = $packageHash
  platformVersion = '8.3.27.1859'
  totals = [pscustomobject][ordered]@{
    PASS = @($results | Where-Object { $_.status -eq 'PASS' }).Count
    FAIL = @($results | Where-Object { $_.status -eq 'FAIL' }).Count
  }
  tests = @($results.ToArray())
}
if (-not [string]::IsNullOrWhiteSpace($OutFile)) {
  [IO.Directory]::CreateDirectory((Split-Path -Parent ([IO.Path]::GetFullPath($OutFile)))) | Out-Null
  [IO.File]::WriteAllText([IO.Path]::GetFullPath($OutFile), (($summary | ConvertTo-Json -Depth 8) -replace "`r`n","`n"), (New-Object Text.UTF8Encoding($false)))
}
foreach ($r in $results) { "$($r.status)`t$($r.name) | $($r.detail)" }
"TOTALS pass=$($summary.totals.PASS) fail=$($summary.totals.FAIL)"
if ($summary.totals.FAIL -gt 0) { exit 1 }
exit 0
