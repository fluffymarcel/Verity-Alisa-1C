<#
.SYNOPSIS
  Validates a future owner-approved VERITY artwork package without installing it.
.DESCRIPTION
  Validates a ZIP or extracted directory containing manifest.json, SHA256SUMS.txt,
  and exactly the 26 1C CommonPicture XML/PNG payload files. Rights status must
  be VERIFIED in the manifest. This command never downloads, activates or changes
  a configuration or infobase.
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][string]$PackagePath,
  [string]$OutFile = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$checks = New-Object System.Collections.Generic.List[object]
function Add-Check([string]$Name,[bool]$Ok,[string]$Detail){$checks.Add([pscustomobject][ordered]@{name=$Name;status=$(if($Ok){'PASS'}else{'FAIL'});detail=$Detail})}
function Hash([string]$Path){(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()}
$work=$null;$owned=$false
try {
  $resolved=(Resolve-Path -LiteralPath $PackagePath).Path
  if(Test-Path -LiteralPath $resolved -PathType Container){$work=$resolved}
  else {
    $work=Join-Path $env:TEMP ('verity-artwork-validate-'+[guid]::NewGuid().ToString('N')); [IO.Directory]::CreateDirectory($work)|Out-Null; $owned=$true
    $zip=[IO.Compression.ZipFile]::OpenRead($resolved)
    try {
      foreach($entry in @($zip.Entries)){
        if($entry.FullName -match '\\|(^|/)\.\.(/|$)|^/'){throw "Unsafe asset package entry: $($entry.FullName)"}
        if($entry.FullName.EndsWith('/')){continue}
        $dst=Join-Path $work ($entry.FullName -replace '/', '\'); [IO.Directory]::CreateDirectory((Split-Path -Parent $dst))|Out-Null
        $input=$entry.Open();$output=[IO.File]::Open($dst,[IO.FileMode]::Create)
        try{$input.CopyTo($output)}finally{$input.Dispose();$output.Dispose()}
      }
    }finally{$zip.Dispose()}
  }
  $manifestPath=Join-Path $work 'manifest.json';$sumsPath=Join-Path $work 'SHA256SUMS.txt'
  Add-Check 'manifest_present' (Test-Path $manifestPath) 'manifest.json'
  Add-Check 'checksums_present' (Test-Path $sumsPath) 'SHA256SUMS.txt'
  if(-not (Test-Path $manifestPath) -or -not (Test-Path $sumsPath)){throw 'Required asset package metadata is missing'}
  $manifest=Get-Content $manifestPath -Raw -Encoding UTF8|ConvertFrom-Json
  Add-Check 'manifest_schema' ($manifest.schema -eq 1 -and $manifest.packageType -eq 'verity-artwork') "schema=$($manifest.schema); type=$($manifest.packageType)"
  if($manifest.schema -ne 1 -or $manifest.packageType -ne 'verity-artwork'){throw 'Unsupported artwork manifest schema or package type'}
  if($manifest.schema -ne 1 -or $manifest.packageType -ne 'verity-artwork'){throw 'Unsupported artwork manifest schema or package type'}
  Add-Check 'rights_verified' ($manifest.rightsStatus -eq 'VERIFIED' -and -not [string]::IsNullOrWhiteSpace([string]$manifest.permissionEvidence)) "rightsStatus=$($manifest.rightsStatus)"
  if($manifest.rightsStatus -ne 'VERIFIED' -or [string]::IsNullOrWhiteSpace([string]$manifest.permissionEvidence)){throw 'Artwork permission evidence is not VERIFIED'}
  $names=@('VerityMascot','VerityExpressionIdle','VerityExpressionHappy','VerityExpressionSmug','VerityExpressionConfused','VerityExpressionSuspicious','VerityExpressionOffended','VerityExpressionEvilGrin','VerityExpressionWholesome','VerityExpressionSleepy','VerityExpressionChaos','VerityExpressionGenius','VerityExpressionShocked')
  $expected=@();foreach($n in $names){$expected+="payload/src/1c/CommonPictures/$n/Ext/Picture.xml";$expected+="payload/src/1c/CommonPictures/$n/Ext/Picture/Picture.png"}
  $actual=@(Get-ChildItem $work -Recurse -File|%{$_.FullName.Substring($work.TrimEnd('\').Length).TrimStart('\') -replace '\\','/'}|?{$_ -notin @('manifest.json','SHA256SUMS.txt')}|Sort-Object)
  $missing=@($expected|?{$actual -notcontains $_});$extra=@($actual|?{$expected -notcontains $_})
  Add-Check 'exact_payload_file_set' ($missing.Count -eq 0 -and $extra.Count -eq 0) "missing=$($missing -join ','); extra=$($extra -join ',')"
  $assetMap=@{};foreach($a in @($manifest.assets)){$assetMap[[string]$a.path]=$a}
  $manifestMissing=@($expected|?{-not $assetMap.ContainsKey($_)});$manifestExtra=@($assetMap.Keys|?{$expected -notcontains $_})
  Add-Check 'manifest_asset_set' ($manifestMissing.Count -eq 0 -and $manifestExtra.Count -eq 0) "missing=$($manifestMissing -join ','); extra=$($manifestExtra -join ',')"
  if($missing.Count -gt 0 -or $extra.Count -gt 0 -or $manifestMissing.Count -gt 0 -or $manifestExtra.Count -gt 0){throw 'Artwork package file set does not match the required payload'}
  $bad=@();foreach($rel in $expected){$p=Join-Path $work ($rel -replace '/', '\');if(-not(Test-Path $p)){continue};$a=$assetMap[$rel];$h=Hash $p;if($h -ne [string]$a.sha256 -or (Get-Item $p).Length -ne [long]$a.bytes){$bad+="$rel hash/size"};if($rel.EndsWith('.xml')){try{[xml](Get-Content $p -Raw -Encoding UTF8)|Out-Null}catch{$bad+="$rel invalid-xml"}}else{try{Add-Type -AssemblyName System.Drawing;$im=[Drawing.Image]::FromFile($p);if($im.Width -ne 128 -or $im.Height -ne 128){$bad+="$rel dimensions=$($im.Width)x$($im.Height)"};$im.Dispose()}catch{$bad+="$rel invalid-png"}}}
  Add-Check 'manifest_hash_size_dimensions' ($bad.Count -eq 0) ($bad -join ', ')
  if($bad.Count -gt 0){throw 'Asset payload hash, size, XML or image-dimension validation failed'}
  $sumBad=@();$sumMap=@{};foreach($line in Get-Content $sumsPath -Encoding UTF8){if($line -match '^([0-9a-f]{64})  (.+)$'){$sumMap[$matches[2]]=$matches[1]}else{$sumBad+=$line}};foreach($rel in @('manifest.json')+$expected){$p=Join-Path $work ($rel -replace '/', '\');if(-not $sumMap.ContainsKey($rel)-or (Hash $p) -ne $sumMap[$rel]){$sumBad+=$rel}};Add-Check 'sha256sums_match' ($sumBad.Count -eq 0) ($sumBad -join ', ')
  if($sumBad.Count -gt 0){throw 'Asset package SHA256SUMS.txt validation failed'}
  $result=[pscustomobject][ordered]@{timestamp=(Get-Date -Format o);package=$resolved;summary=[pscustomobject]@{PASS=@($checks|? status -eq PASS).Count;FAIL=@($checks|? status -eq FAIL).Count};checks=@($checks.ToArray())}
  if($OutFile){[IO.File]::WriteAllText([IO.Path]::GetFullPath($OutFile),($result|ConvertTo-Json -Depth 8),(New-Object Text.UTF8Encoding($false)))}
  $checks|%{"$($_.status) $($_.name) | $($_.detail)"};if(@($checks|? status -eq FAIL).Count){$result=[pscustomobject][ordered]@{timestamp=(Get-Date -Format o);package=$resolved;summary=[pscustomobject]@{PASS=@($checks|? status -eq PASS).Count;FAIL=@($checks|? status -eq FAIL).Count};checks=@($checks.ToArray())};if($OutFile){[IO.File]::WriteAllText([IO.Path]::GetFullPath($OutFile),($result|ConvertTo-Json -Depth 8),(New-Object Text.UTF8Encoding($false)))};exit 1}
}finally{if($owned -and $work -and(Test-Path $work)){[IO.Directory]::Delete($work,$true)}}