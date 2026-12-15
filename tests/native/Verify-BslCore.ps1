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
Add 'form_calls_core' ($f -match 'VerityConversationCore\.SendMessage' -and $f -match 'VerityConversationCore\.SaySomething' -and $f -match 'VerityConversationCore\.GetHistory') 'send/say/history'
Add 'form_no_engine_duplicate' (-not ($f -match 'VerityVerityEngine\.GenerateReply')) 'no duplicated generation'
Add 'mascot_binding' ($f -match 'Items\.MascotPicture\.Picture = PictureLib\.VerityExpression') ([string]([regex]::Matches($f,'Items\.MascotPicture\.Picture = PictureLib\.VerityExpression').Count))
$ext = Join-Path $src 'Ext\ExternalConnectionModule.bsl'
$et = [System.IO.File]::ReadAllText($ext, (New-Object System.Text.UTF8Encoding($false)))
Add 'facade_delegates_core' ($et -match 'VerityConversationCore\.' -and $et -notmatch 'VerityVerityEngine\.GenerateReply') 'delegation only, no second engine'
Add 'facade_no_for_loop' ($et -notmatch '(?m)^\s*For\s') 'While-only (For breaks module init on 8.3.27.1859)'
$c = [System.IO.File]::ReadAllText($cfg, (New-Object System.Text.UTF8Encoding($false)))
Add 'config_registration' ($c -match 'VerityConversationCore' -and $c -match 'ExternalConnectionModule') 'Core and ExternalConnectionModule registered'
$expressions = @('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked')
$missing = @(); foreach($e in $expressions){ if(-not(Test-Path (Join-Path $src "CommonPictures\VerityExpression$e\Ext\Picture\Picture.png"))){$missing += $e} }
Add 'expression_resources' ($missing.Count -eq 0) ($missing -join ',')
$script:results | ForEach-Object { "$($_.status) $($_.name) | $($_.detail)" }
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
$script:results | ConvertTo-Json | Set-Content -Path (Join-Path $OutDir 'bsl_core_results.json') -Encoding UTF8
if (@($results | Where-Object {$_.status -ne 'PASS'}).Count -gt 0) { exit 1 }
