[CmdletBinding()]
param(
  [string]$Root = '',
  [string]$OutFile = ''
)
$ErrorActionPreference='Stop'
if([string]::IsNullOrWhiteSpace($Root)){$Root=Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))}
$module=Join-Path $Root 'src\1c\DataProcessors\VerityShell\Forms\MainForm\Ext\Form\Module.bsl'
$form=Join-Path $Root 'src\1c\DataProcessors\VerityShell\Forms\MainForm\Ext\Form.xml'
$text=[IO.File]::ReadAllText($module,(New-Object Text.UTF8Encoding($false)))
$xml=[xml][IO.File]::ReadAllText($form,(New-Object Text.UTF8Encoding($false)))
$moods=@('Idle','Happy','Excited','Curious','Thinking','Confused','Smug','Laughing','Sleepy','Surprised','Mischievous','Sad')
$missingMoods=@($moods|Where-Object{-not($text -match ('PictureLib\.VerityMood'+$_+'\b'))})
$cases=@(
  @{name='active_mascot_moods_dispatch';ok=($missingMoods.Count -eq 0 -and $xml.OuterXml -match 'VerityMascotCompanion');detail="12 active VerityMood expressions and VerityMascotCompanion; missing=$($missingMoods -join ',')"}
  @{name='picture_assignment_guarded';ok=([regex]::IsMatch($text,'(?s)Procedure SetMascotExpressionClient\(ExprName\).*?\bTry\b.*?\bExcept\b.*?Items\.MascotFallback\.Visible\s*=\s*True') -and [regex]::IsMatch($text,'(?s)Procedure SetPreviewPictureServer\(Path\).*?\bTry\b.*?\bExcept\b.*?PictureLib\.VerityMascotCompanion'));detail='mascot and local preview assignments are guarded; companion fallback preserved'}
  @{name='fallback_control_declared';ok=($text -match 'Items\.MascotFallback\.Visible' -and $xml.OuterXml -match 'MascotFallback');detail='neutral native fallback exists'}
  @{name='visibility_independent';ok=($text -match 'Items\.MascotBox\.Visible = ThisObject\.CharacterVisibility' -and $text -match 'Items\.StatusBox\.Visible = ThisObject\.ShowStatus');detail='character visibility/status controls remain wired'}
  @{name='conversation_pipeline_untouched';ok=($text -match 'GenerateVerityReplyServer\(UserText\)' -and $text -match 'ConversationController\.RestoreConversation' -and $text -match 'SavePreferencesAtServer');detail='send, restore and preference paths remain present'}
  @{name='no_image_substitution';ok=(-not($text -match '(?i)Picture\([^)]*https?://|New Picture\([^)]*https?://|Base64String\('));detail='no synthetic/downloaded/embedded image substitution; guarded local file preview allowed'}
)
$result=[pscustomobject][ordered]@{timestamp=(Get-Date -Format o);summary=[pscustomobject]@{PASS=@($cases|? ok).Count;FAIL=@($cases|? {-not $_.ok}).Count};tests=@($cases|%{[pscustomobject]@{name=$_.name;status=$(if($_.ok){'PASS'}else{'FAIL'});detail=$_.detail}})}
$result|ConvertTo-Json -Depth 6
if($OutFile){[IO.File]::WriteAllText([IO.Path]::GetFullPath($OutFile),($result|ConvertTo-Json -Depth 6),(New-Object Text.UTF8Encoding($false)))}
if($result.summary.FAIL){exit 1}
