[CmdletBinding()]
param(
  [string]$ThinClient = "D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe",
  [string]$Infobase = "D:\1C-Infobases\VERITY-ALISA-LOADTEST-003",
  [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage047"
)
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
Add-Type -TypeDefinition @'
using System;using System.Runtime.InteropServices;
public class FG {
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
 [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a,uint b,bool f);
 public static uint FgPid(){uint p;GetWindowThreadProcessId(GetForegroundWindow(),out p);return p;}
 public static void Try(IntPtr h){uint p;uint fg=GetWindowThreadProcessId(GetForegroundWindow(),out p);uint me=GetCurrentThreadId();AttachThreadInput(me,fg,true);SetForegroundWindow(h);AttachThreadInput(me,fg,false);}
}
'@
$proc=Start-VerityGuiProcess -FilePath $ThinClient -ArgumentList @("ENTERPRISE","/F",$Infobase,"/DisableStartupDialogs","/DisableStartupMessages") -PassThru
$pid2=[uint32]$proc.Id
for($i=0;$i -lt 30;$i++){Start-Sleep -Seconds 1;$q=Get-Process -Id $proc.Id -ErrorAction SilentlyContinue;if($q -and $q.MainWindowHandle -ne 0){break}}
Start-Sleep -Seconds 3
$ok=$false
for($i=0;$i -lt 6;$i++){[FG]::Try($proc.MainWindowHandle);Start-Sleep -Milliseconds 250;if([FG]::FgPid() -eq $pid2){$ok=$true;break}}
$status=$(if($ok){'PASS'}else{'BLOCKED'})
$detail=$(if($ok){'1C window verified as foreground; input may be considered'}else{'automation session could not verify 1C foreground; no input was sent to any application'})
$result=[pscustomobject]@{timestamp=(Get-Date -Format o);pid=$pid2;status=$status;detail=$detail}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'foreground_capability.json'),($result|ConvertTo-Json),(New-Object System.Text.UTF8Encoding($false)))
"$status foreground_capability | $detail"
$proc.CloseMainWindow()|Out-Null;Start-Sleep -Seconds 2
if(-not $proc.HasExited){Stop-Process -Id $proc.Id -Force}
if(-not $ok){exit 2}
exit 0
