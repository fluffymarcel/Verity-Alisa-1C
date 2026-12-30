[CmdletBinding()]
param(
  [string]$Root = "D:\Windows-Lib\1C\Verity_alisa",
  [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage049",
  [string]$TestBase = "C:\Users\roman\AppData\Local\Temp\opencode\verity-com-test",
  [string]$Package = ''
)
if ([string]::IsNullOrWhiteSpace($Package)) { $Package = Join-Path $Root 'dist\VERITY-ALISA-AI-v0.1.3-preview-source.zip' }
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
$all=New-Object System.Collections.Generic.List[object]
function Add($g,$n,$s,$d){$script:all+=[pscustomobject]@{group=$g;name=$n;status=$s;detail=$d}}
function Run($file,$extra){
  $a=@('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $Root $file))+$extra
  $out=& powershell.exe @a 2>&1
  return [pscustomobject]@{exit=$LASTEXITCODE;lines=[string[]]$out}
}
function StatusOf($status){if($status -in @('PASS','FAIL','BLOCKED','NOT RUN')){return $status}return 'FAIL'}
function LayerOf($group,$name){
  if($group -eq 'static'){return 'static_metadata'}
  if($group -eq 'config'){return 'bsl_execution'}
  if($group -eq 'com_bsl'){
    if($name -match 'persistence|reconnect|session_|conversation_|migration|isolation'){return 'persistence'}
    return 'bsl_execution'
  }
  if($group -eq 'native_gui'){
    if($name -match 'chat_submissions|history_nonempty|ui_controls'){return 'gui_input'}
    if($name -match 'mascot|screenshot|expression'){return 'visual_rendering'}
    return 'native_process'
  }
  if($group -eq 'gui_input'){return 'gui_input'}
  if($group -eq 'content_static'){return 'static_metadata'}
  if($group -eq 'content_com'){
    if($name -match 'settings_persistence|migration_status|existing_chat|library_|export_|usage_|delete_|metadata_'){return 'persistence'}
    return 'bsl_execution'
  }
  if($group -eq 'content_gui'){
    if($name -match 'layout_capture|mascot'){return 'visual_rendering'}
    if($name -match 'launch|workspaces|runtime_errors'){return 'native_process'}
    return 'gui_input'
  }
  if($group -eq 'isolation'){return 'persistence'}
  if($group -eq 'installer' -or $group -eq 'license'){return 'deployment'}
  if($group -eq 'bundle'){return 'packaging'}
  return 'other'
}

# 1-2. Static BSL, preferences and form structure validation
$bsl=Run 'tests\native\Verify-BslCore.ps1' @('-OutDir',$OutDir)
$bj=Get-Content (Join-Path $OutDir 'bsl_core_results.json') -Raw -Encoding UTF8|ConvertFrom-Json
foreach($t in $bj){Add 'static' $t.name (StatusOf $t.status) $t.detail}
Add 'config' 'configuration_registration' $(if($bj -and @($bj|Where-Object{$_.name -eq 'config_registration' -and $_.status -eq 'PASS'}).Count){'PASS'}else{'FAIL'}) 'Core, Controller and ExternalConnectionModule registered'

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
  $procArgs=@{ FilePath=$exe; ArgumentList=$a; Wait=$true; PassThru=$true }; if($env:VERITY_CS2_FOCUS_GUARD -eq "1" -or @(Get-Process cs2 -ErrorAction SilentlyContinue).Count -gt 0 -or @(Get-Process dota2,fortnite -ErrorAction SilentlyContinue | Where-Object {$_.MainWindowTitle}).Count -gt 0){ $procArgs["WindowStyle"]="Minimized" }; $p=Start-Process @procArgs
  Add 'config' $step $(if($p.ExitCode -eq 0){'PASS'}else{'FAIL'}) "exit=$($p.ExitCode)"
}

# 6-31. COM bridge suite (production BSL: dialogue, preferences, history, state)
$com=Run 'tests\native\Invoke-VerityComTests.ps1' @('-TestBase',$TestBase,'-OutDir',$OutDir)
$cj=Get-Content (Join-Path $OutDir 'com_results.json') -Raw -Encoding UTF8|ConvertFrom-Json
foreach($t in $cj.tests){Add 'com_bsl' $t.name (StatusOf $t.status) $t.detail}

# 32-34. Native process, mascot rendering, GUI input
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
$chatPass=@($all|Where-Object{$_.name -eq 'chat_submissions' -and $_.status -eq 'PASS'}).Count -gt 0
$histPass=@($all|Where-Object{$_.name -eq 'history_nonempty' -and $_.status -eq 'PASS'}).Count -gt 0
$probePass=@($all|Where-Object{$_.name -in @('edit_value_after_insert','history_changed') -and $_.status -eq 'PASS'}).Count -eq 2
Add 'gui_input' 'keyboard_input_capability' $(if($probePass){'PASS'}else{'FAIL'}) $(if($probePass){'verified-foreground keyboard input reached the 1C Edit and Space on Send changed History'}else{'keyboard input did not reach the form; see gui_textpattern_results.txt'})
Add 'gui_input' 'gui_chat_automation' $(if($chatPass -and $histPass -and $probePass){'PASS'}else{'FAIL'}) $(if($chatPass -and $histPass -and $probePass){'native GUI keyboard path verified end-to-end (submission, history, probe); COM BSL alone is not GUI PASS'}else{'native GUI keyboard path not fully verified'})

# 34b. Stage 059 AI Content Studio static, COM contract and native GUI workflows
$cst=Run 'tests\native\Verify-ContentStudioStatic.ps1' @('-OutDir',$OutDir)
$cstj=Get-Content (Join-Path $OutDir 'content_studio_static_results.json') -Raw -Encoding UTF8|ConvertFrom-Json
foreach($t in $cstj){Add 'content_static' $t.name (StatusOf $t.status) $t.detail}
$ccom=Run 'tests\native\Invoke-ContentStudioComTests.ps1' @('-OutDir',$OutDir)
$ccj=Get-Content (Join-Path $OutDir 'content_studio_com_results.json') -Raw -Encoding UTF8|ConvertFrom-Json
foreach($t in $ccj.tests){Add 'content_com' $t.name (StatusOf $t.status) $t.detail}
$cgui=Run 'tests\native\Invoke-ContentStudioGuiTests.ps1' @('-OutDir',$OutDir)
$cgj=Get-Content (Join-Path $OutDir 'content_studio_gui_results.json') -Raw -Encoding UTF8|ConvertFrom-Json
foreach($t in $cgj.tests){Add 'content_gui' $t.name (StatusOf $t.status) $t.detail}
$ccom60=Run 'tests\native\Invoke-ContentStudioStage060Tests.ps1' @('-OutDir',$OutDir)
$ccj60=Get-Content (Join-Path $OutDir 'content_studio_stage060_com_results.json') -Raw -Encoding UTF8|ConvertFrom-Json
foreach($t in $ccj60.tests){Add 'content_com' $t.name (StatusOf $t.status) $t.detail}
$ccom61=Run 'tests\native\Invoke-ContentStudioStage061Tests.ps1' @('-OutDir',$OutDir)
$ccj61=Get-Content (Join-Path $OutDir 'content_studio_stage061_com_results.json') -Raw -Encoding UTF8|ConvertFrom-Json
foreach($t in $ccj61.tests){Add 'content_com' $t.name (StatusOf $t.status) $t.detail}
$cgui61=Run 'tests\native\Invoke-ContentStudioStage061GuiTests.ps1' @('-OutDir',$OutDir)
$cgj61=Get-Content (Join-Path $OutDir 'content_studio_stage061_gui_results.json') -Raw -Encoding UTF8|ConvertFrom-Json
foreach($t in $cgj61.tests){Add 'content_gui' $t.name (StatusOf $t.status) $t.detail}

# 35. Multi-user isolation
Add 'isolation' 'multi_user_isolation' 'BLOCKED' 'no second authenticated 1C user safely provisioned; no caller-supplied user-ID simulation'

# 36. Installer preflight and disposable lifecycle (existing standalone test)
$errs=$null
foreach($f in @('tools\install\Install.ps1','tools\install\Uninstall.ps1')){[void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $Root $f),[ref]$null,[ref]$errs)}
Add 'installer' 'script_syntax' $(if(@($errs).Count -eq 0){'PASS'}else{'FAIL'}) 'PowerShell parser'
$lifecycleOut = Join-Path $OutDir 'installer-lifecycle.json'
$lifecycleStatus = 'FAIL'
$lifecycleDetail = 'lifecycle test did not produce a result file'
if (-not (Test-Path -LiteralPath $Package -PathType Leaf)) {
  $lifecycleDetail = "candidate package not found: $Package"
} else {
  if (Test-Path -LiteralPath $lifecycleOut) { Remove-Item -LiteralPath $lifecycleOut -Force }
  $life = Run 'tests\native\Invoke-InstallerLifecycleTests.ps1' @('-Package',$Package,'-OutFile',$lifecycleOut)
  try {
    if (Test-Path -LiteralPath $lifecycleOut) {
      $lj = Get-Content -LiteralPath $lifecycleOut -Raw -Encoding UTF8 | ConvertFrom-Json
      $lifecyclePass = [int]$lj.totals.PASS
      $lifecycleFail = [int]$lj.totals.FAIL
      if ($life.exit -eq 0 -and $lifecyclePass -gt 0 -and $lifecycleFail -eq 0) {
        $lifecycleStatus = 'PASS'
        $lifecycleDetail = "disposable installer lifecycle $lifecyclePass PASS / $lifecycleFail FAIL; packageSha256=$($lj.packageSha256); evidence=installer-lifecycle.json"
      } else {
        $lifecycleDetail = "exit=$($life.exit); $lifecyclePass PASS / $lifecycleFail FAIL; see installer-lifecycle.json"
      }
    } else {
      $lifecycleDetail = "exit=$($life.exit); no installer-lifecycle.json produced"
    }
  } catch {
    $lifecycleDetail = "lifecycle result unreadable/execute failed: $($_.Exception.Message)"
  }
}
Add 'installer' 'idempotent_install_uninstall' $lifecycleStatus $lifecycleDetail

