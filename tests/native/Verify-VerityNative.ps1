[CmdletBinding()]
param(
  [string]$Infobase = "D:\1C-Infobases\VERITY-ALISA-LOADTEST-003",
  [string]$ThinClient = "D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe",
  [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage042"
)
$ErrorActionPreference='Continue'
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
Add-Type -AssemblyName System.Drawing,UIAutomationClient,UIAutomationTypes
$code=@'
using System;using System.Collections.Generic;using System.Runtime.InteropServices;
public class TN { public delegate bool EP(IntPtr h,IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP cb,IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h,IntPtr a,int x,int y,int cx,int cy,uint f);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int n);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a,uint b,bool f);
 [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
 [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h,bool alt);
 public struct RECT{public int Left,Top,Right,Bottom;}
 public static IntPtr TOP=new IntPtr(-1);
 public static List<IntPtr> Wins(uint p){var r=new List<IntPtr>();EnumWindows((h,l)=>{uint q;GetWindowThreadProcessId(h,out q);if(q==p&&IsWindowVisible(h))r.Add(h);return true;},IntPtr.Zero);return r;}
 public static void Force(IntPtr h){IntPtr fg=GetForegroundWindow();uint p;uint ft=GetWindowThreadProcessId(fg,out p);uint me=GetCurrentThreadId();AttachThreadInput(me,ft,true);ShowWindow(h,9);SetWindowPos(h,TOP,0,0,0,0,0x2|0x1|0x40);BringWindowToTop(h);SwitchToThisWindow(h,true);SetForegroundWindow(h);AttachThreadInput(me,ft,false);}
 public static uint FgPid(){uint p;GetWindowThreadProcessId(GetForegroundWindow(),out p);return p;}
 public static RECT R(IntPtr h){RECT r;GetWindowRect(h,out r);return r;}
}
'@
Add-Type -TypeDefinition $code
$results=New-Object System.Collections.Generic.List[string]
function Check($name,$ok,$detail){ $results.Add("$name | $(if($ok){'PASS'}else{'FAIL'}) | $detail") }
function CheckStatus($name,$status,$detail){ $results.Add("$name | $status | $detail") }

$vi=(Get-Item $ThinClient).VersionInfo.FileVersion
Check 'platform_version' ($vi -like '8.3.27.*') $vi
$p=Start-Process -FilePath $ThinClient -ArgumentList @("ENTERPRISE","/F",$Infobase,"/DisableStartupDialogs","/DisableStartupMessages") -PassThru
$target=[uint32]$p.Id
for($i=0;$i -lt 30;$i++){Start-Sleep -Seconds 1;$q=Get-Process -Id $p.Id -ErrorAction SilentlyContinue;if($q -and $q.MainWindowHandle -ne 0){break}}
Start-Sleep -Seconds 4
$best=[IntPtr]::Zero;$ba=0
foreach($hw in [TN]::Wins($target)){$r=[TN]::R($hw);$a=($r.Right-$r.Left)*($r.Bottom-$r.Top);if($a -gt $ba){$ba=$a;$best=$hw}}
for($i=0;$i -lt 10;$i++){[TN]::Force($best);Start-Sleep -Milliseconds 150;if([TN]::FgPid() -eq $target){break}}
$q=Get-Process -Id $p.Id -ErrorAction SilentlyContinue
Check 'client_window' ($q -ne $null -and $q.MainWindowTitle -like '*VERITY*') ([string]$q.MainWindowTitle)
Check 'foreground_pid' ([TN]::FgPid() -eq $target) ("fg=" + [TN]::FgPid() + " target=" + $target)
$r=[TN]::R($best);$w=$r.Right-$r.Left;$h=$r.Bottom-$r.Top
if([TN]::FgPid() -eq $target){
 $bmp=New-Object System.Drawing.Bitmap($w,$h);$g=[System.Drawing.Graphics]::FromImage($bmp)
 $g.CopyFromScreen($r.Left,$r.Top,0,0,(New-Object System.Drawing.Size($w,$h)))
 $bmp.Save((Join-Path $OutDir 'native_startup.png'),[System.Drawing.Imaging.ImageFormat]::Png)
 $g.Dispose();$bmp.Dispose()
 CheckStatus 'visual_capture' 'PASS' ("native_startup.png ${w}x${h}")
} else {
 Remove-Item (Join-Path $OutDir 'native_startup.png') -ErrorAction SilentlyContinue
 CheckStatus 'visual_capture' 'BLOCKED' '1C window could not be brought to foreground; a screen copy would capture another application'
}

