[CmdletBinding()]
param(
  [string]$Infobase = 'D:\1C-Infobases\VERITY-ALISA-LOADTEST-003',
  [string]$OutDir = 'D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage060'
)
$ErrorActionPreference = 'Stop'
[System.IO.Directory]::CreateDirectory($OutDir) | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
$tests = New-Object System.Collections.Generic.List[object]
$tracked = New-Object System.Collections.Generic.List[string]
$runTag = 'cs060-' + [guid]::NewGuid().ToString('N').Substring(0,8)
$testExportDir = 'C:\ProgramData\VERITY\content-exports-stage060-test'

function Add-Test {
  param([string]$Name, [bool]$Ok, [string]$Detail)
  $tests.Add([pscustomobject]@{ name=$Name; status=$(if($Ok){'PASS'}else{'FAIL'}); detail=$Detail })
  Write-Output ("$(if($Ok){'PASS'}else{'FAIL'}) $Name | $Detail")
}
function Call-Bridge {
  param($Conn, [string]$Name, [object[]]$Arguments = @())
  return [string]$Conn.GetType().InvokeMember($Name, [Reflection.BindingFlags]::InvokeMethod, $null, $Conn, $Arguments)
}
function B { param([string]$Name, [object[]]$Arguments = @()) return [string](Call-Bridge $script:cn $Name $Arguments) }
function Parse-KV {
  param([string]$Text)
  $d = @{}
  if ($null -eq $Text) { return $d }
  foreach ($part in ($Text -split '\|')) {
    $i = $part.IndexOf('=')
    if ($i -gt 0) { $d[$part.Substring(0,$i)] = $part.Substring($i+1) }
  }
  return $d
}
function Unesc { param([string]$V) if($null -eq $V){return ''}; return $V.Replace('%0A',"`n").Replace('%7C','|') }
function To-Bool { param($V) $s=[string]$V; return ($s -in @('true','True','TRUE','1')) }
function Track-Id { param([string]$Id) if($Id -match '^ct-\d+$' -and -not $script:tracked.Contains($Id)){ $script:tracked.Add($Id) } }
function Meta-Json {
  param([string]$Id)
  $e = Parse-KV (B 'VerityBridge_Content_Export' @($Id,'JSON'))
  if ($e.success -ne 'true' -or -not (Test-Path -LiteralPath $e.exportedPath)) { throw "JSON export failed for $Id : $($e.errorCode)" }
  return (Get-Content -LiteralPath $e.exportedPath -Raw -Encoding UTF8 | ConvertFrom-Json)
}