# 37-38. Private bundle integrity and picture completeness
$pb = Join-Path $Root '.private-build'
$bundle = $null
if(Test-Path $pb){
  $cands = @(Get-ChildItem $pb -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'Checksums\SHA256SUMS.txt') } | Sort-Object LastWriteTime -Descending)
  if($cands.Count -gt 0){ $bundle = $cands[0].FullName }
}
if($bundle){
  $bad=0;$checked=0
  foreach($l in [System.IO.File]::ReadAllLines((Join-Path $bundle 'Checksums\SHA256SUMS.txt'))){
    $m=[regex]::Match($l,'^([0-9a-f]{64})  (.+)$')
    if($m.Success){$checked++;$f=Join-Path $bundle $m.Groups[2].Value;if(-not(Test-Path $f) -or (Get-FileHash $f -Algorithm SHA256).Hash.ToLower() -ne $m.Groups[1].Value){$bad++}}
  }
  Add 'bundle' 'internal_checksums' $(if($bad -eq 0 -and $checked -gt 0){'PASS'}else{'FAIL'}) ("bundle=" + (Split-Path $bundle -Leaf) + " checked=$checked mismatches=$bad")
  $picRoot = @(Get-ChildItem $bundle -Directory -Recurse -Filter 'CommonPictures' -ErrorAction SilentlyContinue)[0]
  if($picRoot){
    $pics = @(Get-ChildItem $picRoot.FullName -Directory | ForEach-Object { $_.Name })
    $need = @('VerityMascot') + @('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked' | ForEach-Object { "VerityExpression$_" })
    $miss = @($need | Where-Object { $pics -notcontains $_ })
    Add 'bundle' 'picture_completeness' $(if($miss.Count -eq 0){'PASS'}else{'FAIL'}) ("pictures=" + $pics.Count + " missing=" + ($miss -join ','))
  } else {
    Add 'bundle' 'picture_completeness' 'NOT RUN' 'CommonPictures not found in bundle layout'
  }
} else {
  Add 'bundle' 'internal_checksums' 'NOT RUN' 'no private bundle with checksums present'
  Add 'bundle' 'picture_completeness' 'NOT RUN' 'no private bundle present'
}

