<#
.SYNOPSIS
  Builds the deterministic source-only public package for VERITY ALISA AI.
.DESCRIPTION
  Packages tracked repository files after applying the Stage 053 public distribution
  rules: no 1C platform/installer payloads, no private bundles, no local infobases,
  no runtime logs, no machine-specific paths, and no artwork/icon binaries or 1C
  picture payloads pending redistribution-rights review.
  The resulting ZIP uses sorted entries, a single top-level directory and a fixed
  timestamp so repeated builds from identical inputs produce identical bytes.
#>
[CmdletBinding()]
param(
  [string]$Root = '',
  [string]$OutputPath = '',
  [string]$Version = '0.1.3-preview',
  [string]$SourceDate = '2026-12-23T00:00:00Z'
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
if ([string]::IsNullOrWhiteSpace($Root)) {
  $Root = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))
}
$Root = (Resolve-Path -LiteralPath $Root).Path
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
  $OutputPath = Join-Path $Root ("dist\VERITY-ALISA-AI-v{0}-source.zip" -f $Version)
}
$OutputPath = [System.IO.Path]::GetFullPath($OutputPath)
$outputDir = Split-Path -Parent $OutputPath
[System.IO.Directory]::CreateDirectory($outputDir) | Out-Null

$exclusionRules = @(
  [pscustomobject]@{ Reason='artwork/icon binary omitted pending redistribution-rights review'; Pattern='\.(png|ico|jpe?g|gif|webp|bmp|tiff?)$' }
  [pscustomobject]@{ Reason='1C CommonPicture payload omitted for no-artwork configuration mode'; Pattern='^src/1c/CommonPictures/[^/]+/Ext/Picture(\.xml|/.*)$' }
  [pscustomobject]@{ Reason='runtime verification logs and screenshots omitted'; Pattern='^reports/runtime-verification/' }
  [pscustomobject]@{ Reason='internal release/project/environment reports omitted'; Pattern='^reports/(?!ASSET_REGISTER\.md$|PUBLIC_DISTRIBUTION_AUDIT\.md$|PROJECT_LICENSE_DECISION\.md$|ARTWORK_RIGHTS_REGISTER\.md$).*$' }
  [pscustomobject]@{ Reason='environment-specific bootstrap and prompt files omitted'; Pattern='^(CODEX_BOOTSTRAP_AND_EXECUTE\.md|CODEX_FIRST_MESSAGE\.md|START_WITH_CODEX\.md|Initialize-VerityProject\.ps1|Install-VerityPrompt\.ps1|VERITY_PROMPT_001_ENVIRONMENT_AUDIT\.md|tools/(Initialize-VerityProject|Install-VerityPrompt|Start-VerityCodex|Inspect-Verity1CEnvironment|Sync-Verity1C)\.ps1)$' }
  [pscustomobject]@{ Reason='machine-bound native test harness omitted'; Pattern='^tests/(?!native/(Verify-ArtworkFreeRuntime|Verify-OptionalAssetPack)\.ps1$).*' }
  [pscustomobject]@{ Reason='repository automation, agent metadata and internal planning omitted'; Pattern='^(\.github/.*|\.gitignore$|AGENTS\.md|PACKAGE_MANIFEST\.json|active/.*|old/.*|prompts/.*|docs/INDEX\.md|docs/CODEX_WORKFLOW\.md|docs/ADR/0002-private-1c-offline-bundle\.md|tools/validate-repo\.ps1)$' }
)