$connector = $null; $cn = $null; $orig = $null
try {
  $connector = New-Object -ComObject V83.COMConnector
  $script:cn = $connector.Connect("File=`"$Infobase`";")
  $orig = Parse-KV (B 'VerityBridge_Content_GetSettings')

  # 1. Image validation: valid PNG signature + IHDR dimensions and byte count
  $mockPng = 'iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsMAAA7DAcdvqGQAAAApSURBVDhPY/h/x/0/JZgBXYBUPGoADgN0lMTAmJAY7QwgBY8aMCwMAADqbRM+7yyRgQAAAABJRU5ErkJggg=='
  $v = Parse-KV (B 'VerityBridge_Content_ValidateImage' @($mockPng,'png'))
  Add-Test 'image_validation_valid_png' ((To-Bool $v.ok) -and ($v.format -eq 'png') -and ($v.mime -eq 'image/png') -and ($v.width -eq '16') -and ($v.height -eq '16') -and ($v.bytes -eq '148')) ("ok=$($v.ok); format=$($v.format); $($v.width)x$($v.height); bytes=$($v.bytes)")

  # 2. Image validation rejects malformed / mismatched payloads
  $badB64 = Parse-KV (B 'VerityBridge_Content_ValidateImage' @('not-valid-base64!!!','png'))
  $badSig = Parse-KV (B 'VerityBridge_Content_ValidateImage' @('AAAAAAAAAAAAAAAAAAAAAA==','png'))
  $badFmt = Parse-KV (B 'VerityBridge_Content_ValidateImage' @($mockPng,'jpeg'))
  Add-Test 'image_validation_rejects_invalid' ((-not (To-Bool $badB64.ok)) -and ($badB64.errorCode -eq 'InvalidResponse') -and (-not (To-Bool $badSig.ok)) -and (-not (To-Bool $badFmt.ok)) -and ($badFmt.errorCode -eq 'InvalidResponse')) ("badBase64=$($badB64.errorCode); badSignature=$($badSig.errorCode); formatMismatch=$($badFmt.errorCode)")

  # 3. Explicit paid confirmation before real provider request
  [void](B 'VerityBridge_Content_SaveSettings' @('OpenAI','dall-e-3','1024x1024',30,2,2,4,'','standard','vivid'))
  $before = [int](B 'VerityBridge_Content_LibraryCount' @($runTag,'',$false))
  $unconfirmed = Parse-KV (B 'VerityBridge_Content_GenerateImage' @("$runTag confirm contract",'OpenAI','dall-e-3','1024x1024',$false))
  $packUnconfirmed = Parse-KV (B 'VerityBridge_Content_QuickSlopStudio' @("$runTag confirm pack contract",'Post','English',$true,0,$false))
  Track-Id $packUnconfirmed.textContentId
  $after = [int](B 'VerityBridge_Content_LibraryCount' @($runTag,'',$false))
  $okConfirm = ($unconfirmed.success -eq 'false') -and ($unconfirmed.errorCode -eq 'ConfirmationRequired') -and ($unconfirmed.contentId -eq '') -and ($packUnconfirmed.success -eq 'true') -and ($packUnconfirmed.imageErrorCode -eq 'ConfirmationRequired') -and ($packUnconfirmed.imageContentId -eq '') -and ($packUnconfirmed.textContentId -match '^ct-\d+$') -and (($after - $before) -eq 1)
  Add-Test 'paid_request_confirmation_required' $okConfirm ("direct=$($unconfirmed.errorCode); quickSlopText=$($packUnconfirmed.textContentId); imageErrorCode=$($packUnconfirmed.imageErrorCode); recordsAdded=$($after - $before)")

  # 4. Duplicate request detection and explicit AllowDuplicate
  [void](B 'VerityBridge_Content_SaveSettings' @('Mock','verity-mock-v1','1024x1024',30,2,2,4))
  $dupPrompt = "$runTag duplicate request guard"
  $first = Parse-KV (B 'VerityBridge_Content_GenerateImage' @($dupPrompt,'Mock','',''))
  Track-Id $first.contentId
  $c1 = [int](B 'VerityBridge_Content_LibraryCount' @($runTag,'',$false))
  $dup = Parse-KV (B 'VerityBridge_Content_GenerateImage' @($dupPrompt,'Mock','',''))
  $c2 = [int](B 'VerityBridge_Content_LibraryCount' @($runTag,'',$false))
  $forced = Parse-KV (B 'VerityBridge_Content_GenerateImage' @($dupPrompt,'Mock','','',$true,$true))
  Track-Id $forced.contentId
  $c3 = [int](B 'VerityBridge_Content_LibraryCount' @($runTag,'',$false))
  $okDup = ($first.success -eq 'true') -and ($dup.success -eq 'false') -and ($dup.errorCode -eq 'DuplicateRequest') -and ($dup.contentId -eq $first.contentId) -and ($dup.previewPath -eq $first.previewPath) -and ($c1 -eq $c2) -and ($forced.success -eq 'true') -and ($forced.contentId -ne $first.contentId) -and ($c3 -eq ($c1 + 1))
  Add-Test 'duplicate_request_detection' $okDup ("first=$($first.contentId); duplicate=$($dup.errorCode)->$($dup.contentId); count=$c1/$c2/$c3; forced=$($forced.contentId)")

  # 5. Quality, style, configurable export directory
  [void](B 'VerityBridge_Content_SaveSettings' @('Mock','verity-mock-v1','1024x1024',30,2,2,4,$testExportDir,'hd','natural'))
  $s = Parse-KV (B 'VerityBridge_Content_GetSettings')
  $e = Parse-KV (B 'VerityBridge_Content_Export' @($first.contentId,'TXT'))
  $okExportDir = ($s.exportDirectory -eq $testExportDir) -and ($s.imageQuality -eq 'hd') -and ($s.imageStyle -eq 'natural') -and ($e.success -eq 'true') -and ($e.exportedPath -like "$testExportDir\*.txt") -and (Test-Path -LiteralPath $e.exportedPath)
  Add-Test 'settings_quality_style_export_dir' $okExportDir ("exportDir=$($s.exportDirectory); quality=$($s.imageQuality); style=$($s.imageStyle); exported=$($e.exportedPath)")
  if ($s.exportDirectory -eq $testExportDir -and (Test-Path -LiteralPath $testExportDir)) {
    Get-ChildItem -LiteralPath $testExportDir -File | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue }
    Remove-Item -LiteralPath $testExportDir -Force -ErrorAction SilentlyContinue
  }

  # 6. Content pack relationship, pack ZIP export and DeletePack
  $pack = Parse-KV (B 'VerityBridge_Content_QuickSlopStudio' @("A cute yellow AI creature accidentally becomes the ruler of Mars. $runTag",'Post','English',$true,0,$true))
  Track-Id $pack.textContentId
  Track-Id $pack.imageContentId
  $tMeta = Meta-Json $pack.textContentId
  $iMeta = Meta-Json $pack.imageContentId
  $packExport = Parse-KV (B 'VerityBridge_Content_ExportPack' @($pack.textContentId))
  $zipEntries = @()
  if ($packExport.success -eq 'true' -and (Test-Path -LiteralPath $packExport.exportedPath)) {
    $z = [System.IO.Compression.ZipFile]::OpenRead($packExport.exportedPath)
    try { $zipEntries = @($z.Entries | ForEach-Object { $_.FullName }) } finally { $z.Dispose() }
  }
  $okPack = ($pack.success -eq 'true') -and ($pack.packId -eq $pack.textContentId) -and ($tMeta.packId -eq $pack.textContentId) -and ($iMeta.packId -eq $pack.textContentId) -and ($packExport.success -eq 'true') -and (@($zipEntries | Where-Object { $_ -match '\.png$' }).Count -ge 1) -and (@($zipEntries | Where-Object { $_ -match '\.md$' }).Count -eq 1)
  Add-Test 'content_pack_relationship_and_export' $okPack ("packId=$($pack.packId); text=$($pack.textContentId); image=$($pack.imageContentId); zipEntries=$($zipEntries -join ',')")

  $assetBefore = Test-Path -LiteralPath (Join-Path 'C:\ProgramData\VERITY\content-assets' $iMeta.assetPath)
  $del = Parse-KV (B 'VerityBridge_Content_DeletePack' @($pack.textContentId))
  $assetAfter = Test-Path -LiteralPath (Join-Path 'C:\ProgramData\VERITY\content-assets' $iMeta.assetPath)
  $pvT = Parse-KV (B 'VerityBridge_Content_PreviewById' @($pack.textContentId))
  $pvI = Parse-KV (B 'VerityBridge_Content_PreviewById' @($pack.imageContentId))
  $okDelPack = ($del.success -eq 'true') -and $assetBefore -and (-not $assetAfter) -and ($pvT.errorCode -eq 'InvalidContentId') -and ($pvI.errorCode -eq 'InvalidContentId')
  Add-Test 'delete_pack_removes_all_items_and_assets' $okDelPack ("status=$($del.status); assetBefore=$assetBefore assetAfter=$assetAfter; textAfter=$($pvT.errorCode) imageAfter=$($pvI.errorCode)")

  # 7. No secret material in capability/status/settings/exports
  $status = B 'VerityBridge_Content_ProviderStatus'
  $cap = B 'VerityBridge_Content_Capability' @('OpenAI')
  $settingsRaw = B 'VerityBridge_Content_GetSettings'
  $okSecrets = ($status -notmatch 'sk-[A-Za-z0-9]{8,}') -and ($cap -notmatch 'sk-[A-Za-z0-9]{8,}') -and ($settingsRaw -notmatch 'sk-[A-Za-z0-9]{8,}') -and ($status -match 'Cost estimate is not exposed by the API')
  Add-Test 'no_secret_leakage_and_cost_note' $okSecrets 'no key pattern in status/capability/settings; cost note present'
}
catch {
  Add-Test 'stage060_com_fatal' $false $_.Exception.Message
}
finally {
  try {
    if ($script:cn) {
      $list = B 'VerityBridge_Content_List' @($runTag,'',$false)
      $ids = @([regex]::Matches($list,'ct-\d+') | ForEach-Object { $_.Value } | Sort-Object -Unique)
      foreach ($tid in $script:tracked) { if ($ids -notcontains $tid) { $ids += $tid } }
      foreach ($id in ($ids | Sort-Object -Unique)) { try { [void](Call-Bridge $script:cn 'VerityBridge_Content_Delete' @($id)) } catch {} }
      if ($orig -and $orig.imageProvider) {
        [void](Call-Bridge $script:cn 'VerityBridge_Content_SaveSettings' @($orig.imageProvider,$orig.imageModel,$orig.imageSize,[int]$orig.timeoutSeconds,[int]$orig.maxAttempts,[int]$orig.maxBatch,[int]$orig.costLimitUnits))
      }
    }
  } catch {}
  if ($script:cn) { try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($script:cn) } catch {} }
  if ($connector) { try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($connector) } catch {} }
}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'content_studio_stage060_com_results.json'), ([pscustomobject]@{timestamp=(Get-Date -Format o);tests=@($tests.ToArray())} | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
if (@($tests | Where-Object { $_.status -ne 'PASS' }).Count -gt 0) { exit 1 }
exit 0