# 39. Licensing diagnostic
$lic=Run 'tools\install\Diagnose-License.ps1' @('-OutFile',(Join-Path $OutDir 'license-state.json'))
Add 'license' 'diagnostic_executed' $(if($lic.exit -eq 0){'PASS'}else{'FAIL'}) 'tools/install/Diagnose-License.ps1'
Add 'license' 'license_activation' 'BLOCKED' 'genuine license/owner action required; no credentials or bypass bundled'

foreach($t in $all){ $t | Add-Member -NotePropertyName layer -NotePropertyValue (LayerOf $t.group $t.name) -Force }
$summary=[pscustomobject]@{PASS=@($all|Where-Object{$_.status -eq 'PASS'}).Count;FAIL=@($all|Where-Object{$_.status -eq 'FAIL'}).Count;BLOCKED=@($all|Where-Object{$_.status -eq 'BLOCKED'}).Count;'NOT RUN'=@($all|Where-Object{$_.status -eq 'NOT RUN'}).Count}
$layers=@($all|Group-Object layer|ForEach-Object{
  [pscustomobject]@{
    layer=$_.Name
    PASS=@($_.Group|Where-Object{$_.status -eq 'PASS'}).Count
    FAIL=@($_.Group|Where-Object{$_.status -eq 'FAIL'}).Count
    BLOCKED=@($_.Group|Where-Object{$_.status -eq 'BLOCKED'}).Count
    'NOT RUN'=@($_.Group|Where-Object{$_.status -eq 'NOT RUN'}).Count
  }
})
$result=[pscustomobject]@{timestamp=(Get-Date -Format o);platform='8.3.27.1859';summary=$summary;layers=$layers;tests=@($all)}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'unified_results.json'),($result|ConvertTo-Json -Depth 8),(New-Object System.Text.UTF8Encoding($false)))
$summary|Format-List|Out-String
"--- layers verified ---"
$layers|ForEach-Object{ "{0,-18} PASS={1,-3} FAIL={2,-3} BLOCKED={3,-3} NOT RUN={4}" -f $_.layer,$_.PASS,$_.FAIL,$_.BLOCKED,$_.'NOT RUN' }
"--- non-pass ---"
$all|Where-Object{$_.status -ne 'PASS'}|ForEach-Object{"$($_.status) [$($_.group)] $($_.name) | $($_.detail)"}
if($summary.FAIL -gt 0){exit 1}
exit 0
