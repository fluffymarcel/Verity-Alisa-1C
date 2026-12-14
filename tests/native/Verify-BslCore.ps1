[CmdletBinding()]
param([string]$Root = "D:\Windows-Lib\1C\Verity_alisa")
$src = Join-Path $Root "src\1c"
$core = Join-Path $src "CommonModules\VerityConversationCore\Ext\Module.bsl"
$form = Join-Path $src "DataProcessors\VerityShell\Forms\MainForm\Ext\Form\Module.bsl"
$cfg = Join-Path $src "Configuration.xml"
$script:results = @()
function Add($n,$ok,$d){ $script:results += [pscustomobject]@{ name=$n; status=$(if($ok){'PASS'}else{'FAIL'}); detail=$d } }
Add 'core_module_exists' (Test-Path $core) ''
$t = [System.IO.File]::ReadAllText($core, (New-Object System.Text.UTF8Encoding($false)))
Add 'core_exports' (([regex]::Matches($t,'Function \w+\([^)]*\) Export').Count) -ge 5) ([string]([regex]::Matches($t,'Function \w+\([^)]*\) Export').Count))
Add 'core_persistence' ($t -match 'CommonSettingsStorage\.Save' -and $t -match 'CommonSettingsStorage\.Load') 'CommonSettingsStorage'
Add 'core_engine_call' ($t -match 'VerityVerityEngine\.GenerateReply') 'real production engine'
$f = [System.IO.File]::ReadAllText($form, (New-Object System.Text.UTF8Encoding($false)))
Add 'form_calls_core' ($f -match 'VerityConversationCore\.SendMessage' -and $f -match 'VerityConversationCore\.SaySomething' -and $f -match 'VerityConversationCore\.GetHistory') 'send/say/history'
Add 'form_no_engine_duplicate' (-not ($f -match 'VerityVerityEngine\.GenerateReply')) 'no duplicated generation'
Add 'mascot_binding' ($f -match 'Items\.MascotPicture\.Picture = PictureLib\.VerityExpression') ([string]([regex]::Matches($f,'Items\.MascotPicture\.Picture = PictureLib\.VerityExpression').Count))
$c = [System.IO.File]::ReadAllText($cfg, (New-Object System.Text.UTF8Encoding($false)))
Add 'config_registration' ($c -match 'VerityConversationCore') 'CommonModule registered'
$expressions = @('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked')
$missing = @(); foreach($e in $expressions){ if(-not(Test-Path (Join-Path $src "CommonPictures\VerityExpression$e\Ext\Picture\Picture.png"))){$missing += $e} }
Add 'expression_resources' ($missing.Count -eq 0) ($missing -join ',')
$script:results | ForEach-Object { "$($_.status) $($_.name) | $($_.detail)" }
$script:results | ConvertTo-Json | Set-Content -Path (Join-Path $Root 'reports\runtime-verification\stage044\bsl_core_results.json') -Encoding UTF8
if (@($results | Where-Object {$_.status -ne 'PASS'}).Count -gt 0) { exit 1 }
