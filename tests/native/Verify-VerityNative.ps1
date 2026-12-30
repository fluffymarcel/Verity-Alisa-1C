[CmdletBinding()]
param(
  [string]$Infobase = "D:\1C-Infobases\VERITY-ALISA-LOADTEST-003",
  [string]$ThinClient = "D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe",
  [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage055",
  [int]$StartupTimeoutSeconds = 90
)
$ErrorActionPreference='Stop'
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
Add-Type -AssemblyName System.Drawing
. (Join-Path $PSScriptRoot 'VerityGuiInput.ps1')

$results=New-Object System.Collections.Generic.List[string]
function Check($name,$ok,$detail){ $results.Add("$name | $(if($ok){'PASS'}else{'FAIL'}) | $detail") }
function CheckStatus($name,$status,$detail){ $results.Add("$name | $status | $detail") }

$vi=(Get-Item $ThinClient).VersionInfo.FileVersion
Check 'platform_version' ($vi -like '8.3.27.*') $vi
$p=Start-VerityGuiProcess -FilePath $ThinClient -ArgumentList @("ENTERPRISE","/F",$Infobase,"/DisableStartupDialogs","/DisableStartupMessages") -PassThru
$target=[uint32]$p.Id
$mainHwnd=[long]0
$mainWindowDesc=''
$perMessage=@();$setupErrors=@();$freshOk=$false;$failure=$null

try {
  $deadline=(Get-Date).AddSeconds($StartupTimeoutSeconds)
  do{
    $q=Get-Process -Id $target -ErrorAction SilentlyContinue
    if($q -and $q.MainWindowHandle -ne 0 -and $q.MainWindowTitle -like '*VERITY*'){break}
    Start-Sleep -Milliseconds 300
  }while((Get-Date) -lt $deadline)
  $q=Get-Process -Id $target -ErrorAction SilentlyContinue
  $win=Get-VerityMainWindow -TargetPid $target
  $mainHwnd=$win.Hwnd
  if($mainHwnd -ne 0){$mainWindowDesc=[VerityGuiInput]::Desc($mainHwnd)}
  $fgOk=Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd
  Check 'client_window' ($q -ne $null -and $q.MainWindowTitle -like '*VERITY*' -and $mainHwnd -ne 0) ([string]$q.MainWindowTitle)
  $fgHwnd=[VerityGuiInput]::Fg()
  Check 'foreground_pid' ($fgOk) ("fg=" + [VerityGuiInput]::FgPid() + " target=" + $target + " fgWindow=[" + [VerityGuiInput]::Desc($fgHwnd) + "]")

  $r=[VerityGuiInput]::R($mainHwnd);$w=$r.Right-$r.Left;$h=$r.Bottom-$r.Top
  if($fgOk -and $w -gt 100 -and $h -gt 100){
    $bmp=New-Object System.Drawing.Bitmap($w,$h);$g=[System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($r.Left,$r.Top,0,0,(New-Object System.Drawing.Size($w,$h)))
    $bmp.Save((Join-Path $OutDir 'native_startup.png'),[System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose();$bmp.Dispose()
    CheckStatus 'visual_capture' 'PASS' ("native_startup.png ${w}x${h}")
  } else {
    Remove-Item (Join-Path $OutDir 'native_startup.png') -ErrorAction SilentlyContinue
    CheckStatus 'visual_capture' 'BLOCKED' '1C window could not be brought to foreground; a screen copy would capture another application'
  }

  $treeDeadline=(Get-Date).AddSeconds(60);$all=$null;$in=$null;$send=$null;$say=$null;$hist=$null
  do{
    [void](Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd)
    $all=Get-VerityUiaControls -TargetPid $target
    $studioReady=@($all|Where-Object{$_.Current.Name -eq 'Quick Slop' -or $_.Current.Name -eq 'Chaos'}).Count -eq 2
    $in=Find-VerityEdit -All $all -Name 'Your message'
    $send=Find-VerityButton -All $all -Name 'Send'
    $say=Find-VerityButton -All $all -Name 'Скажи ещё что-нибудь'
    $hist=Find-VerityEdit -All $all -Name 'History'
    if($in -and $send -and $hist){break}
    $navChat=Find-VerityButton -All $all -Name 'Verity Chat'
    if($navChat){
      $navChatResult=Invoke-VerityButton -Button $navChat -TargetPid $target -TargetHwnd $mainHwnd -Name 'Verity Chat'
      if(-not $navChatResult.SendInputCalled){throw "Verity Chat navigation refused: $($navChatResult.Notes)"}
      Start-Sleep -Milliseconds 1200
    }
  }while((Get-Date) -lt $treeDeadline)
  function FindEl($name){foreach($e in $all){if($e.Current.Name -eq $name -or $e.Current.Name -eq ($name + ':')){return $e}}return $null}
  $all=Get-VerityUiaControls -TargetPid $target
  Check 'studio_navigation_controls' ((FindEl 'Quick Slop') -and (FindEl 'Image') -and (FindEl 'Meme') -and (FindEl 'Social') -and (FindEl 'Character') -and (FindEl 'Story') -and (FindEl 'Chaos') -and (FindEl 'Library') -and (FindEl 'Verity Chat') -and (FindEl 'Settings and AI Providers')) 'ten AI Content Studio navigation workspaces visible in UIA'
  Check 'ui_controls' ($in -and $send -and $say -and $hist) "input=$($in -ne $null) send=$($send -ne $null) say=$($say -ne $null) history=$($hist -ne $null)"
  $nav=@('Saved conversations','Conversation number','Open','Delete','Refresh list')
  $navOk=0;foreach($n in $nav){if(FindEl $n){$navOk++}}
  Check 'history_navigation_controls' ($navOk -eq $nav.Count) "$navOk/$($nav.Count) history navigation controls visible in UIA"
  $all=Get-VerityUiaControls -TargetPid $target
  $navSettings=Find-VerityButton -All $all -Name 'Settings and AI Providers'
  if($navSettings){
    $navSettingsResult=Invoke-VerityButton -Button $navSettings -TargetPid $target -TargetHwnd $mainHwnd -Name 'Settings and AI Providers'
    if(-not $navSettingsResult.SendInputCalled){throw "Settings navigation refused: $($navSettingsResult.Notes)"}
    Start-Sleep -Milliseconds 1200
  }
  $pref=@('Show VERITY mascot','Reply language (Auto or Russian)','Show timestamps in history','Show character status')
  $prefDeadline=(Get-Date).AddSeconds(6);$prefOk=0
  do{
    $all=Get-VerityUiaControls -TargetPid $target
    $prefOk=0;foreach($n in $pref){if(FindEl $n){$prefOk++}}
    if($prefOk -eq $pref.Count){break}
    Start-Sleep -Milliseconds 250
  }while((Get-Date) -lt $prefDeadline)
  Check 'preference_controls' ($prefOk -eq $pref.Count) "$prefOk/$($pref.Count) persisted preference controls visible in Settings workspace"

  $all=Get-VerityUiaControls -TargetPid $target
  $navChat=Find-VerityButton -All $all -Name 'Verity Chat'
  if($navChat){
    $navBack=Invoke-VerityButton -Button $navChat -TargetPid $target -TargetHwnd $mainHwnd -Name 'Verity Chat'
    if(-not $navBack.SendInputCalled){throw "Verity Chat navigation refused: $($navBack.Notes)"}
    Start-Sleep -Milliseconds 1200
  }

  # Start a fresh active conversation so each harness run is self-contained and idempotent.
  try{
    $btnDeadline=(Get-Date).AddSeconds(12);$newBtn=$null
    do{
      [void](Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd)
      $newBtn=Find-VerityButton -All (Get-VerityUiaControls -TargetPid $target) -Name 'New Conversation'
      if($newBtn){break}
      Start-Sleep -Milliseconds 300
    }while((Get-Date) -lt $btnDeadline)
    $rNew=Invoke-VerityButton -Button $newBtn -TargetPid $target -TargetHwnd $mainHwnd -Name 'New Conversation'
    if(-not $rNew.SendInputCalled){throw "New Conversation preflight refused: $($rNew.Notes)"}
    if($rNew.Returned -ne $rNew.Requested){throw "New Conversation SendInput returned $($rNew.Returned)/$($rNew.Requested) error=$($rNew.LastError) notes=$($rNew.Notes)"}
    $fresh=Wait-VerityHistory -TargetPid $target -Predicate { param($v) $v.Length -eq 0 } -TimeoutMs 6000
    $freshOk=($fresh.Length -eq 0)
    if(-not $freshOk){$setupErrors += "history not empty after New Conversation (len=$($fresh.Length))"}
  }catch{$setupErrors += $_.Exception.Message}

  $msgs=@('Привет, Верити!','Я тобі довіряю','А чому?','Ты сегодня какая-то подозрительно милая','И что ты собираешься делать дальше?')
  $sent=0;$lastSent='';$submissionErrors=@();$mi=0
  foreach($m in $msgs){
    $mi++;$lastError='';$typeDiag=''
    try{
      $all=Get-VerityUiaControls -TargetPid $target
      $edit=Find-VerityEdit -All $all -Name 'Your message'
      if(-not $edit){throw 'message Edit not found'}
      if(-not (Set-VerityFocus -Element $edit -TargetPid $target -TargetHwnd $mainHwnd -What 'message edit')){throw 'foreground not verified for message edit'}
      if(-not (Clear-VerityText -Element $edit -TargetPid $target -TargetHwnd $mainHwnd -Phase "message[$mi]:clear")){throw 'input did not clear before typing'}
      [void](Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd)
      if(-not (Set-VerityFocus -Element $edit -TargetPid $target -TargetHwnd $mainHwnd -What 'message edit before type')){throw 'foreground not verified before typing'}
      $typeResult=Send-VerityText -Text $m -TargetPid $target -TargetHwnd $mainHwnd -Phase "message[$mi]:type"
      $typeDiag="sendInputCalled=$($typeResult.SendInputCalled) returned=$($typeResult.Returned)/$($typeResult.Requested) error=$($typeResult.LastError) notes=$($typeResult.Notes)"
      if(-not $typeResult.SendInputCalled){throw "typing preflight refused: $($typeResult.Notes)"}
      if($typeResult.Returned -ne $typeResult.Requested){throw "typing SendInput returned $($typeResult.Returned)/$($typeResult.Requested) error=$($typeResult.LastError) notes=$($typeResult.Notes)"}
      $readBack=Wait-VerityValue -Element $edit -Expected $m -TimeoutMs 3000
      if($readBack -ne $m){throw "edit readback mismatch: got [$readBack]"}
      $histBefore=Read-VerityValue (Find-VerityEdit -All (Get-VerityUiaControls -TargetPid $target) -Name 'History')
      if($null -eq $histBefore){$histBefore=''}
      $lenBefore=$histBefore.Length
      $sendBtn=Find-VerityButton -All (Get-VerityUiaControls -TargetPid $target) -Name 'Send'
      $sendResult=Invoke-VerityButton -Button $sendBtn -TargetPid $target -TargetHwnd $mainHwnd -Name 'Send'
      if(-not $sendResult.SendInputCalled){throw "Send preflight refused: $($sendResult.Notes)"}
      if($sendResult.Returned -ne $sendResult.Requested){throw "Send SendInput returned $($sendResult.Returned)/$($sendResult.Requested) error=$($sendResult.LastError) notes=$($sendResult.Notes)"}
      $newHist=Wait-VerityHistory -TargetPid $target -Predicate { param($v) $v.Length -gt $lenBefore -and $v -match [regex]::Escape($m) } -TimeoutMs 8000
      if($newHist.Length -le $lenBefore){throw "history did not grow (before=$lenBefore after=$($newHist.Length))"}
      if($newHist -notmatch ('USER:\s*' + [regex]::Escape($m))){throw 'history lacks USER line for submitted message'}
      $sent++;$lastSent=$m
    }catch{
      $lastError=$_.Exception.Message
      $submissionErrors += "msg[$mi] error=$lastError"
      $perMessage += [pscustomobject][ordered]@{index=$mi;passed=$false;typeDiagnostic=$typeDiag;error=$lastError}
      break
    }
    $perMessage += [pscustomobject][ordered]@{index=$mi;passed=$true;typeDiagnostic=$typeDiag;error=''}
  }
  $subDetail="$sent/$($msgs.Count) messages persisted via verified-foreground keyboard input (freshConversation=$freshOk)"
  if($setupErrors.Count -gt 0){$subDetail += '; setup=' + ($setupErrors -join ' | ')}
  if($submissionErrors.Count -gt 0){$subDetail += '; ' + ($submissionErrors -join ' | ')}
  Check 'chat_submissions' ($sent -eq $msgs.Count) $subDetail
  $v=Read-VerityValue (Find-VerityEdit -All (Get-VerityUiaControls -TargetPid $target) -Name 'History')
  if($null -eq $v){$v=''}
  $hasSent=($lastSent -ne '' -and $v.Contains($lastSent))
  Check 'history_nonempty' ($v.Length -gt 20 -and $hasSent) "len=$($v.Length) containsLastSent=$hasSent via Edit ValuePattern"

  # Static expression mapping inventory
  $src="D:\Windows-Lib\1C\Verity_alisa\src\1c"
  $names=@('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked')
  $missing=@();foreach($n in $names){if(-not(Test-Path "$src\CommonPictures\VerityExpression$n\Ext\Picture\Picture.png")){$missing+=$n}}
  Check 'expression_resources' ($missing.Count -eq 0) "missing=$($missing -join ',')"
  $m=[System.IO.File]::ReadAllText("$src\DataProcessors\VerityShell\Forms\MainForm\Ext\Form\Module.bsl",(New-Object System.Text.UTF8Encoding($false)))
  $active=@('Idle','Happy','Excited','Curious','Thinking','Confused','Smug','Laughing','Sleepy','Surprised','Mischievous','Sad')
  $missingActive=@();foreach($n in $active){if(-not(Test-Path "$src\CommonPictures\VerityMood$n\Ext\Picture\Picture.png")){$missingActive+=$n}}
  Check 'active_mascot_resources' ($missingActive.Count -eq 0) "missing=$($missingActive -join ',')"
  Check 'expression_bindings' (([regex]::Matches($m,'Items\.MascotPicture\.Picture = PictureLib\.VerityMood').Count) -eq 12) ([string]([regex]::Matches($m,'Items\.MascotPicture\.Picture = PictureLib\.VerityMood').Count))
}
catch{
  $failure=$_.Exception.Message
  Check 'test_execution' $false $failure
}
finally{
  $proc2=Get-Process -Id $target -ErrorAction SilentlyContinue
  if($proc2){$proc2.CloseMainWindow()|Out-Null;Start-Sleep -Milliseconds 1500;if(-not $proc2.HasExited){Stop-Process -Id $target -Force}}
}

[System.IO.File]::WriteAllLines((Join-Path $OutDir 'results.txt'),$results,(New-Object System.Text.UTF8Encoding($false)))
$detail=[pscustomobject][ordered]@{
  timestamp=(Get-Date -Format o);infobase=$Infobase;targetProcessId=$target;mainWindow=$mainWindowDesc;
  inputMethod='UIA SetFocus (requires foreground/active VERITY window of target PID) + SendInput Unicode/KEYBDINPUT + Space activation on focused button; failed input is not retried';
  freshConversation=$freshOk;setupErrors=@($setupErrors);failure=$failure;perMessage=@($perMessage);inputCalls=@([VerityGuiInput]::Calls);results=@($results)
}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'results.json'),($detail|ConvertTo-Json -Depth 8),(New-Object System.Text.UTF8Encoding($false)))
$results | ForEach-Object { $_ }