$root=[System.Windows.Automation.AutomationElement]::RootElement
$cond=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ProcessIdProperty,[int]$target)
$el=$root.FindFirst([System.Windows.Automation.TreeScope]::Subtree,$cond)
$all=if($el){$el.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)}else{$null}
function FindEl($name){foreach($e in $all){if($e.Current.Name -eq $name -or $e.Current.Name -eq ($name + ':')){return $e}}return $null}
$in=FindEl 'Your message:';$send=FindEl 'Send';$say=FindEl 'Скажи ещё что-нибудь';$hist=FindEl 'History:'
Check 'ui_controls' ($in -and $send -and $say -and $hist) "input=$($in -ne $null) send=$($send -ne $null) say=$($say -ne $null) history=$($hist -ne $null)"
$nav=@('Saved conversations','Conversation number','Open','Delete','Refresh list')
$navOk=0;foreach($n in $nav){if(FindEl $n){$navOk++}}
Check 'history_navigation_controls' ($navOk -eq $nav.Count) "$navOk/$($nav.Count) history navigation controls visible in UIA"
$pref=@('Show VERITY mascot','Reply language (Auto or Russian)','Show timestamps in history','Show character status')
$prefOk=0;foreach($n in $pref){if(FindEl $n){$prefOk++}}
Check 'preference_controls' ($prefOk -eq $pref.Count) "$prefOk/$($pref.Count) persisted preference controls visible in UIA"
$msgs=@('Привет, Верити!','Я тобі довіряю','А чому?','Ты сегодня какая-то подозрительно милая','И что ты собираешься делать дальше?')
$sent=0
foreach($m in $msgs){
 if(-not $in -or -not $send){break}
 try{
  $in.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue($m)
  $send.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
  Start-Sleep -Milliseconds 700
  $sent++
 }catch{}
}
Check 'chat_submissions' ($sent -eq $msgs.Count) "$sent/$($msgs.Count) (UIA SetValue may not reach 1C form attribute)"
if($hist){
 try{ $v=$hist.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value; Check 'history_nonempty' ($v.Length -gt 20) "len=$($v.Length)" }catch{ Check 'history_nonempty' $false 'ValuePattern unavailable' }
}
# static expression mapping inventory
$src="D:\Windows-Lib\1C\Verity_alisa\src\1c"
$names=@('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked')
$missing=@();foreach($n in $names){if(-not(Test-Path "$src\CommonPictures\VerityExpression$n\Ext\Picture\Picture.png")){$missing+=$n}}
Check 'expression_resources' ($missing.Count -eq 0) "missing=$($missing -join ',')"
$m=[System.IO.File]::ReadAllText("$src\DataProcessors\VerityShell\Forms\MainForm\Ext\Form\Module.bsl",(New-Object System.Text.UTF8Encoding($false)))
Check 'expression_bindings' (([regex]::Matches($m,'Items\.MascotPicture\.Picture = PictureLib\.VerityExpression').Count) -eq 12) ([string]([regex]::Matches($m,'Items\.MascotPicture\.Picture = PictureLib\.VerityExpression').Count))

[System.IO.File]::WriteAllLines((Join-Path $OutDir 'results.txt'),$results,(New-Object System.Text.UTF8Encoding($false)))
$results | ForEach-Object { $_ }
$p.CloseMainWindow()|Out-Null;Start-Sleep -Seconds 2
if(-not $p.HasExited){Stop-Process -Id $p.Id -Force}
