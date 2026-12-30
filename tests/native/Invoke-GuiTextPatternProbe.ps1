[CmdletBinding()]
param(
  [string]$Infobase = "D:\1C-Infobases\VERITY-ALISA-LOADTEST-003",
  [string]$ThinClient = "D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe",
  [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage055",
  [int]$StartupTimeoutSeconds = 90
)
$ErrorActionPreference='Stop'
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
. (Join-Path $PSScriptRoot 'VerityGuiInput.ps1')

$results=New-Object System.Collections.Generic.List[string]
function Check($name,$ok,$detail){ $results.Add("$name | $(if($ok){'PASS'}else{'FAIL'}) | $detail") }
$failure=$null;$target=[uint32]0;$mainHwnd=[long]0;$mainWindowDesc=''
$p=Start-VerityGuiProcess -FilePath $ThinClient -ArgumentList @("ENTERPRISE","/F",$Infobase,"/DisableStartupDialogs","/DisableStartupMessages") -PassThru
$target=[uint32]$p.Id
try{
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
  [void](Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd)

  $treeDeadline=(Get-Date).AddSeconds(60);$all=$null;$edit=$null;$send=$null;$hist=$null
  do{
    [void](Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd)
    $all=Get-VerityUiaControls -TargetPid $target
    $edit=Find-VerityEdit -All $all -Name 'Your message'
    $send=Find-VerityButton -All $all -Name 'Send'
    $hist=Find-VerityEdit -All $all -Name 'History'
    if($edit -and $send -and $hist){break}
    $navChat=Find-VerityButton -All $all -Name 'Verity Chat'
    if($navChat){
      $navChatResult=Invoke-VerityButton -Button $navChat -TargetPid $target -TargetHwnd $mainHwnd -Name 'Verity Chat'
      if(-not $navChatResult.SendInputCalled){throw "Verity Chat navigation refused: $($navChatResult.Notes)"}
      Start-Sleep -Milliseconds 1200
    }
  }while((Get-Date) -lt $treeDeadline)
  Check 'form_ready' ($q -ne $null -and $q.MainWindowTitle -like '*VERITY*' -and $edit -and $send -and $hist) ("pid=$target mainHwnd=$mainHwnd input=$($edit -ne $null) send=$($send -ne $null) history=$($hist -ne $null)")
  if(-not($edit -and $send -and $hist)){throw 'target UIA controls were not found'}

  $histBefore=Read-VerityValue $hist;if($null -eq $histBefore){$histBefore=''}
  $probeText='Stage055 keyboard probe'
  $val='';$inputDetail='not attempted';$typingOk=$false
  try{
    if(-not (Set-VerityFocus -Element $edit -TargetPid $target -TargetHwnd $mainHwnd -What 'message edit')){throw 'foreground/focus not verified for the message Edit'}
    if(-not (Clear-VerityText -Element $edit -TargetPid $target -TargetHwnd $mainHwnd -Phase 'probe:clear')){throw 'input field did not clear before probe typing'}
    [void](Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd)
    if(-not (Set-VerityFocus -Element $edit -TargetPid $target -TargetHwnd $mainHwnd -What 'message edit before probe type')){throw 'foreground/focus not verified before probe typing'}
    $typeResult=Send-VerityText -Text $probeText -TargetPid $target -TargetHwnd $mainHwnd -Phase 'probe:type'
    $inputDetail="method=SendInput unicode called=$($typeResult.SendInputCalled) returned=$($typeResult.Returned)/$($typeResult.Requested) error=$($typeResult.LastError) notes=$($typeResult.Notes)"
    if(-not $typeResult.SendInputCalled){throw "typing preflight refused: $($typeResult.Notes)"}
    if($typeResult.Returned -ne $typeResult.Requested){throw "typing SendInput returned $($typeResult.Returned)/$($typeResult.Requested) error=$($typeResult.LastError) notes=$($typeResult.Notes)"}
    $val=Wait-VerityValue -Element $edit -Expected $probeText -TimeoutMs 3000
    if($null -eq $val){$val=''}
    $typingOk=($val -eq $probeText)
  }catch{$inputDetail += '; error=' + $_.Exception.Message}
  Check 'edit_value_after_insert' $typingOk ("$inputDetail value=[$val]")

  $lenBefore=$histBefore.Length
  $after=$histBefore;$historyDetail='not attempted'
  try{
    if(-not $typingOk){throw 'Send skipped because typing did not complete'}
    $sendBtn=Find-VerityButton -All (Get-VerityUiaControls -TargetPid $target) -Name 'Send'
    $sendResult=Invoke-VerityButton -Button $sendBtn -TargetPid $target -TargetHwnd $mainHwnd -Name 'Send'
    $historyDetail="activation=Space on UIA-focused Send called=$($sendResult.SendInputCalled) returned=$($sendResult.Returned)/$($sendResult.Requested) error=$($sendResult.LastError) notes=$($sendResult.Notes)"
    if(-not $sendResult.SendInputCalled){throw "Send preflight refused: $($sendResult.Notes)"}
    if($sendResult.Returned -ne $sendResult.Requested){throw "Send SendInput returned $($sendResult.Returned)/$($sendResult.Requested) error=$($sendResult.LastError) notes=$($sendResult.Notes)"}
    $after=Wait-VerityHistory -TargetPid $target -Predicate { param($v) $v.Length -ne $lenBefore } -TimeoutMs 8000
  }catch{$historyDetail += '; error=' + $_.Exception.Message}
  Check 'history_changed' ($after.Length -ne $lenBefore) ("before=$lenBefore after=$($after.Length); $historyDetail")
}
catch{
  $failure=$_.Exception.Message
  Check 'test_execution' $false $failure
}
finally{
  $proc2=Get-Process -Id $target -ErrorAction SilentlyContinue
  if($proc2){$proc2.CloseMainWindow()|Out-Null;Start-Sleep -Milliseconds 1500;if(-not $proc2.HasExited){Stop-Process -Id $target -Force}}
}
[System.IO.File]::WriteAllLines((Join-Path $OutDir 'gui_textpattern_results.txt'),$results,(New-Object System.Text.UTF8Encoding($false)))
$detail=[pscustomobject][ordered]@{
  timestamp=(Get-Date -Format o);infobase=$Infobase;targetProcessId=$target;mainWindow=$mainWindowDesc;
  inputMethod='UIA SetFocus + SendInput unicode typing + Space activation on focused Send; failed input is not retried';
  failure=$failure;inputCalls=@([VerityGuiInput]::Calls);results=@($results)
}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'gui_textpattern.json'),($detail|ConvertTo-Json -Depth 8),(New-Object System.Text.UTF8Encoding($false)))
$results | ForEach-Object { $_ }
