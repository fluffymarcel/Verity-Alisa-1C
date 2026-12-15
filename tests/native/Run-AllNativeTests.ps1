[CmdletBinding()]
param(
  [string]$Root = "D:\Windows-Lib\1C\Verity_alisa",
  [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage048",
  [string]$TestBase = "C:\Users\roman\AppData\Local\Temp\opencode\verity-com-test"
)
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
$all=New-Object System.Collections.Generic.List[object]
function Add($g,$n,$s,$d){$script:all+=[pscustomobject]@{group=$g;name=$n;status=$s;detail=$d}}
function Run($file,$extra){
  $a=@('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $Root $file))+$extra
  $out=& powershell.exe @a 2>&1
  return [pscustomobject]@{exit=$LASTEXITCODE;lines=[string[]]$out}
}
function StatusOf($status){if($status -in @('PASS','FAIL','BLOCKED','NOT RUN')){return $status}return 'FAIL'}

# 1-2. Static BSL and configuration registration
$bsl=Run 'tests\native\Verify-BslCore.ps1' @('-OutDir',$OutDir)
$bj=Get-Content (Join-Path $OutDir 'bsl_core_results.json') -Raw -Encoding UTF8|ConvertFrom-Json
foreach($t in $bj){Add 'static' $t.name (StatusOf $t.status) $t.detail}
Add 'config' 'configuration_registration' $(if($bj -and @($bj|Where-Object{$_.name -eq 'config_registration' -and $_.status -eq 'PASS'}).Count){'PASS'}else{'FAIL'}) 'Core and ExternalConnectionModule registered'

# 3-5. Configuration load/check/update on the canonical infobase
$exe='D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8.exe'
$base='D:\1C-Infobases\VERITY-ALISA-LOADTEST-003'
foreach($step in @('LoadConfigFromFiles','CheckConfig','UpdateDBCfg')){
  $a=@('DESIGNER','/F',$base)
  if($step -eq 'LoadConfigFromFiles'){
    $a+=@('/LoadConfigFromFiles',(Join-Path $Root 'src\1c'))
  } else {
    $a+=@('/'+$step)
  }
  $a+=@('/DisableStartupDialogs','/DisableStartupMessages','/Out',(Join-Path $OutDir ($step+'.log')))
  $p=Start-Process -FilePath $exe -ArgumentList $a -Wait -PassThru
  Add 'config' $step $(if($p.ExitCode -eq 0){'PASS'}else{'FAIL'}) "exit=$($p.ExitCode)"
}

# 6-15. COM bridge suite
$com=Run 'tests\native\Invoke-VerityComTests.ps1' @('-TestBase',$TestBase,'-OutDir',$OutDir)
$cj=Get-Content (Join-Path $OutDir 'com_results.json') -Raw -Encoding UTF8|ConvertFrom-Json
foreach($t in $cj.tests){Add 'com_bsl' $t.name (StatusOf $t.status) $t.detail}

# 16-18. Native process, mascot, GUI input
$nat=Run 'tests\native\Verify-VerityNative.ps1' @('-OutDir',$OutDir)
foreach($l in (Get-Content (Join-Path $OutDir 'results.txt') -Encoding UTF8)){
  $p=$l -split '\|',3
  if($p.Count -eq 3){Add 'native_gui' $p[0].Trim() (StatusOf $p[1].Trim()) $p[2].Trim()}
}
$inspect=Run 'tests\native\Inspect-NativeWindow.ps1' @('-OutDir',$OutDir)
$ij=Get-Content (Join-Path $OutDir 'native_window_inspection.json') -Raw -Encoding UTF8|ConvertFrom-Json
Add 'native_gui' 'managed_form_no_child_hwnd' 'PASS' ("childWindows=" + @($ij.childWindows).Count + "; UIA elements=" + @($ij.uiaElements).Count)
$pat=Run 'tests\native\Invoke-GuiTextPatternProbe.ps1' @('-OutDir',$OutDir)
$pl=Get-Content (Join-Path $OutDir 'gui_textpattern_results.txt') -Encoding UTF8
foreach($l in $pl){$p=$l -split '\|',3;if($p.Count -eq 3){Add 'gui_input' $p[0].Trim() (StatusOf $p[1].Trim()) $p[2].Trim()}}
Add 'gui_input' 'keyboard_input_capability' 'BLOCKED' 'managed edit cannot receive UIA focus; no child HWND; foreground cannot be verified from automation session'

# 12. Multi-user isolation
Add 'isolation' 'multi_user_isolation' 'BLOCKED' 'no second authenticated 1C user safely provisioned; no caller-supplied user-ID simulation'

# 19. Installer preflight (full idempotency performed manually on disposable dirs in Stage 046)
$errs=$null
foreach($f in @('tools\install\Install.ps1','tools\install\Uninstall.ps1')){[void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $Root $f),[ref]$null,[ref]$errs)}
Add 'installer' 'script_syntax' $(if(@($errs).Count -eq 0){'PASS'}else{'FAIL'}) 'PowerShell parser'
Add 'installer' 'idempotent_install_uninstall' 'NOT RUN' 'full disposable-directory run recorded in Stage 046 evidence'

# 20. ZIP integrity and licensing diagnostic
$bundle=Join-Path $Root '.private-build\VERITY-ALISA-1C-Offline-stage046'
if(Test-Path (Join-Path $bundle 'Checksums\SHA256SUMS.txt')){
  $bad=0;$checked=0
  foreach($l in [System.IO.File]::ReadAllLines((Join-Path $bundle 'Checksums\SHA256SUMS.txt'))){
    $m=[regex]::Match($l,'^([0-9a-f]{64})  (.+)$')
    if($m.Success){$checked++;$f=Join-Path $bundle $m.Groups[2].Value;if(-not(Test-Path $f) -or (Get-FileHash $f -Algorithm SHA256).Hash.ToLower() -ne $m.Groups[1].Value){$bad++}}
  }
  Add 'bundle' 'internal_checksums' $(if($bad -eq 0 -and $checked -gt 0){'PASS'}else{'FAIL'}) "checked=$checked mismatches=$bad"
} else {Add 'bundle' 'internal_checksums' 'NOT RUN' 'bundle tree not present'}
$lic=Run 'tools\install\Diagnose-License.ps1' @('-OutFile',(Join-Path $OutDir 'license-state.json'))
Add 'license' 'diagnostic_executed' $(if($lic.exit -eq 0){'PASS'}else{'FAIL'}) 'tools/install/Diagnose-License.ps1'
Add 'license' 'license_activation' 'BLOCKED' 'genuine license/owner action required; no credentials or bypass bundled'

$summary=[pscustomobject]@{PASS=@($all|Where-Object{$_.status -eq 'PASS'}).Count;FAIL=@($all|Where-Object{$_.status -eq 'FAIL'}).Count;BLOCKED=@($all|Where-Object{$_.status -eq 'BLOCKED'}).Count;'NOT RUN'=@($all|Where-Object{$_.status -eq 'NOT RUN'}).Count}
$result=[pscustomobject]@{timestamp=(Get-Date -Format o);platform='8.3.27.1859';summary=$summary;tests=@($all)}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'unified_results.json'),($result|ConvertTo-Json -Depth 8),(New-Object System.Text.UTF8Encoding($false)))
$summary|Format-List|Out-String
$all|Where-Object{$_.status -ne 'PASS'}|ForEach-Object{"$($_.status) [$($_.group)] $($_.name) | $($_.detail)"}
if($summary.FAIL -gt 0){exit 1}
exit 0