function Get-Sha256([string]$Path) {
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Write-Utf8Lf([string]$Path, [string]$Text) {
  $normalized = $Text -replace "`r`n", "`n" -replace "`r", "`n"
  [System.IO.File]::WriteAllText($Path, $normalized, (New-Object System.Text.UTF8Encoding($false)))
}

$tracked = @(& git -C $Root ls-files)
if ($LASTEXITCODE -ne 0 -or $tracked.Count -eq 0) { throw 'Unable to enumerate tracked files with git ls-files' }
$tracked = @($tracked | Where-Object { $_ } | Sort-Object -Unique)

$included = New-Object System.Collections.Generic.List[string]
$omitted = New-Object System.Collections.Generic.List[object]
foreach ($rel in $tracked) {
  $reason = ''
  foreach ($rule in $exclusionRules) {
    if ($rel -match $rule.Pattern) { $reason = $rule.Reason; break }
  }
  if ($reason) {
    $omitted.Add([pscustomobject]@{ path=$rel; reason=$reason })
  } else {
    $included.Add($rel)
  }
}

$machinePattern = '(?i)(' + ('D:\\Windows-' + 'Lib') + '|' + ('C:\\Users\\' + 'roman') + '|' + ('1C-' + 'Infobases') + '|' + ('AppData\\Local\\Temp\\' + 'opencode') + '|' + ('\.private-' + 'build\\') + ')'
$secretPattern = '(?i)(sk-[A-Za-z0-9]{24,}|ghp_[A-Za-z0-9]{24,}|api[_-]?key\s*[:=]\s*["'']?[A-Za-z0-9]{16,})'
$textExt = @('.md','.bsl','.xml','.ps1','.yml','.yaml','.jsonc','.json','.toml','.rs','.ts','.svelte','.css','.html','.csv','.txt','.tsx','.js','.mjs')
$blockedReason = @{}
foreach ($rel in $included) {
  $src = Join-Path $Root ($rel -replace '/', '\')
  if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { throw "Tracked file is missing on disk: $rel" }
  $ext = [System.IO.Path]::GetExtension($rel).ToLowerInvariant()
  if ($textExt -contains $ext) {
    $raw = [System.IO.File]::ReadAllText($src, (New-Object System.Text.UTF8Encoding($false)))
    if ($raw -match $machinePattern) { $blockedReason[$rel] = 'machine-specific path detected' }
    if ($raw -match $secretPattern) { $blockedReason[$rel] = 'possible secret pattern detected' }
  }
}
if ($blockedReason.Count -gt 0) {
  $detail = ($blockedReason.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name): $($_.Value)" }) -join '; '
  throw "Refusing to build public package because included files failed hygiene checks: $detail"
}

$stage = Join-Path $env:TEMP ("verity-source-stage-" + [guid]::NewGuid().ToString('N'))
[System.IO.Directory]::CreateDirectory($stage) | Out-Null
try {
  foreach ($rel in $included) {
    $src = Join-Path $Root ($rel -replace '/', '\')
    $dst = Join-Path $stage ($rel -replace '/', '\')
    [System.IO.Directory]::CreateDirectory((Split-Path -Parent $dst)) | Out-Null
    $ext = [System.IO.Path]::GetExtension($rel).ToLowerInvariant()
    if ($textExt -contains $ext) {
      # Normalize line endings so package bytes are identical across Git autocrlf checkouts.
      $raw = [System.IO.File]::ReadAllText($src, (New-Object System.Text.UTF8Encoding($false)))
      $normalized = $raw -replace "`r`n", "`n" -replace "`r", "`n"
      [System.IO.File]::WriteAllText($dst, $normalized, (New-Object System.Text.UTF8Encoding($false)))
    } else {
      Copy-Item -LiteralPath $src -Destination $dst -Force
    }
  }

  $fileRecords = New-Object System.Collections.Generic.List[object]
  foreach ($rel in $included) {
    $p = Join-Path $stage ($rel -replace '/', '\')
    $fi = Get-Item -LiteralPath $p
    $fileRecords.Add([pscustomobject][ordered]@{ path=$rel; bytes=$fi.Length; sha256=(Get-Sha256 $p) })
  }

  $omitSummary = New-Object System.Collections.Generic.List[object]
  foreach ($g in ($omitted | Group-Object reason | Sort-Object Name)) {
    $omitSummary.Add([pscustomobject][ordered]@{ reason=$g.Name; count=$g.Count })
  }
  $totalBytes = 0
  foreach ($r in $fileRecords) { $totalBytes += $r.bytes }

  $manifest = [pscustomobject][ordered]@{
    schema = 1
    package = 'VERITY-ALISA-AI-public-source'
    version = $Version
    sourceDate = $SourceDate
    status = 'prepared-not-published'
    codeLicense = 'no-license-granted-see-docs-DISTRIBUTION-md'
    artwork = 'excluded-pending-redistribution-rights-review'
    fileCount = $fileRecords.Count
    totalBytes = $totalBytes
    files = @($fileRecords.ToArray())
    omittedSummary = @($omitSummary.ToArray())
    omittedFileCount = $omitted.Count
  }
  $manifestPath = Join-Path $stage 'PUBLIC_PACKAGE_MANIFEST.json'
  $manifestJson = $manifest | ConvertTo-Json -Depth 8
  Write-Utf8Lf $manifestPath $manifestJson

  $allStageFiles = @()
  $allStageFiles += $included
  $allStageFiles += 'PUBLIC_PACKAGE_MANIFEST.json'
  $allStageFiles = @($allStageFiles | Sort-Object -Unique)
  $sumLines = New-Object System.Collections.Generic.List[string]
  foreach ($rel in $allStageFiles) {
    $p = Join-Path $stage ($rel -replace '/', '\')
    $sumLines.Add(((Get-Sha256 $p) + '  ' + $rel))
  }
  $sumPath = Join-Path $stage 'SHA256SUMS.txt'
  Write-Utf8Lf $sumPath (($sumLines -join "`n") + "`n")

  $zipFiles = @($allStageFiles + 'SHA256SUMS.txt' | Sort-Object -Unique)
  $prefix = "VERITY-ALISA-AI-v$Version-source"
  $timestamp = [DateTimeOffset]::Parse($SourceDate, [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::AssumeUniversal)
  if (Test-Path -LiteralPath $OutputPath) { [System.IO.File]::Delete($OutputPath) }
  $zip = [System.IO.Compression.ZipFile]::Open($OutputPath, [System.IO.Compression.ZipArchiveMode]::Create)
  try {
    foreach ($rel in $zipFiles) {
      $entryName = "$prefix/$rel"
      $entry = $zip.CreateEntry($entryName, [System.IO.Compression.CompressionLevel]::Optimal)
      $entry.LastWriteTime = $timestamp
      $src = Join-Path $stage ($rel -replace '/', '\')
      $out = $entry.Open()
      $in = [System.IO.File]::OpenRead($src)
      try { $in.CopyTo($out) } finally { $in.Dispose(); $out.Dispose() }
    }
  } finally {
    $zip.Dispose()
  }

  $zipHash = Get-Sha256 $OutputPath
  $zipInfo = Get-Item -LiteralPath $OutputPath
  $result = [pscustomobject][ordered]@{
    package = $OutputPath
    sha256 = $zipHash
    bytes = $zipInfo.Length
    entryCount = @($zipFiles).Count
    includedFiles = $included.Count
    generatedMetadataFiles = 2
    omittedFiles = $omitted.Count
    prefix = $prefix
    version = $Version
    sourceDate = $SourceDate
  }
  $result | ConvertTo-Json -Depth 4
} finally {
  if (Test-Path -LiteralPath $stage) { [System.IO.Directory]::Delete($stage, $true) }
}
