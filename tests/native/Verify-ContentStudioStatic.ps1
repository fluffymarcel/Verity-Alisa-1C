[CmdletBinding()]
param(
  [string]$Root = 'D:\Windows-Lib\1C\Verity_alisa',
  [string]$OutDir = 'D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage059'
)
$ErrorActionPreference = 'Stop'
[System.IO.Directory]::CreateDirectory($OutDir) | Out-Null
$src = Join-Path $Root 'src\1c'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$script:results = @()
function ReadText([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return '' }
  return [System.IO.File]::ReadAllText($Path, $utf8)
}
function Add([string]$Name, [bool]$Ok, [string]$Detail) {
  $script:results += [pscustomobject]@{ name=$Name; status=$(if($Ok){'PASS'}else{'FAIL'}); detail=$Detail }
}
function Has([string]$Text, [string]$Pattern) { return [regex]::IsMatch($Text, $Pattern) }

$core = ReadText (Join-Path $src 'CommonModules\VerityContentStudioCore\Ext\Module.bsl')
$svc = ReadText (Join-Path $src 'CommonModules\VerityContentStudioService\Ext\Module.bsl')
$prov = ReadText (Join-Path $src 'CommonModules\VerityImageProviderServer\Ext\Module.bsl')
$cat = ReadText (Join-Path $src 'CommonModules\VerityMascotCatalog\Ext\Module.bsl')
$form = ReadText (Join-Path $src 'DataProcessors\VerityShell\Forms\MainForm\Ext\Form\Module.bsl')
$formXml = ReadText (Join-Path $src 'DataProcessors\VerityShell\Forms\MainForm\Ext\Form.xml')
$bridge = ReadText (Join-Path $src 'Ext\ExternalConnectionModule.bsl')
$cfg = ReadText (Join-Path $src 'Configuration.xml')
$secret = ReadText (Join-Path $src 'CommonModules\VeritySecretStoreServer\Ext\Module.bsl')
$http = ReadText (Join-Path $src 'CommonModules\VerityHttpTransportServer\Ext\Module.bsl')

# Module registration and server boundary
$modules = @('VerityMascotCatalog','VerityContentStudioCore','VeritySecretStoreServer','VerityHttpTransportServer','VerityJson','VerityImageProviderServer','VerityContentStudioService')
$missingMods = @($modules | Where-Object { $cfg -notmatch ('<CommonModule>' + $_ + '</CommonModule>') })
Add 'modules_registered' ($missingMods.Count -eq 0) ('missing=' + ($missingMods -join ','))
$badMeta = @()
foreach ($m in @('VerityContentStudioCore','VerityContentStudioService','VerityImageProviderServer','VerityMascotCatalog','VeritySecretStoreServer','VerityHttpTransportServer')) {
  $mx = ReadText (Join-Path $src ("CommonModules\$m.xml"))
  if (-not ($mx -match '<Server>true</Server>' -and $mx -match '<ExternalConnection>true</ExternalConnection>')) { $badMeta += $m }
}
Add 'server_external_connection_metadata' ($badMeta.Count -eq 0) ('missing server/external flags=' + ($badMeta -join ','))
Add 'secret_store_not_client' (-not ($secret -match '<ClientManagedApplication>true|<ClientOrdinaryApplication>true') -and $secret -match 'C:\\ProgramData\\VERITY\\secrets' -and $secret -match 'Never returns the secret value') 'server-only secret reference resolution'

