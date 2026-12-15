[CmdletBinding()]
param(
  [string]$Infobase = "D:\1C-Infobases\VERITY-ALISA-LOADTEST-003",
  [string]$ThinClient = "D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe",
  [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage047"
)
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes,System.Drawing
$proc=Start-Process -FilePath $ThinClient -ArgumentList @("ENTERPRISE","/F",$Infobase,"/DisableStartupDialogs","/DisableStartupMessages") -PassThru
for($i=0;$i -lt 30;$i++){Start-Sleep -Seconds 1;$q=Get-Process -Id $proc.Id -ErrorAction SilentlyContinue;if($q -and $q.MainWindowHandle -ne 0){break}}
Start-Sleep -Seconds 3
$root=[System.Windows.Automation.AutomationElement]::RootElement
$cond=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ProcessIdProperty,[int]$proc.Id)
$form=$root.FindFirst([System.Windows.Automation.TreeScope]::Subtree,$cond)
$all=$form.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)
function Find($name){foreach($e in $all){if($e.Current.Name -eq $name){return $e}}return $null}
$in=Find 'Your message:'; $send=Find 'Send'; $hist=Find 'History:'
$results=@()
function Check($n,$ok,$d){$script:results += "$n | $(if($ok){'PASS'}else{'FAIL'}) | $d"}
Check 'form_ready' ($null -ne $form) ("pid=" + $proc.Id)
$before='';try{$before=$hist.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value}catch{}
$method='none'
try{
  $tp=$in.GetCurrentPattern([System.Windows.Automation.TextPattern]::Pattern)
  $tp.DocumentRange.InsertText('Stage047 TextPattern probe', $false)
  $method='TextPattern.InsertText'
}catch{$method='TextPattern failed: ' + $_.Exception.Message}
$in.SetFocus();Start-Sleep -Milliseconds 300
$val='';try{$val=$in.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value}catch{}
Check 'edit_value_after_insert' ($val -like '*Stage047*') ("method=$method value=" + $val)
try{$send.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke();Start-Sleep -Milliseconds 1200}catch{}
$after='';try{$after=$hist.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value}catch{}
Check 'history_changed' ($after.Length -ne $before.Length) ("before=" + $before.Length + " after=" + $after.Length)
$rect=$proc.MainWindowHandle
[System.IO.File]::WriteAllLines((Join-Path $OutDir 'gui_textpattern_results.txt'),$results,(New-Object System.Text.UTF8Encoding($false)))
$results | ForEach-Object { $_ }
$proc.CloseMainWindow()|Out-Null;Start-Sleep -Seconds 2
if(-not $proc.HasExited){Stop-Process -Id $proc.Id -Force}
