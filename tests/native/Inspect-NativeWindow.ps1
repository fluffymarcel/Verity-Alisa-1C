[CmdletBinding()]
param(
  [string]$Infobase = "D:\1C-Infobases\VERITY-ALISA-LOADTEST-003",
  [string]$ThinClient = "D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe",
  [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage047"
)
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes,System.Drawing
$code=@'
using System;using System.Collections.Generic;using System.Text;using System.Runtime.InteropServices;
public class WN {
 public delegate bool EP(IntPtr h,IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP cb,IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p,EP cb,IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll")] public static extern IntPtr GetFocus();
 public static List<string> Top(uint pid){var r=new List<string>();EnumWindows((h,l)=>{uint q;GetWindowThreadProcessId(h,out q);if(q==pid&&IsWindowVisible(h)){var c=new StringBuilder(256);GetClassName(h,c,256);var t=new StringBuilder(256);GetWindowText(h,t,256);r.Add(h.ToInt64()+"|"+c+"|"+t);}return true;},IntPtr.Zero);return r;}
 public static List<string> Children(IntPtr p){var r=new List<string>();EnumChildWindows(p,(h,l)=>{var c=new StringBuilder(256);GetClassName(h,c,256);var t=new StringBuilder(256);GetWindowText(h,t,256);r.Add(h.ToInt64()+"|"+c+"|"+t);return true;},IntPtr.Zero);return r;}
 public static uint Thread(IntPtr h){uint p;return GetWindowThreadProcessId(h,out p);}
}
'@
Add-Type -TypeDefinition $code
$proc=Start-VerityGuiProcess -FilePath $ThinClient -ArgumentList @("ENTERPRISE","/F",$Infobase,"/DisableStartupDialogs","/DisableStartupMessages") -PassThru
$pid2=[uint32]$proc.Id
for($i=0;$i -lt 30;$i++){Start-Sleep -Seconds 1;$q=Get-Process -Id $proc.Id -ErrorAction SilentlyContinue;if($q -and $q.MainWindowHandle -ne 0){break}}
Start-Sleep -Seconds 3
$tops=[WN]::Top($pid2)
$main=[IntPtr]::Zero;foreach($t in $tops){$parts=$t -split '\|',3;if($parts[2] -like '*VERITY*'){$main=[IntPtr]::new([int64]$parts[0]);break}}
$children=@();if($main -ne [IntPtr]::Zero){$children=[WN]::Children($main)}
$root=[System.Windows.Automation.AutomationElement]::RootElement
$cond=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ProcessIdProperty,[int]$pid2)
$el=$root.FindFirst([System.Windows.Automation.TreeScope]::Subtree,$cond)
$all=@();if($el){foreach($e in $el.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
  $rect=$e.Current.BoundingRectangle
  $patterns=@();try{foreach($p in $e.GetSupportedPatterns()){$patterns+=$p.ProgrammaticName}}catch{}
  $all += [pscustomobject]@{ name=$e.Current.Name; type=$e.Current.ControlType.ProgrammaticName; class=$e.Current.ClassName; rect="$($rect.X),$($rect.Y),$($rect.Width),$($rect.Height)"; patterns=($patterns -join ',') }
}}
$focused=[System.Windows.Automation.AutomationElement]::FocusedElement
$result=[pscustomobject]@{
 timestamp=(Get-Date -Format o); pid=$pid2; mainWindow=$main.ToInt64(); mainThread=[WN]::Thread($main); topWindows=$tops; childWindows=$children
 uiaElements=$all; focusedElement=$(if($focused){$focused.Current.Name + '|' + $focused.Current.ControlType.ProgrammaticName}else{'none'})
}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'native_window_inspection.json'),($result|ConvertTo-Json -Depth 8),(New-Object System.Text.UTF8Encoding($false)))
"pid=$pid2 main=$main childCount=" + @($children).Count + " uiaCount=" + @($all).Count
"children sample: " + ((@($children)|Select-Object -First 12) -join ' ; ')
$proc.CloseMainWindow()|Out-Null;Start-Sleep -Seconds 2
if(-not $proc.HasExited){Stop-Process -Id $proc.Id -Force}