# Provider-neutral contract and image provider classification
Add 'openai_adapter_contract' ($prov -match 'https://api\.openai\.com/v1/images/generations' -and $prov -match '/v1/images/generations' -and $prov -match 'b64_json' -and $prov -match 'VeritySecretStoreServer\.Resolve\("openai\.images"\)' -and $prov -match 'Authorization' -and $prov -match '"Bearer " \+ Secret\.Value') 'documented Images API + operator secret reference'
Add 'provider_classification_labels' ($prov -match 'REAL - CONFIGURED - NOT VERIFIED' -and $prov -match 'REAL - NOT CONFIGURED - NOT VERIFIED' -and $prov -match 'MOCK ONLY' -and $prov -match 'NOT IMPLEMENTED' -and $prov -match 'Verified = False') 'REAL/MOCK ONLY/NOT IMPLEMENTED/UNVERIFIED labels'
$codes = @('MissingCredential','TransportFailure','Timeout','InvalidResponse','InvalidCredential','RateLimited','Cancelled','UnsupportedProvider','EmptyPrompt','ModelOrEndpointUnavailable','RequestTooLarge','ProviderUnavailable','ProviderError')
$missingCodes = @($codes | Where-Object { $prov -notmatch $_ })
Add 'provider_error_codes_structured' ($missingCodes.Count -eq 0) ('missing=' + ($missingCodes -join ','))
Add 'no_hardcoded_credentials' (-not (Has ($prov + $svc + $form + $bridge) '\bsk-[A-Za-z0-9]{8,}') -and -not (Has $form 'Bearer\s+[A-Za-z0-9]') -and -not (Has $formXml '(?i)Attribute name="[^"]*(Key|Token|Password|Secret)')) 'no key literals, no credential form fields'
Add 'no_secret_in_result_contract' ($prov -match 'Function NewResult\(\)' -and -not ($prov -match 'R\.Insert\("(?:Secret|Credential|Authorization|Headers)?(?:Value)?",')) 'provider result structure contains no credential field'
Add 'http_transport_tls_timeout' ($http -match 'New HTTPConnection\(Host, Port, , , , TimeoutSeconds, New OpenSSLSecureConnection\(\)\)' -and $http -match 'MaxResponseBytes') 'HTTPS + timeout + response size cap'
Add 'retry_policy_bounded' ($prov -match 'Function ShouldRetry' -and $prov -match 'ErrorCode = "TransportFailure" Or ErrorCode = "Timeout" Or ErrorCode = "RateLimited" Or ErrorCode = "ProviderUnavailable"' -and $prov -match 'If MaxAttempts > 3 Then MaxAttempts = 3') 'retry only transient errors, max 3 attempts'
Add 'mock_isolated_from_real' ($prov -match 'If P = "OpenAI" Then\s*\r?\n\s*One = GenerateOpenAI\(' -and $prov -match 'ElsIf P = "Mock" Then\s*\r?\n\s*One = GenerateMock\(' -and $prov -match 'MockPngBase64' -and $prov -match 'Not real image generation' -and -not ($prov -match 'GenerateOpenAI[\s\S]{0,200}MockPngBase64')) 'Mock deterministic provider separated from OpenAI path'
Add 'mock_trigger_contract' ($prov -match '\[mock:timeout\]' -and $prov -match '\[mock:rate-limit\]' -and $prov -match '\[mock:invalid\]' -and $prov -match '\[mock:unauthorized\]') 'deterministic error triggers'
Add 'provider_neutral_service' ($svc -match 'VerityImageProviderServer\.Generate\(Req\)' -and $svc -notmatch 'HTTPConnection|api\.openai\.com|New Picture') 'service delegates to provider module, no direct network/UI code'
Add 'no_automatic_social_publishing' (-not (Has ($svc + $form) '(?i)(api\.telegram\.org|graph\.facebook\.com|instagram\.com/|api\.twitter\.com|api\.x\.com)') -and $svc -match 'Publishing: manual only' -and $prov -match 'Automatic social publishing is not implemented') 'no social network endpoints or auto-publish path'

