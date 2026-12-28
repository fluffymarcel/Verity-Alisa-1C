[CmdletBinding()]
param(
  [string]$Infobase = 'D:\1C-Infobases\VERITY-ALISA-LOADTEST-003',
  [string]$OutDir = 'D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage059'
)
$ErrorActionPreference = 'Stop'
[System.IO.Directory]::CreateDirectory($OutDir) | Out-Null
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$tests = New-Object System.Collections.Generic.List[object]
$trackedIds = New-Object System.Collections.Generic.List[string]
$runTag = 'cs059-' + [guid]::NewGuid().ToString('N').Substring(0,8)
$secretsPath = 'C:\ProgramData\VERITY\secrets\openai.key'

function Add-Test {
  param([string]$Name, [bool]$Ok, [string]$Detail)
  $tests.Add([pscustomobject]@{ name=$Name; status=$(if($Ok){'PASS'}else{'FAIL'}); detail=$Detail })
  Write-Output ("$(if($Ok){'PASS'}else{'FAIL'}) $Name | $Detail")
}
function Call-Bridge {
  param($Conn, [string]$Name, [object[]]$Arguments = @())
  return $Conn.GetType().InvokeMember($Name, [System.Reflection.BindingFlags]::InvokeMethod, $null, $Conn, $Arguments)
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
function To-Bool {
  param($Value)
  if ($null -eq $Value) { return $false }
  $s = [string]$Value
  return ($s -in @('true','True','TRUE','1'))
}
function Unesc { param([string]$Value) if ($null -eq $Value) { return '' }; return $Value.Replace('%0A',"`n").Replace('%7C','|').Replace('%7E','~').Replace('%3B',';') }
function New-Result { param([string]$Text) return (Parse-KV $Text) }
function Get-Settings { return (Parse-KV (B 'VerityBridge_Content_GetSettings')) }
function Get-Usage { return (Parse-KV (B 'VerityBridge_Content_Usage')) }
function Track-Id {
  param([string]$Id)
  if (-not [string]::IsNullOrWhiteSpace($Id) -and $Id -match '^ct-\d+$' -and -not $script:trackedIds.Contains($Id)) { $script:trackedIds.Add($Id) }
}
function Preview-Id {
  param([string]$Id)
  $r = New-Result (B 'VerityBridge_Content_PreviewById' @($Id))
  Track-Id $r.contentId
  return $r
}
function Export-Json-Meta {
  param([string]$Id)
  $e = New-Result (B 'VerityBridge_Content_Export' @($Id,'JSON'))
  if ($e.success -ne 'true' -or -not (Test-Path -LiteralPath $e.exportedPath)) { throw "JSON export failed for $Id : $($e.errorCode) $($e.error)" }
  return (Get-Content -LiteralPath $e.exportedPath -Raw -Encoding UTF8 | ConvertFrom-Json)
}
function Safe-Name { param([string]$s) return ([regex]::Replace($s,'[^A-Za-z0-9._-]','_')) }

$connector = $null
$cn = $null
try {
  $connector = New-Object -ComObject V83.COMConnector
  $script:cn = $connector.Connect("File=`"$Infobase`";")
  $originalSettings = Get-Settings
  $script:originalSettings = $originalSettings

  # 1. Provider capability contract
  try {
    $secretPresent = Test-Path -LiteralPath $secretsPath
    $capO = Parse-KV (B 'VerityBridge_Content_Capability' @('OpenAI'))
    $okO = ($capO.provider -eq 'OpenAI') -and ($capO.classification -eq 'REAL') -and ((To-Bool $capO.configured) -eq $secretPresent) -and ((To-Bool $capO.verified) -eq $false) -and (-not (To-Bool $capO.isMock)) -and ($capO.endpoint -eq 'https://api.openai.com/v1/images/generations') -and ($capO.credentialReference -eq 'openai.images') -and ($capO.credentialLocation -eq $secretsPath) -and ($capO.models -match 'dall-e-3') -and ($capO.models -match 'gpt-image-1') -and ($capO.status -match 'REAL') -and ($capO.status -match 'NOT VERIFIED') -and $(if($secretPresent){$capO.status -match 'CONFIGURED'}else{$capO.status -match 'NOT CONFIGURED'})
    Add-Test 'provider_openai_capability' $okO ("classification=$($capO.classification); configured=$($capO.configured); verified=$($capO.verified); status=$($capO.status); secretFilePresent=$secretPresent")
  } catch { Add-Test 'provider_openai_capability' $false $_.Exception.Message }

  try {
    $capM = Parse-KV (B 'VerityBridge_Content_Capability' @('Mock'))
    $okM = ($capM.provider -eq 'Mock') -and ($capM.classification -eq 'MOCK ONLY') -and (To-Bool $capM.configured) -and (To-Bool $capM.verified) -and (To-Bool $capM.isMock) -and ($capM.models -eq 'verity-mock-v1') -and ($capM.status -match 'MOCK ONLY') -and ($capM.status -match 'deterministic test provider')
    Add-Test 'provider_mock_capability' $okM ("classification=$($capM.classification); status=$($capM.status); models=$($capM.models)")
  } catch { Add-Test 'provider_mock_capability' $false $_.Exception.Message }

  try {
    $capX = Parse-KV (B 'VerityBridge_Content_Capability' @('StableDiffusion'))
    $okX = ($capX.classification -eq 'NOT IMPLEMENTED') -and ($capX.status -match 'NOT IMPLEMENTED') -and ($capX.provider -eq '') -and ($capX.models -eq '') -and ((To-Bool $capX.configured) -eq $false) -and ((To-Bool $capX.isMock) -eq $false)
    Add-Test 'provider_unsupported_capability' $okX ("classification=$($capX.classification); status=$($capX.status)")
  } catch { Add-Test 'provider_unsupported_capability' $false $_.Exception.Message }

  try {
    $st = B 'VerityBridge_Content_ProviderStatus'
    $okS = ($st -match 'OpenAI: REAL') -and ($st -match 'Mock: MOCK ONLY') -and ($st -match 'Unsupported providers are NOT IMPLEMENTED') -and ($st -match 'Automatic social publishing is not implemented') -and -not ($st -match 'sk-[A-Za-z0-9]{8,}')
    Add-Test 'provider_status_text' $okS 'status includes REAL/unverified, MOCK ONLY and manual publishing policy; no key material'
  } catch { Add-Test 'provider_status_text' $false $_.Exception.Message }

  # 2. Settings persistence, normalization and bounds
  try {
    $saved = Parse-KV (B 'VerityBridge_Content_SaveSettings' @('Mock','verity-mock-v1','1024x1024',30,2,2,4))
    $ok = ($saved.imageProvider -eq 'Mock') -and ($saved.imageModel -eq 'verity-mock-v1') -and ($saved.imageSize -eq '1024x1024') -and ($saved.timeoutSeconds -eq '30') -and ($saved.maxAttempts -eq '2') -and ($saved.maxBatch -eq '2') -and ($saved.costLimitUnits -eq '4')
    $c2 = $null; $cn2 = $null
    try {
      $c2 = New-Object -ComObject V83.COMConnector
      $cn2 = $c2.Connect("File=`"$Infobase`";")
      $other = Parse-KV ([string](Call-Bridge $cn2 'VerityBridge_Content_GetSettings'))
      $ok = $ok -and ($other.imageProvider -eq 'Mock') -and ($other.timeoutSeconds -eq '30') -and ($other.maxBatch -eq '2')
    } finally {
      if ($cn2) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($cn2) }
      if ($c2) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($c2) }
    }
    $bad = Parse-KV (B 'VerityBridge_Content_SaveSettings' @('OpenAI','gpt-image-1','1536x1024',999,99,-5,1000))
    $okBad = ($bad.imageProvider -eq 'OpenAI') -and ($bad.imageModel -eq 'gpt-image-1') -and ($bad.imageSize -eq '1536x1024') -and ([int]$bad.timeoutSeconds -ge 5) -and ([int]$bad.timeoutSeconds -le 180) -and ([int]$bad.maxAttempts -ge 1) -and ([int]$bad.maxAttempts -le 3) -and ([int]$bad.maxBatch -ge 1) -and ([int]$bad.maxBatch -le 8) -and ([int]$bad.costLimitUnits -ge 1) -and ([int]$bad.costLimitUnits -le 100)
    [void](B 'VerityBridge_Content_SaveSettings' @('Mock','verity-mock-v1','1024x1024',30,2,2,4))
    Add-Test 'settings_persistence_and_bounds' ($ok -and $okBad) ("reconnect persisted=" + $ok + "; out-of-range normalized to timeout=$($bad.timeoutSeconds) attempts=$($bad.maxAttempts) batch=$($bad.maxBatch) cost=$($bad.costLimitUnits)")
  } catch { Add-Test 'settings_persistence_and_bounds' $false $_.Exception.Message }

  # 3. Real provider credential guard (no fabricated success)
  try {
    $secretPresent = Test-Path -LiteralPath $secretsPath
    if ($secretPresent) {
      Add-Test 'image_openai_missing_credential' $false 'credential file unexpectedly present; live OpenAI call intentionally not executed'
    } else {
      $r = New-Result (B 'VerityBridge_Content_GenerateImage' @("$runTag openai contract test",'OpenAI','dall-e-3','1024x1024'))
      Track-Id $r.contentId
      $ok = ($r.success -eq 'false') -and ($r.errorCode -eq 'MissingCredential') -and ($r.classification -eq 'REAL') -and (-not (To-Bool $r.isMock)) -and ($r.provider -eq 'OpenAI') -and ($r.contentId -match '^ct-\d+$') -and ($r.status -match 'MissingCredential') -and ($r.previewPath -eq '')
      $pv = Preview-Id $r.contentId
      $outText = Unesc $pv.output
      $meta = Export-Json-Meta $r.contentId
      $ok = $ok -and ($meta.status -eq 'Failed') -and ($meta.type -eq 'Image') -and ($meta.provider -eq 'OpenAI') -and ($meta.model -eq 'dall-e-3') -and ($meta.assetPath -eq '') -and ([int]$meta.assetBytes -eq 0) -and ($outText -match 'Error: MissingCredential') -and ($outText -notmatch 'iVBORw0KGgo') -and -not (Test-Path -LiteralPath (Join-Path 'C:\ProgramData\VERITY\content-assets' ($r.contentId + '.png')))
      Add-Test 'image_openai_missing_credential' $ok ("success=$($r.success); code=$($r.errorCode); classification=$($r.classification); failedRecord=$($meta.id); assetPath='$($meta.assetPath)'")
    }
  } catch { Add-Test 'image_openai_missing_credential' $false $_.Exception.Message }

  # 4. Mock image generation and separation
  $mockId = ''
  $mockMeta = $null
  try {
    $r = New-Result (B 'VerityBridge_Content_GenerateImage' @("$runTag mock image friendly sphere",'Mock','ignored-model','1792x1024'))
    Track-Id $r.contentId
    $ok = ($r.success -eq 'true') -and ($r.classification -eq 'MOCK ONLY') -and (To-Bool $r.isMock) -and ($r.provider -eq 'Mock') -and ($r.status -match 'MOCK ONLY') -and ((Unesc $r.output) -match 'MOCK ONLY') -and ((Unesc $r.output) -match 'not real AI image generation') -and ($r.previewPath -like '*\content-assets\ct-*.png') -and (Test-Path -LiteralPath $r.previewPath)
    $bytes = [System.IO.File]::ReadAllBytes($r.previewPath)
    $sig = ($bytes.Length -gt 8) -and ($bytes[0] -eq 0x89) -and ($bytes[1] -eq 0x50) -and ($bytes[2] -eq 0x4E) -and ($bytes[3] -eq 0x47)
    $img = [System.Drawing.Image]::FromFile($r.previewPath)
    $dims = "$($img.Width)x$($img.Height)"
    $img.Dispose()
    $meta = Export-Json-Meta $r.contentId
    $fileHash = (Get-FileHash -LiteralPath $r.previewPath -Algorithm SHA256).Hash.ToLower()
    $ok = $ok -and $sig -and ($meta.id -eq $r.contentId) -and ($meta.type -eq 'Image') -and ($meta.category -eq 'Image') -and ($meta.status -eq 'Ready') -and ($meta.provider -eq 'Mock') -and ($meta.model -eq 'verity-mock-v1') -and ($meta.prompt -match [regex]::Escape($runTag)) -and ($meta.parameters -match 'size=1024x1024') -and ($meta.parameters -match 'attempts=1') -and ($meta.parameters -match 'classification=MOCK ONLY') -and ($meta.tags -match 'image') -and (-not [bool]$meta.favorite) -and ($meta.created -ne '') -and ($meta.updated -ne '') -and ($meta.assetPath -eq ($r.contentId + '.png')) -and ($meta.assetMime -eq 'image/png') -and ([int]$meta.assetBytes -eq $bytes.Length) -and ($meta.assetHash -eq $fileHash) -and ($meta.body -match 'MOCK ONLY') -and ($meta.body -match 'not real AI image generation')
    $ok = $ok -and (-not ($rawJson -match 'iVBORw0KGgo')) -and (($meta.body -notmatch 'iVBORw0KGgo'))
    $mockId = $r.contentId
    $mockMeta = $meta
    $script:firstMockPreview = $r.previewPath
    Add-Test 'image_mock_success' $ok ("id=$($r.contentId); model=$($meta.model); size=$($meta.parameters); png=$dims; bytes=$($bytes.Length); sha256=$($meta.assetHash)")
  } catch { Add-Test 'image_mock_success' $false $_.Exception.Message }

  try {
    $r2 = New-Result (B 'VerityBridge_Content_GenerateImage' @("$runTag mock image deterministic second",'Mock','',''))
    Track-Id $r2.contentId
    $okFixture = ($r2.success -eq 'true') -and ($r2.contentId -ne $mockId) -and ($r2.classification -eq 'MOCK ONLY')
    Add-Test 'mock_deterministic_fixture' $okFixture ("id1=$mockId hash1=$($mockMeta.assetHash); id2=$($r2.contentId)")
    if ($r2.success -eq 'true') {
      $m2 = Export-Json-Meta $r2.contentId
      $okDet = ($m2.assetHash -eq $mockMeta.assetHash) -and ($r2.previewPath -ne $script:firstMockPreview) -and (Test-Path -LiteralPath $r2.previewPath)
      Add-Test 'mock_deterministic_hash' $okDet ("hash1=$($mockMeta.assetHash); hash2=$($m2.assetHash); differentAssetFiles=$($r2.previewPath -ne $script:firstMockPreview)")
    } else { Add-Test 'mock_deterministic_hash' $false 'second mock generation failed' }
  } catch { Add-Test 'mock_deterministic_fixture' $false $_.Exception.Message; Add-Test 'mock_deterministic_hash' $false 'skipped' }

  # 5. Deterministic error triggers and retry policy
  $triggerCases = @(
    @{ code='Timeout'; trigger='[mock:timeout]'; attempts='2' },
    @{ code='RateLimited'; trigger='[mock:rate-limit]'; attempts='2' },
    @{ code='InvalidResponse'; trigger='[mock:invalid]'; attempts='1' },
    @{ code='InvalidCredential'; trigger='[mock:unauthorized]'; attempts='1' }
  )
  foreach ($tc in $triggerCases) {
    $testName = 'mock_trigger_' + $tc.code
    try {
      $r = New-Result (B 'VerityBridge_Content_GenerateImage' @("$runTag $($tc.trigger) contract",'Mock','',''))
      Track-Id $r.contentId
      $meta = Export-Json-Meta $r.contentId
      $pv = Preview-Id $r.contentId
      $outText = Unesc $pv.output
      $ok = ($r.success -eq 'false') -and ($r.errorCode -eq $tc.code) -and ($r.classification -eq 'MOCK ONLY') -and (To-Bool $r.isMock) -and ($r.previewPath -eq '') -and ($meta.status -eq 'Failed') -and ($meta.assetPath -eq '') -and ($meta.parameters -match ('attempts=' + $tc.attempts)) -and ($meta.parameters -match ('classification=' + 'MOCK ONLY')) -and ($outText -match ('Error: ' + $tc.code)) -and ($r.status -match [regex]::Escape($tc.code))
      Add-Test $testName $ok ("code=$($r.errorCode); record=$($meta.id); parameters=$($meta.parameters); transition=Failed")
    } catch { Add-Test $testName $false $_.Exception.Message }
  }

  # 6. Input validation and explicit unsupported provider
  try {
    $before = [int](B 'VerityBridge_Content_LibraryCount' @('','', $false))
    $rEmpty = New-Result (B 'VerityBridge_Content_GenerateImage' @('','Mock','',''))
    $rUnsup = New-Result (B 'VerityBridge_Content_GenerateImage' @("$runTag unsupported provider",'StableDiffusion','',''))
    $after = [int](B 'VerityBridge_Content_LibraryCount' @('','', $false))
    $ok = ($rEmpty.success -eq 'false') -and ($rEmpty.errorCode -eq 'EmptyPrompt') -and (-not ($rEmpty.contentId -match '^ct-')) -and ($rUnsup.success -eq 'false') -and ($rUnsup.errorCode -eq 'UnsupportedProvider') -and (-not ($rUnsup.contentId -match '^ct-')) -and ($before -eq $after)
    Add-Test 'image_input_validation' $ok ("empty=$($rEmpty.errorCode); unsupported=$($rUnsup.errorCode); libraryUnchanged=$($before -eq $after)")
  } catch { Add-Test 'image_input_validation' $false $_.Exception.Message }

  # 7. Cancellation
  try {
    $cancelMsg = B 'VerityBridge_Content_Cancel'
    $s1 = Get-Settings
    $before = [int](B 'VerityBridge_Content_LibraryCount' @('','', $false))
    $r = New-Result (B 'VerityBridge_Content_GenerateImage' @("$runTag cancel test",'Mock','',''))
    $after = [int](B 'VerityBridge_Content_LibraryCount' @('','', $false))
    $s2 = Get-Settings
    $resetMsg = B 'VerityBridge_Content_ResetCancel'
    $s3 = Get-Settings
    $ok = ($cancelMsg -match 'Cancellation requested') -and (To-Bool $s1.cancelRequested) -and ($r.success -eq 'false') -and ($r.errorCode -eq 'Cancelled') -and ($r.status -match 'Cancelled') -and (-not (To-Bool $s2.cancelRequested)) -and ($resetMsg -match 'Cancellation reset') -and (-not (To-Bool $s3.cancelRequested)) -and ($before -eq $after)
    Add-Test 'image_cancellation' $ok ("cancelFlagBefore=$($s1.cancelRequested); code=$($r.errorCode); flagAfter=$($s2.cancelRequested); libraryUnchanged=$($before -eq $after)")
  } catch { Add-Test 'image_cancellation' $false $_.Exception.Message }

  # 8. Local creative factories (RU/UA/EN, batch limits)
  $ruTopic = [regex]::Unescape('\u041f\u0440\u0438\u0432\u0435\u0442 \u043c\u0438\u0440')
  try {
    $r = New-Result (B 'VerityBridge_Content_QuickSlop' @("$ruTopic $runTag",'Post','Russian'))
    Track-Id $r.contentId
    $meta = Export-Json-Meta $r.contentId
    $ok = ($r.success -eq 'true') -and ($r.classification -eq 'REAL-LOCAL') -and ($r.usageUnits -eq '0') -and ($r.batchCount -eq '1') -and ((Unesc $r.output).Length -gt 80) -and ($meta.type -eq 'QuickSlop') -and ($meta.category -eq 'Quick Slop') -and ($meta.provider -eq 'LocalCreativeEngine') -and ($meta.model -eq 'verity-creative-v1') -and ($meta.parameters -match 'language=Russian') -and ($meta.parameters -match 'format=Post') -and ($meta.body.Length -gt 80) -and ($meta.prompt -match [regex]::Escape($runTag))
    Add-Test 'quick_slop_russian' $ok ("id=$($r.contentId); type=$($meta.type); params=$($meta.parameters); length=$($meta.body.Length)")
  } catch { Add-Test 'quick_slop_russian' $false $_.Exception.Message }

  try {
    $r = New-Result (B 'VerityBridge_Content_QuickSlop' @("studio launch $runTag",'Idea','Ukrainian'))
    Track-Id $r.contentId
    $meta = Export-Json-Meta $r.contentId
    $ok = ($r.success -eq 'true') -and ($meta.parameters -match 'language=Ukrainian') -and ($meta.body.Length -gt 60) -and ($meta.category -eq 'Quick Slop')
    Add-Test 'quick_slop_ukrainian' $ok ("id=$($r.contentId); params=$($meta.parameters); length=$($meta.body.Length)")
  } catch { Add-Test 'quick_slop_ukrainian' $false $_.Exception.Message }

  try {
    $before = [int](B 'VerityBridge_Content_LibraryCount' @('','', $false))
    $r = New-Result (B 'VerityBridge_Content_QuickSlop' @('','','Auto'))
    $after = [int](B 'VerityBridge_Content_LibraryCount' @('','', $false))
    Add-Test 'quick_slop_empty_topic' (($r.success -eq 'false') -and ($r.errorCode -eq 'EmptyTopic') -and ($before -eq $after)) ("code=$($r.errorCode); unchanged=$($before -eq $after)")
  } catch { Add-Test 'quick_slop_empty_topic' $false $_.Exception.Message }

  # 8b. Quick Slop full pack (idea -> elaboration -> visual prompt -> caption -> image -> library)
  try {
    [void](B 'VerityBridge_Content_SaveSettings' @('Mock','verity-mock-v1','1024x1024',30,2,2,4))
    $topic = "A yellow AI creature accidentally becomes the president of Mars. $runTag"
    $r = New-Result (B 'VerityBridge_Content_QuickSlopStudio' @($topic,'Post','English',$true,0))
    Track-Id $r.textContentId
    Track-Id $r.imageContentId
    $txt = Unesc $r.output
    $tMeta = Export-Json-Meta $r.textContentId
    $iMeta = Export-Json-Meta $r.imageContentId
    $ok = ($r.success -eq 'true') -and ($r.textContentId -match '^ct-\d+$') -and ($r.imageContentId -match '^ct-\d+$') -and ($r.imageContentId -ne $r.textContentId) -and ($r.classification -eq 'MOCK ONLY') -and ((To-Bool $r.isMock)) -and ($r.imageClassification -eq 'MOCK ONLY') -and ($r.imageErrorCode -eq '') -and ($r.caption.Length -gt 20) -and ($r.visualPrompt -match 'friendly yellow spherical AI companion') -and ($r.visualPrompt -match 'no fangs') -and ($r.previewPath -like '*\content-assets\ct-*.png') -and (Test-Path -LiteralPath $r.previewPath) -and ($txt -match 'Caption:') -and ($txt -match 'Visual prompt:') -and ($txt -match 'Image:') -and ($tMeta.type -eq 'QuickSlop') -and ($tMeta.body -match 'Caption:') -and ($tMeta.parameters -match 'variation=0') -and ($iMeta.type -eq 'Image') -and ($iMeta.provider -eq 'Mock') -and ($iMeta.assetHash -match '^[0-9a-f]{64}$')
    Add-Test 'quick_slop_studio_mock_pack' $ok ("text=$($r.textContentId) image=$($r.imageContentId); classification=$($r.classification); caption=$($r.caption); preview=$(Test-Path -LiteralPath $r.previewPath)")
  } catch { Add-Test 'quick_slop_studio_mock_pack' $false $_.Exception.Message }

  try {
    [void](B 'VerityBridge_Content_SaveSettings' @('OpenAI','dall-e-3','1024x1024',30,2,2,4))
    $topic = "A yellow AI creature accidentally becomes the president of Mars. $runTag openai"
    $r = New-Result (B 'VerityBridge_Content_QuickSlopStudio' @($topic,'Post','English',$true,0))
    Track-Id $r.textContentId
    $txt = Unesc $r.output
    $tMeta = Export-Json-Meta $r.textContentId
    $ok = ($r.success -eq 'true') -and ($r.textContentId -match '^ct-\d+$') -and ($r.imageContentId -eq '') -and ($r.imageErrorCode -eq 'MissingCredential') -and ($r.imageClassification -eq 'REAL') -and ($r.previewPath -eq '') -and ($txt -match 'Image not generated \(MissingCredential\)') -and ($txt -match 'Caption:') -and ($txt -match 'Visual prompt:') -and ($tMeta.body -match 'MissingCredential')
    [void](B 'VerityBridge_Content_SaveSettings' @('Mock','verity-mock-v1','1024x1024',30,2,2,4))
    Add-Test 'quick_slop_studio_missing_credential' $ok ("text=$($r.textContentId); imageErrorCode=$($r.imageErrorCode); imageClassification=$($r.imageClassification); previewPath='$($r.previewPath)'; hasErrorText=$($txt -match 'Image not generated \(MissingCredential\)'); hasCaption=$($txt -match 'Caption:'); hasVisual=$($txt -match 'Visual prompt:'); metaHasError=$($tMeta.body -match 'MissingCredential'); success=$($r.success)")
  } catch {
    [void](B 'VerityBridge_Content_SaveSettings' @('Mock','verity-mock-v1','1024x1024',30,2,2,4))
    Add-Test 'quick_slop_studio_missing_credential' $false $_.Exception.Message
  }

  try {
    $topic = "Variation showcase $runTag"
    $a = New-Result (B 'VerityBridge_Content_QuickSlopStudio' @($topic,'Post','Auto',$false,0))
    $b = New-Result (B 'VerityBridge_Content_QuickSlopStudio' @($topic,'Post','Auto',$false,1))
    Track-Id $a.textContentId
    Track-Id $b.textContentId
    $ma = Export-Json-Meta $a.textContentId
    $mb = Export-Json-Meta $b.textContentId
    $v = New-Result (B 'VerityBridge_Content_Regenerate' @($b.textContentId,'VARIATION'))
    Track-Id $v.contentId
    $mv = Export-Json-Meta $v.contentId
    $ok = ($a.success -eq 'true') -and ($b.success -eq 'true') -and ($a.textContentId -ne $b.textContentId) -and ($ma.body -ne $mb.body) -and ($mb.parameters -match 'variation=1') -and ($v.success -eq 'true') -and ($mv.parameters -match 'variation=2') -and ($mv.body -ne $mb.body)
    Add-Test 'quick_slop_variations_and_regenerate' $ok ("base=$($a.textContentId) var1=$($b.textContentId) var2=$($v.contentId); distinctText=$($ma.body -ne $mb.body)")
  } catch { Add-Test 'quick_slop_variations_and_regenerate' $false $_.Exception.Message }

  try {
    $c1 = New-Result (B 'VerityBridge_Content_RandomChaos' @(12345,$true))
    $c2 = New-Result (B 'VerityBridge_Content_RandomChaos' @(12345,$false))
    $c3 = New-Result (B 'VerityBridge_Content_RandomChaos' @(0,$false))
    foreach ($c in @($c1,$c2,$c3)) { Track-Id $c.contentId; if ($c.imageContentId) { Track-Id $c.imageContentId } }
    $out1 = Unesc $c1.output
    $ok = ($c1.success -eq 'true') -and ($c2.success -eq 'true') -and ($c3.success -eq 'true') -and ($c1.chaosMode -in @('QuickSlop','Meme','SocialPost','Character','Story')) -and ($c1.chaosMode -eq $c2.chaosMode) -and ($c1.chaosTopic -eq $c2.chaosTopic) -and ($out1 -match 'RANDOM CHAOS \[') -and ($out1 -match 'Caption:') -and ($c1.contentId -match '^ct-\d+$') -and ($c1.previewPath -like '*\content-assets\ct-*.png') -and (Test-Path -LiteralPath $c1.previewPath)
    Add-Test 'random_chaos_factory' $ok ("mode=$($c1.chaosMode); seedModeSame=$($c1.chaosMode -eq $c2.chaosMode); preview=$($c1.previewPath -ne ''); record=$($c1.contentId)")
  } catch { Add-Test 'random_chaos_factory' $false $_.Exception.Message }

  try {
    $r = New-Result (B 'VerityBridge_Content_Meme' @("$runTag meme factory",'TOP LINE','BOTTOM LINE','Auto'))
    Track-Id $r.contentId
    $meta = Export-Json-Meta $r.contentId
    $out = Unesc $r.output
    $ok = ($r.success -eq 'true') -and ($out -match 'MEME PACK') -and ($out -match 'Top text: TOP LINE') -and ($out -match 'Bottom text: BOTTOM LINE') -and ($out -match 'Publishing: manual only') -and ($meta.type -eq 'Meme') -and ($meta.category -eq 'Meme') -and ($meta.model -eq 'verity-meme-v1') -and ($meta.parameters -match 'top=TOP LINE') -and ($meta.parameters -match 'bottom=BOTTOM LINE')
    Add-Test 'meme_factory' $ok ("id=$($r.contentId); params=$($meta.parameters)")
  } catch { Add-Test 'meme_factory' $false $_.Exception.Message }

  try {
    $r = New-Result (B 'VerityBridge_Content_Social' @('Telegram',"$runTag social topic",'friendly','2','Auto'))
    Track-Id $r.contentId
    $list = B 'VerityBridge_Content_List' @($runTag,'Social',$false)
    $socialIds = @([regex]::Matches($list,'ct-\d+') | ForEach-Object { $_.Value } | Sort-Object -Unique)
    foreach ($sid in $socialIds) { Track-Id $sid }
    $out = Unesc $r.output
    $ok = ($r.success -eq 'true') -and ($r.batchCount -eq '2') -and ($r.classification -eq 'REAL-LOCAL') -and ($socialIds.Count -eq 2) -and ($out -match 'Publishing: manual only') -and ($out -match 'Telegram')
    $variants = @(); $metaOk = $true
    foreach ($sid in $socialIds) {
      $sm = Export-Json-Meta $sid
      if ($sm.parameters -match 'variant=([12])') { $variants += $Matches[1] }
      if (-not ($sm.type -eq 'SocialPost' -and $sm.category -eq 'Social' -and $sm.model -eq 'verity-social-v1' -and $sm.parameters -match 'platform=Telegram')) { $metaOk = $false }
    }
    $ok = $ok -and $metaOk -and (((($variants | Sort-Object -Unique) -join ',')) -eq '1,2')
    Add-Test 'social_factory_batch' $ok ("batchCount=$($r.batchCount); records=$($socialIds.Count); variants=$(($variants | Sort-Object -Unique) -join ',')")
  } catch { Add-Test 'social_factory_batch' $false $_.Exception.Message }

  try {
    $before = [int](B 'VerityBridge_Content_LibraryCount' @($runTag,'Social',$false))
    $r3 = New-Result (B 'VerityBridge_Content_Social' @('Telegram',"$runTag social limit",'friendly','3','Auto'))
    $rabc = New-Result (B 'VerityBridge_Content_Social' @('Telegram',"$runTag social bad",'friendly','abc','Auto'))
    $r0 = New-Result (B 'VerityBridge_Content_Social' @('Telegram',"$runTag social zero",'friendly','0','Auto'))
    $after = [int](B 'VerityBridge_Content_LibraryCount' @($runTag,'Social',$false))
    $ok = ($r3.success -eq 'false') -and ($r3.errorCode -eq 'BatchLimitExceeded') -and ($rabc.errorCode -eq 'InvalidBatchCount') -and ($r0.errorCode -eq 'InvalidBatchCount') -and ($before -eq $after)
    Add-Test 'social_batch_limits' $ok ("overLimit=$($r3.errorCode); nonNumeric=$($rabc.errorCode); zero=$($r0.errorCode); countBefore=$before countAfter=$after")
  } catch { Add-Test 'social_batch_limits' $false $_.Exception.Message }

  try {
    $r = New-Result (B 'VerityBridge_Content_Character' @("Mira-$runTag",'curious, kind','creative studio','Auto'))
    Track-Id $r.contentId
    $meta = Export-Json-Meta $r.contentId
    $out = Unesc $r.output
    $ok = ($r.success -eq 'true') -and ($out -match 'CHARACTER PROFILE') -and ($out -match [regex]::Escape("Mira-$runTag")) -and ($meta.type -eq 'Character') -and ($meta.category -eq 'Character') -and ($meta.model -eq 'verity-character-v1') -and ($meta.parameters -match 'name=Mira-') -and ($meta.body -match 'Image prompt')
    Add-Test 'character_studio' $ok ("id=$($r.contentId); type=$($meta.type); title=$($meta.title)")
  } catch { Add-Test 'character_studio' $false $_.Exception.Message }

  try {
    $rEmpty = New-Result (B 'VerityBridge_Content_Character' @('','traits','setting','Auto'))
    Add-Test 'character_empty_name' (($rEmpty.success -eq 'false') -and ($rEmpty.errorCode -eq 'EmptyCharacterName')) ("code=$($rEmpty.errorCode)")
  } catch { Add-Test 'character_empty_name' $false $_.Exception.Message }

  $shortLen = 0; $longLen = 0
  try {
    $rShort = New-Result (B 'VerityBridge_Content_Story' @('adventure','Nova',"$runTag story premise",'short','Auto'))
    Track-Id $rShort.contentId
    $mShort = Export-Json-Meta $rShort.contentId
    $shortLen = $mShort.body.Length
    $rLong = New-Result (B 'VerityBridge_Content_Story' @('adventure','Nova',"$runTag story premise long",'long','Auto'))
    Track-Id $rLong.contentId
    $mLong = Export-Json-Meta $rLong.contentId
    $longLen = $mLong.body.Length
    $ok = ($rShort.success -eq 'true') -and ($rLong.success -eq 'true') -and ($mShort.type -eq 'Story') -and ($mShort.category -eq 'Story') -and ($mShort.model -eq 'verity-story-v1') -and ($mShort.parameters -match 'length=short') -and ($mLong.parameters -match 'length=long') -and ($longLen -gt $shortLen)
    Add-Test 'story_generator_lengths' $ok ("shortId=$($rShort.contentId) shortLen=$shortLen; longId=$($rLong.contentId) longLen=$longLen")
  } catch { Add-Test 'story_generator_lengths' $false $_.Exception.Message }

  try {
    $r = New-Result (B 'VerityBridge_Content_Story' @('adventure','Nova','','medium','Auto'))
    Add-Test 'story_empty_premise' (($r.success -eq 'false') -and ($r.errorCode -eq 'EmptyPremise')) ("code=$($r.errorCode)")
  } catch { Add-Test 'story_empty_premise' $false $_.Exception.Message }

  # 9. Library search, favorites, preview, validation of missing records
  $favId = ''
  try {
    $topic = "$runTag-search favorite find"
    $r = New-Result (B 'VerityBridge_Content_QuickSlop' @($topic,'Post','Auto'))
    Track-Id $r.contentId
    $favId = $r.contentId
    $cBefore = [int](B 'VerityBridge_Content_LibraryCount' @("$runTag-search",'',$false))
    $cFavBefore = [int](B 'VerityBridge_Content_LibraryCount' @("$runTag-search",'',$true))
    $fav = New-Result (B 'VerityBridge_Content_ToggleFavorite' @($favId))
    $pv1 = Preview-Id $favId
    $cFavAfter = [int](B 'VerityBridge_Content_LibraryCount' @("$runTag-search",'',$true))
    $cCat = [int](B 'VerityBridge_Content_LibraryCount' @("$runTag-search",'Quick Slop',$false))
    $cImg = [int](B 'VerityBridge_Content_LibraryCount' @("$runTag-search",'Image',$false))
    $cNone = [int](B 'VerityBridge_Content_LibraryCount' @("zz-$runTag-none",'',$false))
    $listFav = B 'VerityBridge_Content_List' @("$runTag-search",'', $true)
    $unfav = New-Result (B 'VerityBridge_Content_ToggleFavorite' @($favId))
    $pv2 = Preview-Id $favId
    $ok = ($r.success -eq 'true') -and ($fav.success -eq 'true') -and ((Unesc $pv1.output) -match 'Favorite: yes') -and ($cFavBefore -eq 0) -and ($cFavAfter -eq 1) -and ($cBefore -eq 1) -and ($cCat -eq 1) -and ($cImg -eq 0) -and ($cNone -eq 0) -and ($listFav -match [regex]::Escape($favId)) -and ((Unesc $pv2.output) -match 'Favorite: no') -and ($unfav.success -eq 'true')
    Add-Test 'library_search_filter_favorites' $ok ("queryCount=$cBefore categoryQuickSlop=$cCat categoryImage=$cImg favoritesBefore=$cFavBefore favoritesAfter=$cFavAfter")
  } catch { Add-Test 'library_search_filter_favorites' $false $_.Exception.Message }

  try {
    $listFirst = B 'VerityBridge_Content_List' @('','', $false)
    $firstMatch = [regex]::Match($listFirst, '\[1\]\s+\*?\s*(ct-\d+)')
    $firstId = if ($firstMatch.Success) { $firstMatch.Groups[1].Value } else { '' }
    $pvNum = New-Result (B 'VerityBridge_Content_PreviewByNumber' @(1))
    $pvId = Preview-Id $firstId
    $pvMissing = New-Result (B 'VerityBridge_Content_PreviewByNumber' @(999999))
    $ok = ($pvNum.success -eq 'true') -and ($pvNum.contentId -eq $firstId) -and ($pvId.success -eq 'true') -and ($pvId.contentId -eq $firstId) -and ($pvMissing.success -eq 'false') -and ($pvMissing.errorCode -eq 'InvalidSelection')
    Add-Test 'library_preview_number_and_id' $ok ("number1=$($pvNum.contentId); listFirst=$firstId; missing=$($pvMissing.errorCode)")
  } catch { Add-Test 'library_preview_number_and_id' $false $_.Exception.Message }

  try {
    $missing = 'ct-999999'
    $p = New-Result (B 'VerityBridge_Content_PreviewById' @($missing))
    $f = New-Result (B 'VerityBridge_Content_ToggleFavorite' @($missing))
    $g = New-Result (B 'VerityBridge_Content_Regenerate' @($missing))
    $d = New-Result (B 'VerityBridge_Content_Delete' @($missing))
    $e = New-Result (B 'VerityBridge_Content_Export' @($missing,'TXT'))
    $bad = New-Result (B 'VerityBridge_Content_PreviewById' @('bad-id'))
    $ok = ($p.success -eq 'false') -and ($p.errorCode -eq 'InvalidContentId') -and ($f.errorCode -eq 'InvalidContentId') -and ($g.errorCode -eq 'InvalidContentId') -and ($d.errorCode -eq 'InvalidContentId') -and ($e.errorCode -eq 'InvalidContentId') -and ($bad.errorCode -eq 'InvalidContentId')
    Add-Test 'library_missing_record_errors' $ok ("preview=$($p.errorCode); favorite=$($f.errorCode); regenerate=$($g.errorCode); delete=$($d.errorCode); export=$($e.errorCode); invalid=$($bad.errorCode)")
  } catch { Add-Test 'library_missing_record_errors' $false $_.Exception.Message }

  # 10. Regenerate text and image
  try {
    if (-not $favId) { throw 'favorite test record missing' }
    $orig = Export-Json-Meta $favId
    $reg = New-Result (B 'VerityBridge_Content_Regenerate' @($favId))
    Track-Id $reg.contentId
    $m = Export-Json-Meta $reg.contentId
    $ok = ($reg.success -eq 'true') -and ($reg.contentId -ne $favId) -and ($m.type -eq $orig.type) -and ($m.category -eq $orig.category) -and ($m.prompt -eq $orig.prompt) -and ($m.id -ne $orig.id)
    Add-Test 'regenerate_text' $ok ("old=$favId new=$($reg.contentId); type=$($m.type); promptPreserved=$($m.prompt -eq $orig.prompt)")
  } catch { Add-Test 'regenerate_text' $false $_.Exception.Message }

  try {
    if (-not $mockId) { throw 'mock image record missing' }
    $orig = Export-Json-Meta $mockId
    $reg = New-Result (B 'VerityBridge_Content_Regenerate' @($mockId))
    Track-Id $reg.contentId
    $m = Export-Json-Meta $reg.contentId
    $ok = ($reg.success -eq 'true') -and ($reg.contentId -ne $mockId) -and ($reg.classification -eq 'MOCK ONLY') -and ($m.type -eq 'Image') -and ($m.provider -eq 'Mock') -and ($m.model -eq 'verity-mock-v1') -and ($m.prompt -eq $orig.prompt) -and ($m.status -eq 'Ready') -and ($m.assetHash -eq $orig.assetHash) -and ($m.assetPath -ne $orig.assetPath) -and (Test-Path -LiteralPath $reg.previewPath)
    Add-Test 'regenerate_image_mock' $ok ("old=$mockId new=$($reg.contentId); classification=$($reg.classification); newAsset=$($m.assetPath)")
  } catch { Add-Test 'regenerate_image_mock' $false $_.Exception.Message }

  # 11. Exports and no-overwrite behavior
  $exportedEvidence = New-Object System.Collections.Generic.List[string]
  try {
    if (-not $favId) { throw 'text record missing for exports' }
    $e1 = New-Result (B 'VerityBridge_Content_Export' @($favId,'TXT'))
    $e2 = New-Result (B 'VerityBridge_Content_Export' @($favId,'Markdown'))
    $e3 = New-Result (B 'VerityBridge_Content_Export' @($favId,'JSON'))
    $e4 = New-Result (B 'VerityBridge_Content_Export' @($favId,'TXT'))
    foreach ($ep in @($e1.exportedPath,$e2.exportedPath,$e3.exportedPath,$e4.exportedPath)) { if ($ep) { $exportedEvidence.Add($ep) } }
    $j = Get-Content -LiteralPath $e3.exportedPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $txt1 = Get-Content -LiteralPath $e1.exportedPath -Raw -Encoding UTF8
    $txt2 = Get-Content -LiteralPath $e4.exportedPath -Raw -Encoding UTF8
    $md = Get-Content -LiteralPath $e2.exportedPath -Raw -Encoding UTF8
    $ok = ($e1.success -eq 'true') -and ($e1.exportFormat -eq 'TXT') -and ($e1.exportedPath -like '*.txt') -and (Test-Path -LiteralPath $e1.exportedPath) -and ($txt1 -match ('ID: ' + [regex]::Escape($favId))) -and ($e2.success -eq 'true') -and ($e2.exportFormat -eq 'Markdown') -and ($e2.exportedPath -like '*.md') -and ($md -match '^# ') -and ($e3.success -eq 'true') -and ($e3.exportFormat -eq 'JSON') -and ($e3.exportedPath -like '*.json') -and ($j.id -eq $favId) -and ($j.type -eq 'QuickSlop') -and ($e4.success -eq 'true') -and ($e4.exportedPath -ne $e1.exportedPath) -and (Test-Path -LiteralPath $e4.exportedPath) -and ($txt1 -eq $txt2)
    Add-Test 'export_text_formats_no_overwrite' $ok ("txt=$($e1.exportedPath); txt2=$($e4.exportedPath); md=$($e2.exportedPath); json=$($e3.exportedPath); firstUnchanged=$($txt1 -eq $txt2)")
  } catch { Add-Test 'export_text_formats_no_overwrite' $false $_.Exception.Message }

  try {
    if (-not $favId) { throw 'text record missing for export errors' }
    $eBad = New-Result (B 'VerityBridge_Content_Export' @($favId,'PDF'))
    $eNoAsset = New-Result (B 'VerityBridge_Content_Export' @($favId,'IMAGE'))
    Add-Test 'export_validation_errors' (($eBad.success -eq 'false') -and ($eBad.errorCode -eq 'UnsupportedExportFormat') -and ($eNoAsset.success -eq 'false') -and ($eNoAsset.errorCode -eq 'NoAsset')) ("badFormat=$($eBad.errorCode); noAsset=$($eNoAsset.errorCode)")
  } catch { Add-Test 'export_validation_errors' $false $_.Exception.Message }

  try {
    if (-not $mockId) { throw 'mock image missing for exports' }
    $orig = Export-Json-Meta $mockId
    $imgPath = Join-Path 'C:\ProgramData\VERITY\content-assets' $orig.assetPath
    $eImg1 = New-Result (B 'VerityBridge_Content_Export' @($mockId,'IMAGE'))
    $eImg2 = New-Result (B 'VerityBridge_Content_Export' @($mockId,'IMAGE'))
    $eComb = New-Result (B 'VerityBridge_Content_Export' @($mockId,'COMBINED'))
    $eZip = New-Result (B 'VerityBridge_Content_Export' @($mockId,'ZIP'))
    foreach ($ep in @($eImg1.exportedPath,$eImg2.exportedPath,$eComb.exportedPath,$eZip.exportedPath)) { if ($ep) { $exportedEvidence.Add($ep) } }
    $combImg = $eComb.exportedPath -replace '\.md$','-image.png'
    $h1 = (Get-FileHash -LiteralPath $eImg1.exportedPath -Algorithm SHA256).Hash.ToLower()
    $h2 = (Get-FileHash -LiteralPath $eImg2.exportedPath -Algorithm SHA256).Hash.ToLower()
    $hComb = (Get-FileHash -LiteralPath $combImg -Algorithm SHA256).Hash.ToLower()
    $combText = Get-Content -LiteralPath $eComb.exportedPath -Raw -Encoding UTF8
    $zipOk = $false; $zipEntries = @()
    if (Test-Path -LiteralPath $eZip.exportedPath) {
      $z = [System.IO.Compression.ZipFile]::OpenRead($eZip.exportedPath)
      try {
        $zipEntries = @($z.Entries | ForEach-Object { $_.FullName })
        $imgEntry = @($z.Entries | Where-Object { $_.FullName -match '\.png$' })[0]
        $mdEntry = @($z.Entries | Where-Object { $_.FullName -match '\.md$' })[0]
        if ($imgEntry -and $mdEntry) {
          $stream = $imgEntry.Open()
          $sha = [System.Security.Cryptography.SHA256]::Create()
          try { $zipHash = ([BitConverter]::ToString($sha.ComputeHash($stream)) -replace '-','').ToLower() } finally { $stream.Dispose(); $sha.Dispose() }
          $zipOk = ($zipEntries.Count -eq 2) -and ($zipHash -eq $orig.assetHash)
        }
      } finally { $z.Dispose() }
    }
    $ok = ($eImg1.success -eq 'true') -and ($eImg1.exportFormat -eq 'IMAGE') -and ($eImg1.exportedPath -like '*.png') -and (Test-Path -LiteralPath $eImg1.exportedPath) -and ($h1 -eq $orig.assetHash) -and ($eImg2.success -eq 'true') -and ($eImg2.exportedPath -ne $eImg1.exportedPath) -and ($h2 -eq $orig.assetHash) -and ($h1 -eq $h2) -and ($eComb.success -eq 'true') -and ($eComb.exportFormat -eq 'COMBINED') -and ($eComb.exportedPath -like '*.md') -and (Test-Path -LiteralPath $eComb.exportedPath) -and (Test-Path -LiteralPath $combImg) -and ($hComb -eq $orig.assetHash) -and ($combText -match '!\[Content image\]') -and ($eZip.success -eq 'true') -and ($eZip.exportFormat -eq 'ZIP') -and ($eZip.exportedPath -like '*.zip') -and $zipOk
    Add-Test 'export_image_combined_zip' $ok ("image1=$($eImg1.exportedPath); image2=$($eImg2.exportedPath); combined=$($eComb.exportedPath) imageHashMatches=$($hComb -eq $orig.assetHash); zip=$($eZip.exportedPath); zipEntries=$($zipEntries -join ',')")
  } catch { Add-Test 'export_image_combined_zip' $false $_.Exception.Message }

  # 12. Metadata has no image binary and usage tracking
  try {
    if (-not $mockId) { throw 'mock image missing for metadata test' }
    $meta = Export-Json-Meta $mockId
    $jsonFile = (New-Result (B 'VerityBridge_Content_Export' @($mockId,'JSON'))).exportedPath
    $rawJson = Get-Content -LiteralPath $jsonFile -Raw -Encoding UTF8
    $settingsRaw = B 'VerityBridge_Content_GetSettings'
    $pvRaw = (B 'VerityBridge_Content_PreviewById' @($mockId))
    $ok = ($rawJson -notmatch 'iVBORw0KGgo') -and ($rawJson.Length -lt 5000) -and ($settingsRaw -notmatch 'iVBORw0KGgo') -and ($settingsRaw -notmatch 'sk-[A-Za-z0-9]{8,}') -and (-not ($settingsRaw -match "`n")) -and ($pvRaw.Length -lt 8000) -and ($pvRaw -notmatch 'iVBORw0KGgo') -and ([int]$meta.assetBytes -gt 100) -and ($meta.assetHash -match '^[0-9a-f]{64}$') -and ($meta.assetPath -eq ($meta.id + '.png'))
    Add-Test 'metadata_no_image_binary' $ok ("recordJsonBytes=$($rawJson.Length); assetBytes=$($meta.assetBytes); assetPath=$($meta.assetPath); settingsHasBase64=$($settingsRaw -match 'iVBORw0KGgo')")
  } catch { Add-Test 'metadata_no_image_binary' $false $_.Exception.Message }

  try {
    $u0 = Get-Usage
    $rOk = New-Result (B 'VerityBridge_Content_GenerateImage' @("$runTag usage success",'Mock','',''))
    Track-Id $rOk.contentId
    $u1 = Get-Usage
    $rFail = New-Result (B 'VerityBridge_Content_GenerateImage' @("$runTag usage failure [mock:invalid]",'Mock','',''))
    Track-Id $rFail.contentId
    $u2 = Get-Usage
    $ok = ($rOk.success -eq 'true') -and ($rOk.usageUnits -eq '1') -and ($rFail.success -eq 'false') -and ($rFail.usageUnits -eq '0') -and ([int]$u1.items -eq ([int]$u0.items + 1)) -and ([int]$u1.usageUnits -eq ([int]$u0.usageUnits + 1)) -and ([int]$u2.items -eq ([int]$u1.items + 1)) -and ([int]$u2.usageUnits -eq [int]$u1.usageUnits)
    Add-Test 'usage_tracking' $ok ("items $($u0.items)->$($u1.items)->$($u2.items); units $($u0.usageUnits)->$($u1.usageUnits)->$($u2.usageUnits); failureUnits=$($rFail.usageUnits)")
  } catch { Add-Test 'usage_tracking' $false $_.Exception.Message }

  # 13. Delete and asset cleanup
  try {
    $r = New-Result (B 'VerityBridge_Content_GenerateImage' @("$runTag delete cleanup",'Mock','',''))
    Track-Id $r.contentId
    $assetFile = $r.previewPath
    $beforeExists = Test-Path -LiteralPath $assetFile
    $del = New-Result (B 'VerityBridge_Content_Delete' @($r.contentId))
    $afterExists = Test-Path -LiteralPath $assetFile
    $pv = New-Result (B 'VerityBridge_Content_PreviewById' @($r.contentId))
    $del2 = New-Result (B 'VerityBridge_Content_Delete' @($r.contentId))
    $exp = New-Result (B 'VerityBridge_Content_Export' @($r.contentId,'TXT'))
    $ok = ($r.success -eq 'true') -and $beforeExists -and ($del.success -eq 'true') -and (-not $afterExists) -and ($pv.success -eq 'false') -and ($pv.errorCode -eq 'InvalidContentId') -and ($del2.success -eq 'false') -and ($del2.errorCode -eq 'InvalidContentId') -and ($exp.errorCode -eq 'InvalidContentId')
    Add-Test 'delete_removes_record_and_asset' $ok ("id=$($r.contentId); assetExisted=$beforeExists; assetAfterDelete=$afterExists; previewAfter=$($pv.errorCode)")
  } catch { Add-Test 'delete_removes_record_and_asset' $false $_.Exception.Message }

  # 14. Mascot catalog mapping and compliance
  try {
    $names = B 'VerityBridge_Content_ExpressionNames'
    $expected = 'Idle,Happy,Excited,Curious,Thinking,Confused,Smug,Laughing,Sleepy,Surprised,Mischievous,Sad'
    $mapCases = @(@('EvilGrin','Mischievous'),@('Suspicious','Smug'),@('Offended','Sad'),@('Wholesome','Happy'),@('Chaos','Laughing'),@('Genius','Thinking'),@('Shocked','Surprised'),@('UnknownValue','Idle'))
    $mapOk = $true; $mapDetail = @()
    foreach ($mc in $mapCases) {
      $m = Parse-KV (B 'VerityBridge_Content_Mascot' @($mc[0]))
      if ($m.normalized -ne $mc[1]) { $mapOk = $false }
      $mapDetail += ($mc[0] + '->' + $m.normalized)
    }
    $mHappy = Parse-KV (B 'VerityBridge_Content_Mascot' @('Happy'))
    $compliance = Unesc $mHappy.compliance
    $ok = ($names -eq $expected) -and $mapOk -and ($compliance -eq 'friendly-yellow-sphere|expressions=12|fangs=no|claws=no|horror=no|artwork-free-fallback=yes')
    if ($names -ne $expected) { $mapDetail += ('namesMismatch=' + $names) }
    if ($compliance -ne 'friendly-yellow-sphere|expressions=12|fangs=no|claws=no|horror=no|artwork-free-fallback=yes') { $mapDetail += ('compliance=' + $compliance) }
    Add-Test 'mascot_catalog_and_legacy_mapping' $ok ("names=$names; mappings=$($mapDetail -join ', '); compliance=$compliance")
  } catch { Add-Test 'mascot_catalog_and_legacy_mapping' $false $_.Exception.Message }

  # 15. Migration status and preservation of existing chat/preferences data
  try {
    $uBefore = Get-Usage
    $mig1 = B 'VerityBridge_Content_Migration'
    $mig2 = B 'VerityBridge_Content_Migration'
    $uAfter = Get-Usage
    $ok = ($mig1 -match '^(migrated-\d+-to-\d+|current-\d+)$') -and ($mig2 -match '^current-\d+$') -and ($uBefore.items -eq $uAfter.items) -and ($uBefore.usageUnits -eq $uAfter.usageUnits)
    Add-Test 'migration_status_preserves_data' $ok ("first=$mig1; second=$mig2; items=$($uBefore.items)/$($uAfter.items)")
  } catch { Add-Test 'migration_status_preserves_data' $false $_.Exception.Message }

  try {
    $prefs1 = B 'VerityBridge_LoadPreferences'
    $state = Parse-KV (B 'VerityBridge_GetState')
    $c3 = $null; $cn3 = $null
    try {
      $c3 = New-Object -ComObject V83.COMConnector
      $cn3 = $c3.Connect("File=`"$Infobase`";")
      $prefs2 = [string](Call-Bridge $cn3 'VerityBridge_LoadPreferences')
      $state2 = Parse-KV ([string](Call-Bridge $cn3 'VerityBridge_GetState'))
    } finally {
      if ($cn3) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($cn3) }
      if ($c3) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($c3) }
    }
    $ok = ($prefs1.Length -gt 0) -and ($prefs1 -eq $prefs2) -and ($null -ne $state.Reply) -and ($null -ne $state.Mood) -and ($null -ne $state.Expression) -and ($state.Reply -eq $state2.Reply) -and ($state.Mood -eq $state2.Mood) -and ($state.Expression -eq $state2.Expression)
    Add-Test 'existing_chat_and_preferences_preserved' $ok ("preferencesPersistedAcrossConnection=$($prefs1 -eq $prefs2); stateMood=$($state.Mood); stateExpression=$($state.Expression)")
  } catch { Add-Test 'existing_chat_and_preferences_preserved' $false $_.Exception.Message }
}
catch {
  Add-Test 'com_suite_fatal' $false $_.Exception.Message
}
finally {
  try {
    if ($script:cn) {
      # Clean up only records created by this test run (identified by the unique run tag).
      $list = ''
      try { $list = [string](Call-Bridge $script:cn 'VerityBridge_Content_List' @($runTag,'',$false)) } catch {}
      $ids = @([regex]::Matches($list,'ct-\d+') | ForEach-Object { $_.Value } | Sort-Object -Unique)
      foreach ($tid in $script:trackedIds) { if ($ids -notcontains $tid) { $ids += $tid } }
      foreach ($id in ($ids | Sort-Object -Unique)) {
        try { [void](Call-Bridge $script:cn 'VerityBridge_Content_Delete' @($id)) } catch {}
      }
      try { [void](Call-Bridge $script:cn 'VerityBridge_Content_ResetCancel' @()) } catch {}
      try {
        if ($script:originalSettings) {
          [void](Call-Bridge $script:cn 'VerityBridge_Content_SaveSettings' @($script:originalSettings.imageProvider, $script:originalSettings.imageModel, $script:originalSettings.imageSize, [int]$script:originalSettings.timeoutSeconds, [int]$script:originalSettings.maxAttempts, [int]$script:originalSettings.maxBatch, [int]$script:originalSettings.costLimitUnits))
        }
      } catch {}
    }
  } catch {}
  if ($script:cn) { try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($script:cn) } catch {} }
  if ($connector) { try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($connector) } catch {} }
}

$detail = [pscustomobject][ordered]@{
  timestamp = (Get-Date -Format o)
  infobase = $Infobase
  runTag = $runTag
  tests = @($tests.ToArray())
}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'content_studio_com_results.json'), ($detail | ConvertTo-Json -Depth 8), (New-Object System.Text.UTF8Encoding($false)))
$failed = @($tests | Where-Object { $_.status -ne 'PASS' }).Count
if ($failed -gt 0) { exit 1 }
exit 0
