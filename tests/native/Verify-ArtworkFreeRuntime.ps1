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
$cases=@(
  @{name='all_known_moods_dispatch';ok=($text -match 'Happy' -and $text -match 'Smug' -and $text -match 'Confused' -and $text -match 'Suspicious' -and $text -match 'Offended' -and $text -match 'EvilGrin' -and $text -match 'Wholesome' -and $text -match 'Sleepy' -and $text -match 'Chaos' -and $text -match 'Genius' -and $text -match 'Shocked' -and $text -match 'VerityExpressionIdle');detail='known expressions retain their PictureLib dispatch'}
  @{name='picture_assignment_guarded';ok=([regex]::IsMatch($text,'(?s)Procedure SetMascotExpressionClient\(ExprName\).*?\bTry\b.*?Items\.MascotPicture\.Picture\s*=.*?\bExcept\b.*?Items\.MascotPicture\.Visible\s*=\s*False.*?Items\.MascotFallback\.Visible\s*=\s*True.*?End Try;'));detail='picture assignments are guarded; failure hides picture and reveals fallback'}
  @{name='fallback_control_declared';ok=($text -match 'Items\.MascotFallback\.Visible' -and $xml.OuterXml -match 'MascotFallback');detail='neutral native fallback exists'}
  @{name='visibility_independent';ok=($text -match 'Items\.MascotBox\.Visible = ThisObject\.CharacterVisibility' -and $text -match 'Items\.StatusBox\.Visible = ThisObject\.ShowStatus');detail='character visibility/status controls remain wired'}
  @{name='conversation_pipeline_untouched';ok=($text -match 'GenerateVerityReplyServer\(UserText\)' -and $text -match 'ConversationController\.RestoreConversation' -and $text -match 'SavePreferencesAtServer');detail='send, restore and preference paths remain present'}
  @{name='no_image_substitution';ok=(-not($text -match 'New Picture|Picture\(.*https?://'));detail='no synthetic/downloaded image fallback'}
)
$result=[pscustomobject][ordered]@{timestamp=(Get-Date -Format o);summary=[pscustomobject]@{PASS=@($cases|? ok).Count;FAIL=@($cases|? {-not $_.ok}).Count};tests=@($cases|%{[pscustomobject]@{name=$_.name;status=$(if($_.ok){'PASS'}else{'FAIL'});detail=$_.detail}})}
$result|ConvertTo-Json -Depth 6
if($OutFile){[IO.File]::WriteAllText([IO.Path]::GetFullPath($OutFile),($result|ConvertTo-Json -Depth 6),(New-Object Text.UTF8Encoding($false)))}
if($result.summary.FAIL){exit 1}