# Persistence, safety and exports
Add 'metadata_no_image_binary' ($core -match 'SaveField\(Id, "AssetPath"' -and $core -match 'SaveField\(Id, "AssetHash"' -and -not ($core -match 'SaveField\(Id, "(?:Image|Asset)?Base64') -and -not (Has $core 'SaveField\(Id, "Body"[^;]*GetBinaryData') -and -not ($core -match 'SaveRecord[\s\S]{0,1200}Base64')) 'records store path/mime/size/hash, never image bytes'
Add 'asset_path_safety' ($core -match 'Function SafeAssetRelative' -and $core -match 'Function AssetFullPath' -and $core -match 'Find\(Relative, "\.\."\) > 0' -and $core -match 'Return Id \+ "\." \+ Ext;' -and $core -match 'GetBinaryDataFromBase64String\(Base64Text\)' -and $core -match 'Hasher\.Append\(Binary\)') 'ID+extension filenames, traversal rejection, SHA-256 hash'
Add 'asset_cleanup_on_delete' ($core -match 'Function DeleteAsset' -and $core -match 'DeleteFiles\(Full\)' -and $core -match 'DeleteRecord[\s\S]{0,400}DeleteAsset\(Rec\)') 'asset deleted with metadata'
Add 'library_crud_existence_guards' ($core -match 'Function RecordExists' -and (([regex]::Matches($svc,'VerityContentStudioCore\.RecordExists\(Id\)')).Count -ge 5)) 'preview/favorite/regenerate/delete/export reject missing IDs'
Add 'settings_bounds' ($core -match 'ClampNumber\(TimeoutSeconds, 5, 180, 45\)' -and $core -match 'ClampNumber\(MaxAttempts, 1, 3, 2\)' -and $core -match 'ClampNumber\(MaxBatch, 1, 8, 4\)' -and $core -match 'ClampNumber\(CostLimit, 1, 100, 4\)') 'timeout/attempts/batch/cost normalized'
Add 'batch_limits' ($svc -match 'InvalidBatchCount' -and $svc -match 'BatchLimitExceeded' -and $svc -match 'ReqCount > Settings\.MaxBatch') 'social batch count validated against per-user max'
Add 'cost_safeguard' ($svc -match 'CostLimitExceeded' -and $svc -match 'If CostLimit < 1 Then' -and $core -match 'UsageUnits' -and $core -match 'Function UsageSummary') 'cost units guard + usage summary'
Add 'cancel_support' ($core -match 'CancelRequested' -and $svc -match 'Function CancelActiveGeneration' -and $svc -match 'Function ResetCancellation' -and $prov -match 'If IsCancelled\(\) Then') 'cooperative cancellation before request/attempt/batch'
Add 'export_formats' ($svc -match '"TXT"' -and $svc -match '"MARKDOWN"' -and $svc -match '"JSON"' -and $svc -match '"IMAGE"' -and $svc -match '"COMBINED"' -and $svc -match '"ZIP"' -and $svc -match 'New ZipFileWriter\(ZipDest\)' -and $svc -match 'ZW\.Add\(TextDest\)' -and $svc -match 'ZW\.Add\(ImgDest\)') 'TXT/Markdown/JSON/Image/Combined/ZIP'
Add 'export_no_overwrite' ($svc -match 'Function UniqueBase' -and $svc -match 'If F\.Exists\(\) Then' -and $svc -match 'Counter = Counter \+ 1') 'timestamped unique base checked across extensions'
Add 'migrations_preserve_legacy' ($core -match 'Function MigrationStatus' -and $core -match 'migrated-' -and $core -match 'Function SemanticTitle|Function LoadRecord' -and $core -match 'SafeString\(LoadField') 'legacy metadata read with safe defaults, schema recorded'

