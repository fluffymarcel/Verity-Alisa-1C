<#
.SYNOPSIS
  Verifies a VERITY ALISA AI public source package against the Stage 053 distribution rules.
.DESCRIPTION
  Checks archive structure, checksums, manifest integrity, no-artwork policy,
  absence of platform/installer payloads, private/local artifacts and secrets,
  documentation presence, XML well-formedness and PowerShell syntax.
  Exit code 0 means every check passed. Exit code 1 means at least one check failed.
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][string]$Package,
  [string]$OutFile = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$checks = New-Object System.Collections.Generic.List[object]
function Add-Check([string]$Name, [bool]$Ok, [string]$Detail) {
  $script:checks.Add([pscustomobject][ordered]@{ name=$Name; status=$(if($Ok){'PASS'}else{'FAIL'}); detail=$Detail })
}
function Get-Sha256([string]$Path) {
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

$zipPath = (Resolve-Path -LiteralPath $Package).Path
$packageHash = Get-Sha256 $zipPath
$packageBytes = (Get-Item -LiteralPath $zipPath).Length
$extract = Join-Path $env:TEMP ("verity-package-verify-" + [guid]::NewGuid().ToString('N'))
[System.IO.Directory]::CreateDirectory($extract) | Out-Null
try {
  $zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
  try {
    $entries = @($zip.Entries)
    $names = @($entries | ForEach-Object { $_.FullName })
    Add-Check 'archive_nonempty' ($entries.Count -gt 0) ("entries=" + $entries.Count)
    $dirEntries = @($entries | Where-Object { $_.FullName.EndsWith('/') -or $_.FullName.EndsWith('\') })
    Add-Check 'archive_no_directory_entries' ($dirEntries.Count -eq 0) ("directoryEntries=" + $dirEntries.Count)
    $badNames = @($names | Where-Object { $_ -match '\\' -or $_ -match '(^|/)\.\.(/|$)' -or $_ -match '^/' -or $_ -notmatch '^[^/]+/.+' })
    Add-Check 'archive_safe_entry_names' ($badNames.Count -eq 0) ($badNames -join ', ')
    $dupes = @($names | Group-Object | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name })
    Add-Check 'archive_no_duplicate_entries' ($dupes.Count -eq 0) ($dupes -join ', ')
    $prefixes = @($names | ForEach-Object { ($_ -split '/')[0] } | Sort-Object -Unique)
    Add-Check 'archive_single_top_level_directory' ($prefixes.Count -eq 1) ($prefixes -join ', ')
    $sorted = @($names | Sort-Object)
    Add-Check 'archive_entries_sorted' (($names -join "`n") -eq ($sorted -join "`n")) 'deterministic sorted order'
    $times = @($entries | ForEach-Object { $_.LastWriteTime.ToString('o') } | Sort-Object -Unique)
    Add-Check 'archive_fixed_entry_timestamp' ($times.Count -eq 1) ($times -join ', ')

    foreach ($e in $entries) {
      $parts = @($e.FullName -split '/')
      $relParts = @($parts | Select-Object -Skip 1)
      $rel = ($relParts -join '/')
      $dest = Join-Path $extract ($rel -replace '/', '\')
      [System.IO.Directory]::CreateDirectory((Split-Path -Parent $dest)) | Out-Null
      $in = $e.Open()
      $out = [System.IO.File]::Open($dest, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
      try { $in.CopyTo($out) } finally { $in.Dispose(); $out.Dispose() }
    }
  } finally {
    $zip.Dispose()
  }

  $all = @(Get-ChildItem -LiteralPath $extract -Recurse -File | ForEach-Object { $_.FullName.Substring($extract.TrimEnd('\').Length).TrimStart('\') -replace '\\','/' } | Sort-Object)
  $allSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
  foreach ($f in $all) { [void]$allSet.Add($f) }
  function Has-File([string]$Rel) { return $allSet.Contains($Rel) }

  $required = @(
    'README.md','INSTALL.md','CHANGELOG.md','CONTRIBUTING.md','SECURITY.md','THIRD_PARTY_NOTICES.md',
    'docs/INSTALLATION.md','docs/BUILDING.md','docs/DISTRIBUTION.md','docs/ROADMAP.md',
    'docs/RELEASE_NOTES_0.1.3_PREVIEW.md','docs/RELEASE_NOTES_0.1.2_PREVIEW.md','docs/RELEASE_NOTES_0.1.0_PREVIEW.md','docs/OPTIONAL_ARTWORK_PACK.md','docs/PREVIEW_READINESS_CHECKLIST.md','reports/PUBLIC_DISTRIBUTION_AUDIT.md',
    'reports/PROJECT_LICENSE_DECISION.md','reports/ARTWORK_RIGHTS_REGISTER.md',
    'src/1c/Configuration.xml','tools/install/Install.ps1','tools/install/Uninstall.ps1',
    'tools/install/Diagnose-License.ps1','tools/install/README.md',
    'tools/package/New-PublicSourcePackage.ps1','tools/package/Verify-PublicSourcePackage.ps1','tools/package/README.md',
    'tools/assets/Validate-OptionalAssetPack.ps1','tools/assets/README.md','tests/native/Verify-ArtworkFreeRuntime.ps1','tests/native/Verify-OptionalAssetPack.ps1',
    'PUBLIC_PACKAGE_MANIFEST.json','SHA256SUMS.txt'
  )
  $missing = @($required | Where-Object { -not (Has-File $_) })
  Add-Check 'required_files_present' ($missing.Count -eq 0) ($missing -join ', ')

  $licenseFiles = @($all | Where-Object { (Split-Path -Leaf $_) -match '(?i)^(LICENSE|COPYING|NOTICE)(\..*)?$' })
  Add-Check 'no_license_file_invented' ($licenseFiles.Count -eq 0) ($licenseFiles -join ', ')

  $forbiddenExt = @('.png','.ico','.jpg','.jpeg','.gif','.webp','.bmp','.tif','.tiff','.exe','.dll','.msi','.cab','.msp','.zip','.7z','.1cd','.1cl','.cf','.cfu','.epf','.erf','.dt','.log','.lnk','.pfx','.p12','.key')
  $forbidden = @($all | Where-Object { $forbiddenExt -contains ([System.IO.Path]::GetExtension($_).ToLowerInvariant()) })
  Add-Check 'no_binary_or_stock_payloads' ($forbidden.Count -eq 0) ($forbidden -join ', ')

  $artworkLayer = @($all | Where-Object { $_ -match '^src/1c/CommonPictures/[^/]+/Ext/Picture(\.xml|/.*)$' })
  Add-Check 'no_1c_picture_payloads' ($artworkLayer.Count -eq 0) ($artworkLayer -join ', ')
  $pictureFiles = @($all | Where-Object { $_ -match '(?i)/Ext/Picture' })
  Add-Check 'no_picture_layer_files' ($pictureFiles.Count -eq 0) ($pictureFiles -join ', ')

  $commonPictures = @('VerityMascot','VerityExpressionIdle','VerityExpressionHappy','VerityExpressionSmug','VerityExpressionConfused','VerityExpressionSuspicious','VerityExpressionOffended','VerityExpressionEvilGrin','VerityExpressionWholesome','VerityExpressionSleepy','VerityExpressionChaos','VerityExpressionGenius','VerityExpressionShocked')
  $cpMissing = @($commonPictures | Where-Object { -not (Has-File "src/1c/CommonPictures/$_.xml") })
  Add-Check 'common_picture_metadata_present' ($cpMissing.Count -eq 0) ($cpMissing -join ', ')

  $forbiddenPaths = @($all | Where-Object { $_ -match '(?i)(^|/)(\.git|node_modules|target|dist|release|\.private-build|runtime-verification|old|active|prompts|Installer)(/|$)' -or ($_ -match '^tests/' -and $_ -notmatch '^tests/native/(Verify-ArtworkFreeRuntime|Verify-OptionalAssetPack)\.ps1$') })
  Add-Check 'no_private_or_machine_artifact_directories' ($forbiddenPaths.Count -eq 0) ($forbiddenPaths -join ', ')

  $machinePattern = '(?i)(' + ('D:\\Windows-' + 'Lib') + '|' + ('C:\\Users\\' + 'roman') + '|' + ('1C-' + 'Infobases') + '|' + ('AppData\\Local\\Temp\\' + 'opencode') + '|' + ('\.private-' + 'build\\') + ')'
  $secretPattern = '(?i)(sk-[A-Za-z0-9]{24,}|ghp_[A-Za-z0-9]{24,}|api[_-]?key\s*[:=]\s*["'']?[A-Za-z0-9]{16,})'
  $textExt = @('.md','.bsl','.xml','.ps1','.yml','.yaml','.jsonc','.json','.toml','.rs','.ts','.svelte','.css','.html','.csv','.txt','.tsx','.js','.mjs')
  $machineHits = @(); $secretHits = @()
  foreach ($rel in $all) {
    if ($textExt -notcontains ([System.IO.Path]::GetExtension($rel).ToLowerInvariant())) { continue }
    $p = Join-Path $extract ($rel -replace '/', '\')
    $raw = [System.IO.File]::ReadAllText($p, (New-Object System.Text.UTF8Encoding($false)))
    if ($raw -match $machinePattern) { $machineHits += $rel }
    if ($raw -match $secretPattern) { $secretHits += $rel }
  }
  Add-Check 'no_machine_specific_paths' ($machineHits.Count -eq 0) ($machineHits -join ', ')
  Add-Check 'no_secret_patterns' ($secretHits.Count -eq 0) ($secretHits -join ', ')

  $sumPath = Join-Path $extract 'SHA256SUMS.txt'
  $sumText = [System.IO.File]::ReadAllText($sumPath, (New-Object System.Text.UTF8Encoding($false)))
  $sumHasCr = $sumText.Contains("`r")
  $sumLines = @($sumText -split "`n" | Where-Object { $_ -ne '' })
  $sumMap = @{}
  $sumMalformed = @()
  foreach ($line in $sumLines) {
    if ($line -notmatch '^([0-9a-f]{64})  (.+)$') { $sumMalformed += $line; continue }
    $rel = $matches[2]
    if ($sumMap.ContainsKey($rel)) { $sumMalformed += "duplicate:$rel" }
    $sumMap[$rel] = $matches[1]
  }
  Add-Check 'checksums_format' (($sumMalformed.Count -eq 0) -and (-not $sumHasCr)) (($sumMalformed -join ', ') + $(if($sumHasCr){'; CRLF found'}else{''}))
  $expectedSumFiles = @($all | Where-Object { $_ -ne 'SHA256SUMS.txt' } | Sort-Object)
  $sumMissing = @($expectedSumFiles | Where-Object { -not $sumMap.ContainsKey($_) })
  $sumExtra = @($sumMap.Keys | Where-Object { $expectedSumFiles -notcontains $_ })
  Add-Check 'checksums_cover_all_files' (($sumMissing.Count -eq 0) -and ($sumExtra.Count -eq 0)) ("missing=" + ($sumMissing -join ',') + "; extra=" + ($sumExtra -join ','))
  $sumMismatch = @()
  foreach ($rel in $sumMap.Keys) {
    $p = Join-Path $extract ($rel -replace '/', '\')
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { $sumMismatch += "$rel missing"; continue }
    if ((Get-Sha256 $p) -ne $sumMap[$rel]) { $sumMismatch += $rel }
  }
  Add-Check 'checksums_match_content' ($sumMismatch.Count -eq 0) ($sumMismatch -join ', ')

  $manifestPath = Join-Path $extract 'PUBLIC_PACKAGE_MANIFEST.json'
  try {
    $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $manifestOk = ($manifest.schema -eq 1) -and ($manifest.package -eq 'VERITY-ALISA-AI-public-source') -and ($manifest.status -eq 'prepared-not-published') -and ($manifest.codeLicense -eq 'no-license-granted-see-docs-DISTRIBUTION-md') -and ($manifest.artwork -eq 'excluded-pending-redistribution-rights-review')
    Add-Check 'manifest_metadata' $manifestOk ("schema=$($manifest.schema); status=$($manifest.status); license=$($manifest.codeLicense); artwork=$($manifest.artwork)")
    $manifestPaths = @($manifest.files | ForEach-Object { $_.path })
    $expectedManifest = @($all | Where-Object { $_ -ne 'PUBLIC_PACKAGE_MANIFEST.json' -and $_ -ne 'SHA256SUMS.txt' } | Sort-Object)
    $manifestMissing = @($expectedManifest | Where-Object { $manifestPaths -notcontains $_ })
    $manifestExtra = @($manifestPaths | Where-Object { $expectedManifest -notcontains $_ })
    Add-Check 'manifest_file_list' (($manifestMissing.Count -eq 0) -and ($manifestExtra.Count -eq 0)) ("missing=" + ($manifestMissing -join ',') + "; extra=" + ($manifestExtra -join ','))
    $manifestMismatch = @()
    foreach ($rec in @($manifest.files)) {
      $p = Join-Path $extract ($rec.path -replace '/', '\')
      if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { $manifestMismatch += "$($rec.path) missing"; continue }
      if ((Get-Item -LiteralPath $p).Length -ne [long]$rec.bytes) { $manifestMismatch += "$($rec.path) size" }
      if ((Get-Sha256 $p) -ne $rec.sha256) { $manifestMismatch += "$($rec.path) hash" }
    }
    Add-Check 'manifest_file_hashes' ($manifestMismatch.Count -eq 0) ($manifestMismatch -join ', ')
  } catch {
    Add-Check 'manifest_parse' $false $_.Exception.Message
  }

  $badXml = @()
  foreach ($rel in @($all | Where-Object { $_.ToLowerInvariant().EndsWith('.xml') })) {
    try { [xml](Get-Content -LiteralPath (Join-Path $extract ($rel -replace '/', '\')) -Raw -Encoding UTF8) | Out-Null }
    catch { $badXml += $rel }
  }
  Add-Check 'xml_well_formed' ($badXml.Count -eq 0) ($badXml -join ', ')

  $badPs = @()
  foreach ($rel in @($all | Where-Object { $_.ToLowerInvariant().EndsWith('.ps1') })) {
    $errs = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $extract ($rel -replace '/', '\')), [ref]$null, [ref]$errs)
    if (@($errs).Count -gt 0) { $badPs += $rel }
  }
  Add-Check 'powershell_syntax' ($badPs.Count -eq 0) ($badPs -join ', ')

  $installerText = [System.IO.File]::ReadAllText((Join-Path $extract 'tools\install\Install.ps1'), (New-Object System.Text.UTF8Encoding($false)))
  $installerSafe = ($installerText -notmatch '(?i)Installer\\setup\.exe|Invoke-WebRequest|Start-BitsTransfer|DownloadFile|https?://')
  Add-Check 'installer_no_bundled_setup_or_download' $installerSafe 'no installer payload or download logic in public Install.ps1'

  $readme = [System.IO.File]::ReadAllText((Join-Path $extract 'README.md'), (New-Object System.Text.UTF8Encoding($false)))
  Add-Check 'readme_preview_and_native_scope' (($readme -match '(?i)preview|experimental') -and ($readme -match '(?i)native 1C') -and ($readme -match '(?i)not a standalone replacement')) 'README states Preview status and native 1C companion scope'

  $fail = @($checks | Where-Object { $_.status -eq 'FAIL' })
  $result = [pscustomobject][ordered]@{
    timestamp = (Get-Date -Format o)
    package = $zipPath
    packageSha256 = $packageHash
    packageBytes = $packageBytes
    summary = [pscustomobject][ordered]@{ PASS=@($checks.ToArray() | Where-Object { $_.status -eq 'PASS' }).Count; FAIL=$fail.Count }
    checks = @($checks.ToArray())
  }
  if (-not [string]::IsNullOrWhiteSpace($OutFile)) {
    [System.IO.Directory]::CreateDirectory((Split-Path -Parent ([System.IO.Path]::GetFullPath($OutFile)))) | Out-Null
    [System.IO.File]::WriteAllText([System.IO.Path]::GetFullPath($OutFile), (($result | ConvertTo-Json -Depth 8) -replace "`r`n","`n"), (New-Object System.Text.UTF8Encoding($false)))
  }
  $result.summary | Format-List | Out-String
  $checks | ForEach-Object { "$($_.status) $($_.name) | $($_.detail)" }
  if ($fail.Count -gt 0) { exit 1 }
  exit 0
} finally {
  if (Test-Path -LiteralPath $extract) { [System.IO.Directory]::Delete($extract, $true) }
}
