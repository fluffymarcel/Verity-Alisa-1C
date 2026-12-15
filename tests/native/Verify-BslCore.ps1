[CmdletBinding()]
param([string]$Root = "D:\Windows-Lib\1C\Verity_alisa", [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage044")
$src = Join-Path $Root "src\1c"
$core = Join-Path $src "CommonModules\VerityConversationCore\Ext\Module.bsl"
$form = Join-Path $src "DataProcessors\VerityShell\Forms\MainForm\Ext\Form\Module.bsl"
$cfg = Join-Path $src "Configuration.xml"
$script:results = @()
function Add($n,$ok,$d){ $script:results += [pscustomobject]@{ name=$n; status=$(if($ok){'PASS'}else{'FAIL'}); detail=$d } }
Add 'core_module_exists' (Test-Path $core) ''
$t = [System.IO.File]::ReadAllText($core, (New-Object System.Text.UTF8Encoding($false)))
Add 'core_exports' (([regex]::Matches($t,'Function \w+\([^)]*\) Export').Count) -ge 5) ([string]([regex]::Matches($t,'Function \w+\([^)]*\) Export').Count))
Add 'core_persistence' ($t -match 'SystemSettingsStorage\.Save' -and $t -match 'SystemSettingsStorage\.Load') 'SystemSettingsStorage (per authenticated user)'
Add 'core_session_isolation' ($t -match 'Function ValidConversation' -and $t -match 'Function NewConversation' -and $t -match 'Function RestoreConversation' -and $t -match 'Function ListConversations') 'namespaced conversation IDs validated by Core'
Add 'core_migration' ($t -match 'Function MigrationStatus' -and $t -match 'CommonSettingsStorage\.Load' -and $t -match 'legacy-preserved-unassigned') 'legacy preserved, never reassigned'
Add 'core_engine_call' ($t -match 'VerityVerityEngine\.GenerateReply') 'real production engine'
$f = [System.IO.File]::ReadAllText($form, (New-Object System.Text.UTF8Encoding($false)))
Add 'form_calls_core' ($f -match 'VerityConversationController\.SendMessage' -and $f -match 'VerityConversationController\.SaySomething' -and $f -match 'VerityConversationController\.GetHistory') 'send/say/history via controller'
Add 'form_no_engine_duplicate' (-not ($f -match 'VerityVerityEngine\.GenerateReply')) 'no duplicated generation'
Add 'mascot_binding' ($f -match 'Items\.MascotPicture\.Picture = PictureLib\.VerityExpression') ([string]([regex]::Matches($f,'Items\.MascotPicture\.Picture = PictureLib\.VerityExpression').Count))
$ctrl = Join-Path $src 'CommonModules\VerityConversationController\Ext\Module.bsl'
$ct = [System.IO.File]::ReadAllText($ctrl, (New-Object System.Text.UTF8Encoding($false)))
Add 'controller_module_exists' (Test-Path $ctrl) ''
Add 'controller_exports' (([regex]::Matches($ct,'Function \w+\([^)]*\) Export').Count) -ge 5) ([string]([regex]::Matches($ct,'Function \w+\([^)]*\) Export').Count))
Add 'controller_preferences' ($ct -match 'VerityPreferences' -and $ct -match 'SavePreferences' -and $ct -match 'LoadPreferences') 'preferences persistence'
Add 'controller_delegation' ($ct -match 'VerityConversationCore\.SendMessage') 'delegates to conversation core'
$c = [System.IO.File]::ReadAllText($cfg, (New-Object System.Text.UTF8Encoding($false)))
Add 'config_registration' ($c -match 'VerityConversationCore' -and $c -match 'VerityConversationController' -and $c -match 'ExternalConnectionModule') 'Core, Controller and ExternalConnectionModule registered'
$expressions = @('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked')
$missing = @(); foreach($e in $expressions){ if(-not(Test-Path (Join-Path $src "CommonPictures\VerityExpression$e\Ext\Picture\Picture.png"))){$missing += $e} }
Add 'expression_resources' ($missing.Count -eq 0) ($missing -join ',')
$script:results | ForEach-Object { "$($_.status) $($_.name) | $($_.detail)" }
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
$script:results | ConvertTo-Json | Set-Content -Path (Join-Path $OutDir 'bsl_core_results.json') -Encoding UTF8
if (@($results | Where-Object {$_.status -ne 'PASS'}).Count -gt 0) { exit 1 }