# Native form metadata and interactions
Add 'form_ten_workspaces' (([regex]::Matches($formXml,'<Button name="Nav(?:QuickSlop|Image|Meme|Social|Character|Story|Chaos|Library|Chat|Settings)"')).Count -eq 10 -and $form -match 'Procedure NavQuickSlopExecute' -and $form -match 'Procedure NavImageExecute' -and $form -match 'Procedure NavMemeExecute' -and $form -match 'Procedure NavSocialExecute' -and $form -match 'Procedure NavCharacterExecute' -and $form -match 'Procedure NavStoryExecute' -and $form -match 'Procedure NavChaosExecute' -and $form -match 'Procedure NavLibraryExecute' -and $form -match 'Procedure NavChatExecute' -and $form -match 'Procedure NavSettingsExecute') '10 nav buttons with handlers including Random Chaos'
$hiddenGroups = @('StudioImageGroup','StudioMemeGroup','StudioSocialGroup','StudioCharacterGroup','StudioStoryGroup','StudioChaosGroup','StudioLibraryGroup','ChatGroup','SettingsGroup','AiProviderGroup')
$notHidden = @()
foreach ($g in $hiddenGroups) {
  $m = [regex]::Match($formXml, '(?s)<UsualGroup name="' + $g + '"[^>]*>(.*?)</UsualGroup>')
  if (-not $m.Success -or $m.Groups[1].Value -notmatch '<Visible>false</Visible>') { $notHidden += $g }
}
Add 'workspaces_hidden_by_default' ($notHidden.Count -eq 0) ('not hidden=' + ($notHidden -join ','))
Add 'quick_slop_default_visible' (-not ([regex]::Match($formXml, '<UsualGroup name="StudioQuickGroup"[^>]*>').Value -match '<Visible>false') -and -not ([regex]::Match($formXml, '<UsualGroup name="StudioResultGroup"[^>]*>').Value -match '<Visible>false') -and $form -match 'ThisObject\.ActiveWorkspace = "QuickSlop"') 'Quick Slop and shared result visible on open'
Add 'form_content_studio_title' ((Has $cfg 'VERITY ALISA\s*[-\u2014]\s*AI Content Studio') -and ($formXml -match 'VERITY ALISA.*AI CONTENT STUDIO')) 'root title and form heading updated'
$unwired = @()
foreach ($m in [regex]::Matches($formXml, '(?s)<Button\s+name="([^"]+)"[^>]*>(.*?)</Button>')) {
  if ($m.Groups[2].Value -notmatch '<CommandName>Form\.Command\.\w+</CommandName>') { $unwired += $m.Groups[1].Value }
}
Add 'form_all_buttons_wired' ($unwired.Count -eq 0 -and (([regex]::Matches($formXml,'<Button\s+name=')).Count -ge 20)) ('unwired=' + ($unwired -join ',')) 'every button declares a command, no decorative dead buttons'
Add 'form_no_legacy_mascot_refs' (-not ($form + $formXml -match 'VerityExpression|PictureLib\.VerityMascot\b')) 'active form references no historical scary artwork'
$activeRefs = @([regex]::Matches($form + $formXml, 'PictureLib\.(VerityMood\w+|VerityMascotCompanion)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$expectedRefs = @('VerityMascotCompanion') + @('Idle','Happy','Excited','Curious','Thinking','Confused','Smug','Laughing','Sleepy','Surprised','Mischievous','Sad' | ForEach-Object { "VerityMood$_" })
$missingRefs = @($expectedRefs | Where-Object { $activeRefs -notcontains $_ })
Add 'form_active_mascot_refs' ($missingRefs.Count -eq 0) ('missing=' + ($missingRefs -join ','))
Add 'form_mascot_guarded_fallback' ($form -match 'Procedure SetMascotExpressionClient' -and $form -match 'Try' -and $form -match 'Items\.MascotFallback\.Visible = True' -and $form -match 'Except' -and $form -match 'Items\.MascotPicture\.Visible = False') 'picture assignment guarded, artwork-free placeholder'
Add 'form_preview_guarded' ($form -match 'Procedure SetPreviewPictureServer' -and $form -match 'Items\.ContentPreview\.Picture = New Picture\(Path\)' -and $form -match 'Items\.ContentPreview\.Picture = PictureLib\.VerityMascotCompanion' -and $form -match 'If F\.Exists\(\) Then' -and $formXml -match '<PictureDecoration name="ContentPreview"') 'local file preview attempt guarded with companion fallback (thin-client rendering NOT VERIFIED)'
Add 'form_copy_fallback_honest' ($form -match 'LibraryCopyServer' -and $form -match 'Ctrl\+C' -and -not (Has $form '(?i)Clipboard\.SetText|SetClipboard')) 'copy uses selectable output fallback, no unverified clipboard API claim'
Add 'quick_slop_studio_workflow' ($svc -match 'Function QuickSlopStudio\(' -and $svc -match 'Function VisualPromptFor\(' -and $svc -match 'Function FunnyCaption\(' -and $svc -match '"Caption: "' -and $svc -match '"Visual prompt: "' -and $form -match 'QuickSlopStudioServer' -and $formXml -match 'SlopIncludeImage' -and $formXml -match 'SlopVariation') 'Quick Slop plan -> visual prompt -> caption -> image -> library'
Add 'random_chaos_workflow' ($svc -match 'Function RandomChaos\(' -and $form -match 'StudioChaosGroup' -and $form -match 'ChaosGenerateExecute' -and $bridge -match 'VerityBridge_Content_RandomChaos') 'Random Chaos factory wired in service, form and COM'
Add 'bridge_content_api_exposed' (([regex]::Matches($bridge,'Function VerityBridge_Content_')).Count -ge 26) (([string]([regex]::Matches($bridge,'Function VerityBridge_Content_')).Count) + ' COM bridge functions')

# Mascot catalog, assets, provenance and fallback
$names = @([regex]::Matches($cat, 'A\.Add\("([^"]+)"\)') | ForEach-Object { $_.Groups[1].Value })
$expectedNames = @('Idle','Happy','Excited','Curious','Thinking','Confused','Smug','Laughing','Sleepy','Surprised','Mischievous','Sad')
$namesOk = ($names.Count -eq 12) -and (@($expectedNames | Where-Object { $names -notcontains $_ }).Count -eq 0)
Add 'mascot_catalog_twelve' $namesOk ('names=' + ($names -join ','))
Add 'mascot_legacy_mapping' ($cat -match '"Suspicious", "Smug"' -or $cat -match 'V = "Suspicious"[\s\S]{0,120}"Smug"') 'legacy expression names map to friendly moods'
Add 'mascot_compliance_terms' ($cat -match 'fangs=no\|claws=no\|horror=no\|artwork-free-fallback=yes') 'catalog declares no fangs/claws/horror and fallback'
$assetDir = Join-Path $Root 'assets\verity_expressions\v0.3.0'
$manifest = $null
try { $manifest = Get-Content -LiteralPath (Join-Path $assetDir 'manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $manifest = $null }
Add 'mascot_manifest_schema' ($manifest -ne $null -and $manifest.schemaVersion -eq 2 -and $manifest.generatedOn -eq '2026-12-24' -and @($manifest.expressions).Count -eq 12 -and $manifest.termsStatus -match 'UNRESOLVED' -and $manifest.designPrompt -match 'no fangs' -and $manifest.designPrompt -match 'no claws' -and $manifest.designPrompt -match 'no horror') 'manifest has date, prompt, 12 expressions, unresolved terms'
$hashBad = @(); $missingFiles = @()
if ($manifest) {
  foreach ($e in $manifest.expressions) {
    $mPath = Join-Path $Root ($e.master -replace '/','\')
    $aPath = Join-Path $Root ($e.active -replace '/','\')
    if (-not (Test-Path -LiteralPath $mPath)) { $missingFiles += $e.master; continue }
    if (-not (Test-Path -LiteralPath $aPath)) { $missingFiles += $e.active; continue }
    if ((Get-FileHash -LiteralPath $mPath -Algorithm SHA256).Hash.ToLower() -ne $e.masterSha256) { $hashBad += $e.master }
    if ((Get-FileHash -LiteralPath $aPath -Algorithm SHA256).Hash.ToLower() -ne $e.activeSha256) { $hashBad += $e.active }
  }
}
Add 'mascot_asset_hashes' ($manifest -ne $null -and $missingFiles.Count -eq 0 -and $hashBad.Count -eq 0) ('missing=' + ($missingFiles -join ',') + ' hashMismatch=' + ($hashBad -join ','))
$provMd = ReadText (Join-Path $assetDir 'PROVENANCE.md')
Add 'mascot_provenance_document' ($provMd -match '2026-12-24' -and $provMd -match 'Stage 059' -and $provMd -match 'UNRESOLVED' -and $provMd -match 'Design prompt' -and $provMd -match 'no fangs') 'date, stage, prompt, unresolved terms recorded'
Add 'historical_artwork_preserved' ((Test-Path -LiteralPath (Join-Path $Root 'assets\verity_expressions\v0.2.0\MANIFEST.md')) -and @(Get-ChildItem -LiteralPath (Join-Path $Root 'assets\verity_expressions\v0.2.0') -Filter '*.png').Count -ge 13 -and (Test-Path -LiteralPath (Join-Path $src 'CommonPictures\VerityMascot\Ext\Picture\Picture.png'))) 'v0.2.0 masters and legacy CommonPictures retained'
Add 'mascot_companion_resource' (Test-Path -LiteralPath (Join-Path $src 'CommonPictures\VerityMascotCompanion\Ext\Picture\Picture.png')) 'default companion resource present'

try {
  Add-Type -AssemblyName System.Drawing
  $badDims = @()
  foreach ($e in $manifest.expressions) {
    $mImg = [System.Drawing.Image]::FromFile((Join-Path $Root ($e.master -replace '/','\')))
    if ($mImg.Width -ne 512 -or $mImg.Height -ne 512) { $badDims += "$($e.master):$($mImg.Width)x$($mImg.Height)" }
    $mImg.Dispose()
    $aImg = [System.Drawing.Image]::FromFile((Join-Path $Root ($e.active -replace '/','\')))
    if ($aImg.Width -ne 128 -or $aImg.Height -ne 128) { $badDims += "$($e.active):$($aImg.Width)x$($aImg.Height)" }
    $aImg.Dispose()
  }
  Add 'mascot_dimensions' ($badDims.Count -eq 0) ('masters=512 active=128; bad=' + ($badDims -join ','))
} catch {
  Add 'mascot_dimensions' $false $_.Exception.Message
}

# Preserved release baseline
$archive = Join-Path $Root 'dist\VERITY-ALISA-AI-v0.1.3-preview-source.zip'
if (Test-Path -LiteralPath $archive) {
  $h = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLower()
  $len = (Get-Item -LiteralPath $archive).Length
  Add 'stage058_archive_preserved' ($h -eq '8b1f5dc7d7ff5a73a0b104e4b7687bbeb776a7239e9e04747814326cfbb04815' -and $len -eq 279885) ("sha256=$h bytes=$len")
} else {
  Add 'stage058_archive_preserved' $false 'v0.1.3 archive not found'
}
$stage058 = Join-Path $Root 'reports\runtime-verification\stage058\unified_results.json'
if (Test-Path -LiteralPath $stage058) {
  $s58 = Get-Content -LiteralPath $stage058 -Raw -Encoding UTF8 | ConvertFrom-Json
  Add 'stage058_baseline_preserved' ($s58.summary.PASS -eq 109 -and $s58.summary.FAIL -eq 0 -and $s58.summary.BLOCKED -eq 3 -and $s58.summary.'NOT RUN' -eq 0) ("PASS=$($s58.summary.PASS) FAIL=$($s58.summary.FAIL) BLOCKED=$($s58.summary.BLOCKED) NOT RUN=$($s58.summary.'NOT RUN')")
} else {
  Add 'stage058_baseline_preserved' $false 'stage058 unified_results.json not found'
}

# Stage 060 hardening checks
Add 'image_payload_validation' ($prov -match 'Function ValidateImageBase64' -and $prov -match 'Function Base64Byte' -and $prov -match 'B0 = 137 And B1 = 80 And B2 = 78' -and $prov -match 'Base = Group \* 4 \+ 1' -and $prov -match 'Bin\.Size\(\) > 20971520' -and $prov -match 'IsJpegSofMarker' -and $prov -match 'Provider image validation failed') 'PNG/JPEG signature, dimensions and size validation'
Add 'documented_openai_options' ($prov -match 'Payload\.Insert\("quality", NormalizeQuality' -and $prov -match 'Payload\.Insert\("style", NormalizeStyle' -and $prov -match 'output_format' -and $prov -match 'Cost estimate is not exposed by the API' -and $prov -match 'Uncertain billing outcome') 'documented quality/style/output_format and no uncertain paid retry'
Add 'paid_confirmation_and_duplicate_guard' ($svc -match 'ConfirmationRequired' -and $svc -match 'DuplicateRequest' -and $svc -match 'RequestFingerprint' -and $svc -match 'AllowDuplicate' -and $formXml -match 'SlopConfirmPaid' -and $formXml -match 'ImageConfirmPaid') 'explicit paid confirmation + duplicate request fingerprint'
Add 'content_pack_and_export_dir' ($core -match 'R\.Insert\("PackId"' -and $core -match 'Function SafeExportRoot' -and $core -match 'AssetAlreadyExists' -and $svc -match 'Function DeletePack' -and $svc -match 'Function ExportPackZip' -and $formXml -match 'LibraryDeletePackButton' -and $formXml -match 'LibraryExportPackButton' -and $formXml -match 'AiExportDirectory' -and $formXml -match 'AiImageQuality' -and $formXml -match 'AiImageStyle') 'pack relationship, pack ZIP/delete, safe export dir and quality/style settings'
Add 'stage060_docs_present' ((Test-Path -LiteralPath (Join-Path $Root 'docs\IMAGE_GENERATION.md')) -and (Test-Path -LiteralPath (Join-Path $Root 'docs\CONTENT_LIBRARY.md')) -and (Test-Path -LiteralPath (Join-Path $Root 'docs\AI_PROVIDER_SETUP.md')) -and (Test-Path -LiteralPath (Join-Path $Root 'docs\QUICK_SLOP.md'))) 'Stage 060 provider/library/setup/Quick Slop docs'

# Stage 061 factory and gallery checks
Add 'stage061_shared_orchestration' ($svc -match 'Function FinalizeFactoryPack' -and $svc -match 'Function StudioVisualPrompt' -and $svc -match 'Function FactoryLanguage' -and $svc -match 'Procedure SetPackRoot' -and $svc -match 'PackBodyText' -and $bridge -match 'Function VerityBridge_ContentStudioExtras') 'shared pack orchestration with primitive snapshots'
Add 'stage061_five_factories' ($svc -match 'Function MemeStudio\(' -and $svc -match 'Function SocialStudio\(' -and $svc -match 'Function CharacterProfileStudio\(' -and $svc -match 'Function CharacterVariation\(' -and $svc -match 'Function StoryStudio\(' -and $svc -match 'Function RandomChaosStudio\(' -and $svc -match 'Function VerityStudioSuggestion\(' -and $bridge -match 'VerityBridge_Content_MemeStudio' -and $bridge -match 'VerityBridge_Content_StoryStudio') 'five wired Studio workflows + Verity suggestions'
Add 'stage061_native_ux' ($formXml -match 'MemeStyle' -and $formXml -match 'SocialIncludeImage' -and $formXml -match 'CharacterVariationButton' -and $formXml -match 'StorySceneCount' -and $formXml -match 'ChaosReroll' -and $formXml -match 'GallerySummary' -and $formXml -match 'VerityIdeaButton' -and $form -match 'Procedure GalleryPrevExecute' -and $form -match 'Procedure GalleryNextExecute' -and $form -match 'Procedure VeritySuggestExecute' -and $form -match 'Function GallerySummaryServer' -and $form -match 'thin-client thumbnail rendering is unavailable') 'Stage 061 form controls, gallery navigation and honest fallback'
Add 'stage061_no_auto_publish' (-not (Has ($svc + $form) '(?i)(api\.telegram\.org|graph\.facebook\.com|api\.twitter\.com|api\.x\.com|publish\s*\(\s*\))') -and ($svc -match 'manual only|No official platform integration') -and -not (Has $svc 'Clipboard\.SetText|RunApp\(')) 'no auto-publishing, clipboard hacks or unsafe process execution'

$script:results | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $OutDir 'content_studio_static_results.json') -Encoding UTF8
$script:results | ForEach-Object { "$($_.status) $($_.name) | $($_.detail)" }
if (@($script:results | Where-Object { $_.status -ne 'PASS' }).Count -gt 0) { exit 1 }
exit 0
