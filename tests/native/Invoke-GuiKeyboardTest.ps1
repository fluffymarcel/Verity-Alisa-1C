[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][string]$Infobase,
  [string]$ThinClient = 'D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe',
  [string]$OutDir = 'D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage055',
  [int]$TimeoutSeconds = 90,
  [int]$SendWaitMs = 8000
)
$ErrorActionPreference='Stop'
if(-not(Test-Path (Join-Path $Infobase '1Cv8.1CD'))){throw "Infobase not found: $Infobase"}
[IO.Directory]::CreateDirectory($OutDir)|Out-Null
Add-Type -AssemblyName System.Drawing
. (Join-Path $PSScriptRoot 'VerityGuiInput.ps1')

$checks=New-Object System.Collections.Generic.List[object]
function Check($name,$ok,$detail){$script:checks.Add([pscustomobject][ordered]@{name=$name;status=$(if($ok){'PASS'}else{'FAIL'});detail=$detail})}
$failure=$null;$historyFinal='';$screenshot=$null;$conversationList='';$target=[uint32]0;$mainHwnd=[long]0;$mainWindowDesc=''
$messages=@('Привет, Верити!','Я тобі довіряю','А чому?','Ты сегодня какая-то подозрительно милая','И что ты собираешься делать дальше?')
$perMessage=New-Object System.Collections.Generic.List[object]
$proc=Start-VerityGuiProcess -FilePath $ThinClient -ArgumentList @('ENTERPRISE','/F',$Infobase,'/DisableStartupDialogs','/DisableStartupMessages') -PassThru
$target=[uint32]$proc.Id
try{
  $deadline=(Get-Date).AddSeconds($TimeoutSeconds)
  do{
    $live=Get-Process -Id $target -ErrorAction SilentlyContinue
    if(-not $live){throw '1C client exited before its window was observed'}
    if($live.MainWindowHandle -ne 0 -and $live.MainWindowTitle -like '*VERITY*'){$proc=$live;break}
    Start-Sleep -Milliseconds 300
  }while((Get-Date) -lt $deadline)
  $live=Get-Process -Id $target -ErrorAction SilentlyContinue
  if(-not $live -or $live.MainWindowHandle -eq 0 -or $live.MainWindowTitle -notlike '*VERITY*'){throw 'Timed out waiting for VERITY window'}
  $proc=$live
  $win=Get-VerityMainWindow -TargetPid $target
  $mainHwnd=$win.Hwnd
  if($mainHwnd -ne 0){$mainWindowDesc=[VerityGuiInput]::Desc($mainHwnd)}
  [void](Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd)
  Check 'window_identity' ($proc.MainWindowTitle -like '*VERITY*' -and $mainHwnd -ne 0) ("pid=$target title=[$($proc.MainWindowTitle)] hwnd=$mainHwnd")

  $all=$null;$inEl=$null;$histEl=$null;$sendEl=$null
  $treeDeadline=(Get-Date).AddSeconds(25)
  do{
    $all=Get-VerityUiaControls -TargetPid $target
    $inEl=Find-VerityEdit -All $all -Name 'Your message'
    $histEl=Find-VerityEdit -All $all -Name 'History'
    $sendEl=Find-VerityButton -All $all -Name 'Send'
    if($inEl -and $histEl -and $sendEl){break}
    Start-Sleep -Milliseconds 250
  }while((Get-Date) -lt $treeDeadline)
  Check 'controls_targeted' ($inEl -and $histEl -and $sendEl) "inputEdit=$($inEl -ne $null) historyEdit=$($histEl -ne $null) sendButton=$($sendEl -ne $null)"
  if(-not($inEl -and $histEl -and $sendEl)){throw 'Target UIA Edit/Button controls not found'}
  $h0=Read-VerityValue $histEl;if($null -eq $h0){$h0=''}
  Check 'history_initial' ($true) ("len=" + $h0.Length)

  $focusOk=Set-VerityFocus -Element $inEl -TargetPid $target -TargetHwnd $mainHwnd -What 'message edit'
  Check 'keyboard_input_capability' ($focusOk -and [VerityGuiInput]::IsReady($target,$mainHwnd)) "UIA SetFocus verified foreground and GUI-thread focus on target pid=$target; SendInput calls carry adjacent preflight and before/after diagnostics"

  # Start a fresh active conversation so repeated runs are independent of prior history.
  $newBtn=Find-VerityButton -All (Get-VerityUiaControls -TargetPid $target) -Name 'New Conversation'
  $rNew=Invoke-VerityButton -Button $newBtn -TargetPid $target -TargetHwnd $mainHwnd -Name 'New Conversation'
  if(-not $rNew.SendInputCalled -or $rNew.Returned -ne $rNew.Requested){throw "New Conversation input failed: called=$($rNew.SendInputCalled) returned=$($rNew.Returned)/$($rNew.Requested) notes=$($rNew.Notes)"}
  $fresh=Wait-VerityHistory -TargetPid $target -Predicate { param($v) $v.Length -eq 0 } -TimeoutMs $SendWaitMs
  Check 'fresh_conversation_started' ($fresh.Length -eq 0) "historyLen=$($fresh.Length)"

  foreach($m in $messages){
    $item=[ordered]@{message=$m;sendInputRequested=0;sendInputReturned=0;inputValueReadBack='';inputCleared=$false;historyContainsUser=$false;historyContainsVerity=$false;latencyMs=0;error=$null}
    try{
      $sw=[Diagnostics.Stopwatch]::StartNew()
      $edit=Find-VerityEdit -All (Get-VerityUiaControls -TargetPid $target) -Name 'Your message'
      if(-not (Set-VerityFocus -Element $edit -TargetPid $target -TargetHwnd $mainHwnd -What 'message edit')){throw 'foreground/focus not verified for message edit'}
      if(-not (Clear-VerityText -Element $edit -TargetPid $target -TargetHwnd $mainHwnd -Phase 'message:clear')){throw 'input did not clear before typing'}
      $tr=Send-VerityText -Text $m -TargetPid $target -TargetHwnd $mainHwnd -Phase 'message:type'
      $item.sendInputRequested=$tr.Requested;$item.sendInputReturned=$tr.Returned
      if(-not $tr.SendInputCalled){throw "typing preflight refused: $($tr.Notes)"}
      if($tr.Returned -ne $tr.Requested){throw "typing SendInput returned $($tr.Returned)/$($tr.Requested) error=$($tr.LastError) notes=$($tr.Notes)"}
      $item.inputValueReadBack=Wait-VerityValue -Element $edit -Expected $m -TimeoutMs 3000
      if($item.inputValueReadBack -ne $m){throw "edit readback mismatch: got [$($item.inputValueReadBack)]"}
      $histBefore=Read-VerityValue (Find-VerityEdit -All (Get-VerityUiaControls -TargetPid $target) -Name 'History')
      if($null -eq $histBefore){$histBefore=''}
      $lenBefore=$histBefore.Length
      $sendBtn=Find-VerityButton -All (Get-VerityUiaControls -TargetPid $target) -Name 'Send'
      $sr=Invoke-VerityButton -Button $sendBtn -TargetPid $target -TargetHwnd $mainHwnd -Name 'Send'
      if(-not $sr.SendInputCalled){throw "Send preflight refused: $($sr.Notes)"}
      if($sr.Returned -ne $sr.Requested){throw "Send SendInput returned $($sr.Returned)/$($sr.Requested) error=$($sr.LastError) notes=$($sr.Notes)"}
      $newHist=Wait-VerityHistory -TargetPid $target -Predicate { param($v) $v.Length -gt $lenBefore -and $v -match [regex]::Escape($m) } -TimeoutMs $SendWaitMs
      $sw.Stop();$item.latencyMs=$sw.ElapsedMilliseconds
      $item.historyContainsUser=($newHist -match ('USER:\s*' + [regex]::Escape($m)))
      $idx=$newHist.IndexOf($m)
      $tail=if($idx -ge 0){$newHist.Substring($idx)}else{''}
      $item.historyContainsVerity=($tail -match '(?m)^(?:\[\d{2}:\d{2}:\d{2}\]\s*)?VERITY:')
      $item.inputCleared=([string](Read-VerityValue (Find-VerityEdit -All (Get-VerityUiaControls -TargetPid $target) -Name 'Your message')) -eq '')
      $historyFinal=$newHist
    }catch{$item.error=($_.Exception.GetType().Name+': '+$_.Exception.Message)}
    $perMessage.Add($item)
    if($item.error -or -not $item.historyContainsUser){break}
  }
  $submitted=@($perMessage|Where-Object{$_.historyContainsUser -and $_.historyContainsVerity -and $_.inputCleared}).Count
  Check 'message_submission' ($submitted -eq $messages.Count) "$submitted/$($messages.Count) messages persisted with assistant reply and cleared input"

  $dupOk=$true;$dupDetail=@()
  foreach($m in $messages){
    $n=[regex]::Matches($historyFinal,'(?m)^(?:\[\d{2}:\d{2}:\d{2}\]\s*)?USER:\s*'+[regex]::Escape($m)+'\s*$').Count
    $dupDetail+="$n"; if($n -ne 1){$dupOk=$false}
  }
  Check 'no_duplicate_user_messages' $dupOk ("occurrences=" + ($dupDetail -join ','))
  $uniFrag=@('Привет','довіряю','подозрительно')
  $uniPresent=0;foreach($frag in $uniFrag){if($historyFinal -match [regex]::Escape($frag)){$uniPresent++}}
  Check 'unicode_preserved' ($uniPresent -eq $uniFrag.Count) "$uniPresent/$($uniFrag.Count) fragments present"
  $orderOk=$true;$pos=-1
  foreach($m in $messages){$p=$historyFinal.IndexOf('USER: '+$m);if($p -lt $pos){$orderOk=$false};$pos=$p}
  Check 'ordering_preserved' $orderOk 'USER lines appear in submission order'
  $replyCount=[regex]::Matches($historyFinal,'(?m)^(?:\[\d{2}:\d{2}:\d{2}\]\s*)?VERITY:').Count
  Check 'assistant_replies_rendered' ($replyCount -ge $messages.Count) "VERITY lines=$replyCount"

  # Conversation lifecycle: create new, verify empty view, restore original and verify content.
  $newBtn=Find-VerityButton -All (Get-VerityUiaControls -TargetPid $target) -Name 'New Conversation'
  $rNew2=Invoke-VerityButton -Button $newBtn -TargetPid $target -TargetHwnd $mainHwnd -Name 'New Conversation'
  if(-not $rNew2.SendInputCalled -or $rNew2.Returned -ne $rNew2.Requested){throw "New Conversation (second) input failed: called=$($rNew2.SendInputCalled) returned=$($rNew2.Returned)/$($rNew2.Requested)"}
  $afterNew=Wait-VerityHistory -TargetPid $target -Predicate { param($v) $v.Length -eq 0 } -TimeoutMs $SendWaitMs
  Check 'new_conversation_resets_view' ($afterNew.Length -eq 0) "historyLenAfterNew=$($afterNew.Length)"

  $listAfter=Read-VerityValue (Find-VerityEdit -All (Get-VerityUiaControls -TargetPid $target) -Name 'Saved conversations')
  $conversationList=$listAfter
  $restoreNum=$null
  foreach($line in ($listAfter -split "`n")){
    if($line -notmatch '^\[(\d+)\]'){continue}
    $lineNum=$Matches[1]
    foreach($m in $messages){
      $frag=$m.Substring(0,[Math]::Min(8,$m.Length))
      if($line.Contains($frag)){$restoreNum=$lineNum;break}
    }
    if($restoreNum){break}
  }
  if($restoreNum){
    $numEdit=Find-VerityEdit -All (Get-VerityUiaControls -TargetPid $target) -Name 'Conversation number'
    if(-not (Set-VerityFocus -Element $numEdit -TargetPid $target -TargetHwnd $mainHwnd -What 'conversation number edit')){throw 'foreground/focus not verified for conversation number edit'}
    # ConversationNumber is a 1C decimal field: empty renders as 0, so backspace
    # cannot clear it. Select all in one chord, then type the target number.
    $sel=Send-VeritySelectAll -TargetPid $target -TargetHwnd $mainHwnd -Phase 'conversation-number:select-all'
    if(-not $sel.SendInputCalled){throw "conversation number select-all preflight refused: $($sel.Notes)"}
    if($sel.Returned -ne $sel.Requested){throw "conversation number select-all failed: $($sel.Returned)/$($sel.Requested) error=$($sel.LastError) notes=$($sel.Notes)"}
    $nr=Send-VerityText -Text $restoreNum -TargetPid $target -TargetHwnd $mainHwnd -Phase 'conversation-number:type'
    if(-not $nr.SendInputCalled -or $nr.Returned -ne $nr.Requested){throw "conversation number input failed: called=$($nr.SendInputCalled) returned=$($nr.Returned)/$($nr.Requested) notes=$($nr.Notes)"}
    $numRead=Wait-VerityValue -Element $numEdit -Expected $restoreNum -TimeoutMs 3000
    Check 'conversation_number_entered' ($numRead -eq $restoreNum) "selection=Ctrl+A readBack=[$numRead]"
    $openBtn=Find-VerityButton -All (Get-VerityUiaControls -TargetPid $target) -Name 'Open'
    $or=Invoke-VerityButton -Button $openBtn -TargetPid $target -TargetHwnd $mainHwnd -Name 'Open'
    if(-not $or.SendInputCalled -or $or.Returned -ne $or.Requested){throw "Open input failed: called=$($or.SendInputCalled) returned=$($or.Returned)/$($or.Requested)"}
    $firstPersisted=@($perMessage|Where-Object{$_.historyContainsUser}|Select-Object -First 1)[0].message
    $anchor=$firstPersisted.Substring(0,[Math]::Min(8,$firstPersisted.Length))
    $restored=Wait-VerityHistory -TargetPid $target -Predicate { param($v) $v.Length -gt 0 -and $v.Contains($anchor) } -TimeoutMs $SendWaitMs
    $persistedMsgs=@($perMessage|Where-Object{$_.historyContainsUser}|ForEach-Object{$_.message})
    $restoredOk=$true
    foreach($pm in $persistedMsgs){ if($restored -notmatch [regex]::Escape($pm)){$restoredOk=$false} }
    Check 'restore_conversation_updates_view' $restoredOk "restoredConversationNumber=$restoreNum historyLen=$($restored.Length)"
    $historyFinal=$restored
  } else {
    Check 'restore_conversation_updates_view' $false "could not locate saved conversation number in list: [$listAfter]"
  }

  # Empty input guard in the active restored conversation.
  $lenBeforeEmpty=(Read-VerityValue (Find-VerityEdit -All (Get-VerityUiaControls -TargetPid $target) -Name 'History')).Length
  $sendEmptyBtn=Find-VerityButton -All (Get-VerityUiaControls -TargetPid $target) -Name 'Send'
  $er=Invoke-VerityButton -Button $sendEmptyBtn -TargetPid $target -TargetHwnd $mainHwnd -Name 'Send'
  if(-not $er.SendInputCalled -or $er.Returned -ne $er.Requested){throw "empty-input Send failed: called=$($er.SendInputCalled) returned=$($er.Returned)/$($er.Requested)"}
  $hAfter=Wait-VerityHistory -TargetPid $target -Predicate { param($v) $v.Length -ne $lenBeforeEmpty } -TimeoutMs 900
  Check 'empty_input_guard' ($hAfter.Length -eq $lenBeforeEmpty) ("lenBefore=$lenBeforeEmpty lenAfter=$($hAfter.Length)")

  $fgNow=[VerityGuiInput]::Fg()
  if([VerityGuiInput]::FgPid() -eq $target -and [VerityGuiInput]::Root($fgNow).ToInt64() -eq $mainHwnd -and $mainHwnd -ne 0){
    try{
      $rc=[VerityGuiInput]::R($mainHwnd);$w=$rc.Right-$rc.Left;$h=$rc.Bottom-$rc.Top
      if($w -gt 100 -and $h -gt 100){
        $bmp=New-Object System.Drawing.Bitmap($w,$h);$g=[System.Drawing.Graphics]::FromImage($bmp)
        $g.CopyFromScreen($rc.Left,$rc.Top,0,0,(New-Object System.Drawing.Size($w,$h)))
        $bmp.Save((Join-Path $OutDir 'gui-keyboard-success.png'),[System.Drawing.Imaging.ImageFormat]::Png)
        $g.Dispose();$bmp.Dispose();$screenshot='gui-keyboard-success.png'
      } else {$screenshot="skipped: unexpected window rect ${w}x${h}"}
    }catch{$screenshot='capture_failed: '+$_.Exception.Message}
  } else {$screenshot='skipped: target not foreground at capture time'}
}
catch{
  $failure=$_.Exception.Message
  Check 'test_execution' $false $failure
}
finally{
  $live=Get-Process -Id $target -ErrorAction SilentlyContinue
  $fgNow=[VerityGuiInput]::Fg()
  $anyFail=@($checks|Where-Object{$_.status -eq 'FAIL'}).Count -gt 0
  if($anyFail -and $live -and $mainHwnd -ne 0 -and [VerityGuiInput]::FgPid() -eq $target -and [VerityGuiInput]::Root($fgNow).ToInt64() -eq $mainHwnd){
    try{
      $rc=[VerityGuiInput]::R($mainHwnd);$w=$rc.Right-$rc.Left;$h=$rc.Bottom-$rc.Top
      if($w -gt 100 -and $h -gt 100){
        $bmp=New-Object System.Drawing.Bitmap($w,$h);$g=[System.Drawing.Graphics]::FromImage($bmp)
        $g.CopyFromScreen($rc.Left,$rc.Top,0,0,(New-Object System.Drawing.Size($w,$h)))
        $bmp.Save((Join-Path $OutDir 'gui-keyboard-failure.png'),[System.Drawing.Imaging.ImageFormat]::Png)
        $g.Dispose();$bmp.Dispose();$screenshot='gui-keyboard-failure.png'
      }
    }catch{$screenshot='capture_failed: '+$_.Exception.Message}
  } elseif($anyFail){$screenshot='skipped: target window is not the foreground window'}
  $owned=($live -and $live.Id -eq $target -and $live.Path -eq (Resolve-Path $ThinClient).Path)
  if($owned){$live.CloseMainWindow()|Out-Null;try{$live.WaitForExit(3000)|Out-Null}catch{};if(-not $live.HasExited){Stop-Process -Id $target -Force}}
}
$result=[pscustomobject][ordered]@{
  timestamp=(Get-Date -Format o);infobase=$Infobase;client=$ThinClient;targetProcessId=$target;mainWindow=$mainWindowDesc;
  inputMethod='UIA SetFocus (foreground/active/GUI-thread-focus verified) + SendInput unicode/KEYBDINPUT + Space activation on focused button; failed input is not retried';
  messages=$messages;perMessage=@($perMessage.ToArray());checks=@($checks.ToArray());history=$historyFinal;conversationList=$conversationList;screenshot=$screenshot;
  inputCalls=@([VerityGuiInput]::Calls);failure=$failure;cleanup='only the started client process was closed; history persisted in the disposable infobase'
}
[IO.File]::WriteAllText((Join-Path $OutDir 'gui-keyboard.json'),($result|ConvertTo-Json -Depth 8),(New-Object Text.UTF8Encoding($false)))
$result.checks | ForEach-Object { "$($_.status) | $($_.name) | $($_.detail)" }
if(@($checks|Where-Object{$_.status -eq 'FAIL'}).Count -gt 0){exit 1}
exit 0
