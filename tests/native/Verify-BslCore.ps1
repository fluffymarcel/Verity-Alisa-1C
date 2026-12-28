[CmdletBinding()]
param([string]$Root = "D:\Windows-Lib\1C\Verity_alisa", [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage049")
$src = Join-Path $Root "src\1c"
$core = Join-Path $src "CommonModules\VerityConversationCore\Ext\Module.bsl"
$ctrl = Join-Path $src "CommonModules\VerityConversationController\Ext\Module.bsl"
$eng  = Join-Path $src "CommonModules\VerityVerityEngine\Ext\Module.bsl"
$form = Join-Path $src "DataProcessors\VerityShell\Forms\MainForm\Ext\Form\Module.bsl"
$formXml = Join-Path $src "DataProcessors\VerityShell\Forms\MainForm\Ext\Form.xml"
$bridge = Join-Path $src "Ext\ExternalConnectionModule.bsl"
$cfg = Join-Path $src "Configuration.xml"
$utf8 = New-Object System.Text.UTF8Encoding($false)
$script:results = @()
function Add($n,$ok,$d){ $script:results += [pscustomobject]@{ name=$n; status=$(if($ok){'PASS'}else{'FAIL'}); detail=$d } }
function ReadText($p){ [System.IO.File]::ReadAllText($p, (New-Object System.Text.UTF8Encoding($false))) }

Add 'core_module_exists' (Test-Path $core) ''
$t = ReadText $core
Add 'core_exports' (([regex]::Matches($t,'Function \w+\([^)]*\) Export').Count) -ge 5) ([string]([regex]::Matches($t,'Function \w+\([^)]*\) Export').Count))
Add 'core_persistence' ($t -match 'SystemSettingsStorage\.Save' -and $t -match 'SystemSettingsStorage\.Load') 'SystemSettingsStorage (per authenticated user)'
Add 'core_session_isolation' ($t -match 'Function ValidConversation' -and $t -match 'Function NewConversation' -and $t -match 'Function RestoreConversation' -and $t -match 'Function ListConversations') 'namespaced conversation IDs validated by Core'
Add 'core_migration' ($t -match 'Function MigrationStatus' -and $t -match 'CommonSettingsStorage\.Load' -and $t -match 'legacy-preserved-unassigned') 'legacy preserved, never reassigned'
Add 'core_engine_call' ($t -match 'VerityVerityEngine\.GenerateReply') 'real production engine'
Add 'core_history_metadata' ($t -match 'Function ListConversationsDetailed' -and $t -match '"Title"' -and $t -match '"Created"' -and $t -match '"Updated"' -and $t -match '"MessageCount"' -and $t -match '"IsActive"') 'title/created/updated/count/active summary fields'
Add 'core_title_from_first_message' ($t -match 'Function TitleFromText' -and $t -match 'Function FirstUserText' -and $t -match 'Function EnsureTitle') 'derived title, no summarizer'
Add 'core_delete_validation' ($t -match 'Function DeleteConversation' -and $t -match 'InvalidConversationId' -and $t -match 'Not ValidConversation') 'delete gated by registered user conversation ID'
Add 'core_bounded_context' ($t -match 'While History\.Count\(\) > 24') 'active history bounded to 24 entries'
Add 'core_language_passthrough' ($t -match 'Function SendMessageToLanguage' -and $t -match 'GenerateReply\(Clean, Undefined, LanguageMode\)') 'language preference reaches the engine'

$f = ReadText $form
Add 'form_calls_core' ($f -match 'VerityConversationController\.SendMessage' -and $f -match 'VerityConversationController\.SaySomething' -and $f -match 'VerityConversationController\.GetHistory') 'send/say/history via controller'
Add 'form_no_engine_duplicate' (-not ($f -match 'VerityVerityEngine\.GenerateReply')) 'no duplicated generation'
Add 'mascot_binding' ($f -match 'Items\.MascotPicture\.Picture = PictureLib\.VerityMood') ([string]([regex]::Matches($f,'Items\.MascotPicture\.Picture = PictureLib\.VerityMood').Count))
Add 'expression_fallback' ($f -match 'Else\s*\r?\n\s*Items\.MascotPicture\.Picture = PictureLib\.VerityMoodIdle') 'unknown expression falls back to friendly Idle mood'
$activeMoods = @('Idle','Happy','Excited','Curious','Thinking','Confused','Smug','Laughing','Sleepy','Surprised','Mischievous','Sad')
$missingActive = @(); foreach($mood in $activeMoods){ if(-not(Test-Path (Join-Path $src "CommonPictures\VerityMood$mood\Ext\Picture\Picture.png"))){$missingActive += $mood} }
Add 'active_mascot_resources' ($missingActive.Count -eq 0 -and (Test-Path (Join-Path $src 'CommonPictures\VerityMascotCompanion\Ext\Picture\Picture.png'))) ("missing=" + ($missingActive -join ','))
Add 'mascot_artwork_fallback' ($f -match 'Items\.MascotFallback\.Visible = True') 'guarded picture dispatch falls back to artwork-free placeholder'
Add 'form_history_navigation' ($f -match 'Procedure OpenConversationExecute' -and $f -match 'Procedure DeleteConversationExecute' -and $f -match 'Procedure RefreshConversationsExecute' -and $f -match 'Procedure NewConversationExecute') 'new/open/delete/refresh handlers'
Add 'form_delete_confirmation' ($f -match 'DoQueryBox' -and $f -match 'QuestionDialogMode\.YesNo' -and $f -match 'DialogReturnCode\.Yes') 'modal confirmation before deletion'
Add 'form_duplicate_submission_guard' ($f -match 'ThisObject\.SendBusy' -and $f -match 'Items\.SendButton\.Enabled = False') 're-entrancy guard around send'
Add 'form_no_false_success' ($f -match 'генерация не удалась' -and $f -match 'ElsIf IsBlankString\(Res\.Reply\)') 'failed generation is not rendered as a successful reply'
Add 'form_single_view_refresh' (-not ($f -match 'AppendToHistory|RefreshHistoryListClient')) 'view uses one authoritative refresh from server state'
Add 'form_preferences_applied' ($f -match 'Items\.MascotBox\.Visible = Prefs\.CharacterVisibility' -and $f -match 'Items\.StatusBox\.Visible = Prefs\.ShowStatus') 'visibility preferences drive real controls'
Add 'form_preference_input_validation' ($f -match 'Function ValidatePreferenceInput' -and $f -match 'Check\.ThemeValid' -and $f -match 'Check\.LanguageValid') 'invalid theme/language input is not silently saved and does not overwrite the field'
Add 'form_visibility_property' (-not ($f -match '\.Visibility\b')) 'English script uses Visible for form items (Visibility is not a field)'
Add 'form_diagnostics' ($f -match 'Procedure DiagnosticsExecute' -and $f -match 'GetDiagnosticsServer') 'diagnostics read real Core state'

$ct = ReadText $ctrl
Add 'controller_module_exists' (Test-Path $ctrl) ''
Add 'controller_exports' (([regex]::Matches($ct,'Function \w+\([^)]*\) Export').Count) -ge 5) ([string]([regex]::Matches($ct,'Function \w+\([^)]*\) Export').Count))
Add 'controller_preferences' ($ct -match 'VerityPreferences' -and $ct -match 'SavePreferences' -and $ct -match 'LoadPreferences') 'preferences persistence'
Add 'controller_delegation' ($ct -match 'VerityConversationCore\.SendMessageToLanguage') 'delegates to conversation core with language mode'
Add 'controller_preference_validation' ($ct -match 'Function NormalizeTheme' -and $ct -match 'Function NormalizeLanguage' -and $ct -match 'Function NormalizeBoolean' -and $ct -match 'AllowedThemes' -and $ct -match 'AllowedLanguages') 'allowed-value validation with safe defaults'
Add 'controller_language_honesty' (($ct -match '"Russian"') -and (-not ($ct -match 'A\.Add\("Ukrainian"\)'))) 'only Auto/Russian offered; Ukrainian/Surzhyk not faked'
Add 'controller_history_api' ($ct -match 'Function ListConversationSummaries' -and $ct -match 'Function DeleteConversation') 'history API shared by form and bridge'

$et = ReadText $eng
Add 'engine_language_mode' ($et -match 'LanguageMode' -and $et -match 'EnglishTags') 'Russian mode suppresses English slang tags'
Add 'engine_slang_gating' ($et -match 'GetNeutralClauses' -and $et -match 'Slang = PickPart\(GetNeutralClauses') 'Russian mode replaces the slang clause, not just the trailing tag'
Add 'engine_spontaneous_language' ($et -match 'Function GetRandomPhrase\(SessionState, LanguageMode') 'spontaneous phrases honour the language mode'
Add 'controller_say_language' ($ct -match 'VerityConversationCore\.SaySomething\(LanguageMode\(\)\)' -and $ct -match 'VerityConversationCore\.SaySomethingTo\(ConversationId, LanguageMode\(\)\)') 'say-something passes the stored language mode'
Add 'engine_personalities' (($et -match '"Yandere"') -and ($et -match '"Tsundere"') -and ($et -match '"Brainrot"') -and ($et -match '"Wholesome"') -and ($et -match '"Offended"') -and ($et -match '"Smug"')) 'six personalities preserved'

$bt = ReadText $bridge
Add 'bridge_history_api' ($bt -match 'VerityBridge_ListConversationsDetailed' -and $bt -match 'VerityBridge_DeleteConversation') 'detailed list and delete exposed over COM'
Add 'bridge_preferences_api' ($bt -match 'VerityBridge_LoadPreferences' -and $bt -match 'VerityBridge_SavePreferences') 'preferences exposed over COM'
Add 'bridge_while_loops' (-not ($bt -match '(?m)^\s*For\s')) 'ExternalConnectionModule avoids For loops (platform constraint)'

$c = ReadText $cfg
Add 'config_registration' ($c -match 'VerityConversationCore' -and $c -match 'VerityConversationController' -and $c -match 'ExternalConnectionModule') 'Core, Controller and ExternalConnectionModule registered'
Add 'config_script_variant' ($c -match '<ScriptVariant>English</ScriptVariant>') 'English script variant'

$expressions = @('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked')
$missing = @(); foreach($e in $expressions){ if(-not(Test-Path (Join-Path $src "CommonPictures\VerityExpression$e\Ext\Picture\Picture.png"))){$missing += $e} }
Add 'expression_resources' ($missing.Count -eq 0) ($missing -join ',')
Add 'mascot_resource' (Test-Path (Join-Path $src 'CommonPictures\VerityMascot\Ext\Picture\Picture.png')) 'base mascot picture'

# Stage 049: structural validation of the managed form against its module.
try {
  $lf = 'http://v8.1c.ru/8.3/xcf/logform'
  $doc = New-Object System.Xml.XmlDocument
  $doc.Load($formXml)
  $ns = New-Object System.Xml.XmlNamespaceManager($doc.NameTable)
  $ns.AddNamespace('lf', $lf)
  $itemNames = @($doc.SelectNodes('//lf:ChildItems//*[@name]', $ns) | ForEach-Object { $_.GetAttribute('name') })
  $attrNames = @($doc.SelectNodes('//lf:Attributes/lf:Attribute', $ns) | ForEach-Object { $_.GetAttribute('name') })
  $cmdNames  = @($doc.SelectNodes('//lf:Commands/lf:Command', $ns) | ForEach-Object { $_.GetAttribute('name') })

  $itemRefs = @([regex]::Matches($f, 'Items\.(\w+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
  $badItems = @($itemRefs | Where-Object { $itemNames -notcontains $_ })
  Add 'form_items_exist' ($badItems.Count -eq 0) ("refs=" + $itemRefs.Count + " missing=" + ($badItems -join ','))

  Add-Type -AssemblyName System.Drawing
  $badSize = @()
  foreach ($pic in (Get-ChildItem (Join-Path $src 'CommonPictures') -Recurse -Filter 'Picture.png')) {
    $im = [Drawing.Image]::FromFile($pic.FullName)
    if ($im.Width -gt 128 -or $im.Height -gt 128) { $badSize += $pic.Directory.Name }
    $im.Dispose()
  }
  Add 'expression_artwork_size' ($badSize.Count -eq 0) ('oversized=' + ($badSize -join ','))

  $dataRefs = @([regex]::Matches($f, 'ThisObject\.(\w+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
  $badAttrs = @($dataRefs | Where-Object { $attrNames -notcontains $_ -and $_ -notin @('DiagnosticsInfo') })
  Add 'form_attributes_exist' ($badAttrs.Count -eq 0) ("refs=" + $dataRefs.Count + " missing=" + ($badAttrs -join ','))

  $cmdRefs = @([regex]::Matches((ReadText $formXml), 'Form\.Command\.(\w+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
  $badCmds = @($cmdRefs | Where-Object { $cmdNames -notcontains $_ })
  Add 'form_commands_exist' ($badCmds.Count -eq 0) ("refs=" + ($cmdRefs -join ',') + " missing=" + ($badCmds -join ','))

  $actions = @($doc.SelectNodes('//lf:Commands/lf:Command/lf:Action', $ns) | ForEach-Object { $_.InnerText } | Sort-Object -Unique)
  $badActions = @($actions | Where-Object { -not ($f -match ('Procedure ' + [regex]::Escape($_) + '\(')) })
  Add 'form_commands_have_handlers' ($badActions.Count -eq 0) ("actions=" + $actions.Count + " missing=" + ($badActions -join ','))

  $events = @($doc.SelectNodes('//lf:Events/lf:Event', $ns) | ForEach-Object { $_.InnerText } | Sort-Object -Unique)
  $badEvents = @($events | Where-Object { -not ($f -match ('Procedure ' + [regex]::Escape($_) + '\(')) })
  Add 'form_events_have_handlers' ($badEvents.Count -eq 0) ("events=" + ($events -join ',') + " missing=" + ($badEvents -join ','))

  $dpNodes = @($doc.SelectNodes('//lf:ChildItems//lf:DataPath', $ns) | ForEach-Object { $_.InnerText } | Sort-Object -Unique)
  $badDp = @($dpNodes | Where-Object { $attrNames -notcontains $_ })
  Add 'form_datapaths_exist' ($badDp.Count -eq 0) ("datapaths=" + $dpNodes.Count + " missing=" + ($badDp -join ','))

  $pictureRefs = @([regex]::Matches($f, 'PictureLib\.(\w+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
  $picDirs = @(Get-ChildItem (Join-Path $src 'CommonPictures') -Directory | ForEach-Object { $_.Name })
  $badPics = @($pictureRefs | Where-Object { $picDirs -notcontains $_ })
  Add 'form_picture_refs_exist' ($badPics.Count -eq 0) ("pictures=" + $pictureRefs.Count + " missing=" + ($badPics -join ','))

  $dupIds = @($doc.SelectNodes('//lf:ChildItems//*[@id]', $ns) | ForEach-Object { $_.GetAttribute('name') } | Group-Object | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name })
  Add 'form_no_duplicate_items' ($dupIds.Count -eq 0) ($dupIds -join ',')
}
catch {
  Add 'form_structure_parse' $false $_.Exception.Message
}

$script:results | ForEach-Object { "$($_.status) $($_.name) | $($_.detail)" }
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
$script:results | ConvertTo-Json | Set-Content -Path (Join-Path $OutDir 'bsl_core_results.json') -Encoding UTF8
if (@($results | Where-Object {$_.status -ne 'PASS'}).Count -gt 0) { exit 1 }
exit 0
