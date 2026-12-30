[CmdletBinding()]
param(
  [string]$Infobase = 'D:\1C-Infobases\VERITY-ALISA-LOADTEST-003',
  [string]$ThinClient = 'D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe',
  [string]$OutDir = 'D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage059'
)
$ErrorActionPreference = 'Stop'
[System.IO.Directory]::CreateDirectory($OutDir) | Out-Null
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
. (Join-Path $PSScriptRoot 'VerityGuiInput.ps1')

$script:tests = New-Object System.Collections.Generic.List[object]
$tag = 'gui059-' + [guid]::NewGuid().ToString('N').Substring(0,6)
function Add-Test {
  param([string]$Name, [bool]$Ok, [string]$Detail)
  $script:tests.Add([pscustomobject]@{ name=$Name; status=$(if($Ok){'PASS'}else{'FAIL'}); detail=$Detail })
  Write-Output ("$(if($Ok){'PASS'}else{'FAIL'}) $Name | $Detail")
}
function U([string]$Escapes) { return [regex]::Unescape($Escapes) }
function Parse-KV {
  param([string]$Text)
  $d = @{}
  foreach ($part in ($Text -split '\|')) {
    $i = $part.IndexOf('=')
    if ($i -gt 0) { $d[$part.Substring(0,$i)] = $part.Substring($i+1) }
  }
  return $d
}
function Call-Bridge {
  param($Conn, [string]$Name, [object[]]$Arguments = @())
  return [string]$Conn.GetType().InvokeMember($Name, [Reflection.BindingFlags]::InvokeMethod, $null, $Conn, $Arguments)
}
function Wait-Edit {
  param($El, [scriptblock]$Predicate, [int]$TimeoutMs = 20000)
  if (-not $El) { return '' }
  $sw = [Diagnostics.Stopwatch]::StartNew()
  do {
    $v = Read-VerityValue $El
    if ($null -eq $v) { $v = '' }
    if (& $Predicate $v) { return $v }
    Start-Sleep -Milliseconds 200
  } while ($sw.ElapsedMilliseconds -lt $TimeoutMs)
  return $v
}
function Capture-Screen {
  param([long]$Hwnd, [string]$Name)
  $r = [VerityGuiInput]::R($Hwnd)
  $w = $r.Right - $r.Left; $h = $r.Bottom - $r.Top
  if ($w -lt 100 -or $h -lt 100) { return 'BLOCKED:invalid-rect' }
  $bmp = New-Object System.Drawing.Bitmap($w, $h)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($r.Left, $r.Top, 0, 0, (New-Object System.Drawing.Size($w, $h)))
  $bmp.Save((Join-Path $OutDir $Name), [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  return "${Name}:${w}x${h}"
}
function Find-ButtonExact {
  param($All, [string]$Name)
  return Find-VerityButton -All $All -Name $Name
}
function Find-EditExact {
  param($All, [string]$Name)
  if (-not $All) { return $null }
  return @($All | Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Edit' -and ($_.Current.Name -eq $Name -or $_.Current.Name -eq ($Name + ':')) })[0]
}
function Set-EditText {
  param($El, [string]$Text, [uint32]$TargetPid, [long]$Hwnd, [string]$Phase)
  if (-not (Set-VerityFocus -Element $El -TargetPid $TargetPid -TargetHwnd $Hwnd -What "$Phase focus")) { throw "$Phase foreground not verified" }
  $cleared = Clear-VerityText -Element $El -TargetPid $TargetPid -TargetHwnd $Hwnd -Phase "$Phase clear"
  if (-not $cleared) {
    [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
    [void](Set-VerityFocus -Element $El -TargetPid $TargetPid -TargetHwnd $Hwnd -What "$Phase refocus")
    [void](Send-VeritySelectAll -TargetPid $TargetPid -TargetHwnd $Hwnd -Phase "$Phase select-all")
    [void](Send-VerityKey -VirtualKey 0x08 -TargetPid $TargetPid -TargetHwnd $Hwnd -Phase "$Phase delete")
    [void](Wait-VerityValue -Element $El -Expected '' -TimeoutMs 1500)
  }
  [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
  [void](Set-VerityFocus -Element $El -TargetPid $TargetPid -TargetHwnd $Hwnd -What "$Phase pre-type focus")
  $r = Send-VerityText -Text $Text -TargetPid $TargetPid -TargetHwnd $Hwnd -Phase "$Phase type"
  if (-not $r.SendInputCalled) {
    [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
    [void](Set-VerityFocus -Element $El -TargetPid $TargetPid -TargetHwnd $Hwnd -What "$Phase retry focus")
    $r = Send-VerityText -Text $Text -TargetPid $TargetPid -TargetHwnd $Hwnd -Phase "$Phase retry type"
  }
  if (-not $r.SendInputCalled -or $r.Returned -ne $r.Requested) { throw "$Phase typing failed: $($r.Notes)" }
  $rb = Wait-VerityValue -Element $El -Expected $Text -TimeoutMs 3000
  if ($rb -ne $Text) {
    [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
    [void](Set-VerityFocus -Element $El -TargetPid $TargetPid -TargetHwnd $Hwnd -What "$Phase retry-focus")
    [void](Send-VeritySelectAll -TargetPid $TargetPid -TargetHwnd $Hwnd -Phase "$Phase retry-select-all")
    [void](Send-VerityKey -VirtualKey 0x08 -TargetPid $TargetPid -TargetHwnd $Hwnd -Phase "$Phase retry-delete")
    $r = Send-VerityText -Text $Text -TargetPid $TargetPid -TargetHwnd $Hwnd -Phase "$Phase retry-type"
    $rb = Wait-VerityValue -Element $El -Expected $Text -TimeoutMs 3000
    if ($rb -ne $Text) { throw "$Phase readback mismatch: [$rb]" }
  }
  return $r
}
function Invoke-ButtonGuarded {
  param($Button, [uint32]$TargetPid, [long]$Hwnd, [string]$Name)
  [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
  $res = Invoke-VerityButton -Button $Button -TargetPid $TargetPid -TargetHwnd $Hwnd -Name $Name
  if (-not $res.SendInputCalled) {
    [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
    $res = Invoke-VerityButton -Button $Button -TargetPid $TargetPid -TargetHwnd $Hwnd -Name $Name
  }
  return $res
}
function Dump-Uia {
  param($All, [string]$Stage)
  $lines = New-Object System.Collections.Generic.List[string]
  $lines.Add("=== $Stage count=$($All.Count) ===")
  foreach ($e in $All) {
    try {
      $c = $e.Current
      if ($c.ControlType.ProgrammaticName -in @('ControlType.Edit','ControlType.Button','ControlType.CheckBox')) {
        $v = ''
        try { $v = [string]$e.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value } catch {}
        $lines.Add("$($c.ControlType.ProgrammaticName) | $($c.Name) | value=$v | off=$($c.IsOffscreen)")
      }
    } catch {}
  }
  [System.IO.File]::AppendAllLines((Join-Path $OutDir 'gui-uia-trace.txt'), $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
}
function Wait-Uia {
  param([uint32]$TargetPid, [long]$Hwnd, [scriptblock]$Predicate, [int]$TimeoutMs = 15000)
  $sw = [Diagnostics.Stopwatch]::StartNew()
  do {
    [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
    $all = Get-VerityUiaControls -TargetPid $TargetPid
    if ($all -and (& $Predicate $all)) { return $all }
    Start-Sleep -Milliseconds 300
  } while ($sw.ElapsedMilliseconds -lt $TimeoutMs)
  return $all
}
function Invoke-Nav {
  param([string]$Name, [uint32]$TargetPid, [long]$Hwnd)
  $all = Wait-Uia -TargetPid $TargetPid -Hwnd $Hwnd -Predicate { param($a) @(Find-ButtonExact -All $a -Name $Name).Count -gt 0 }
  $btn = Find-ButtonExact -All $all -Name $Name
  if (-not $btn) { throw "nav button not found: $Name" }
  $res = Invoke-ButtonGuarded -Button $btn -TargetPid $TargetPid -Hwnd $Hwnd -Name $Name
  if (-not $res.SendInputCalled) { throw "nav click refused: $Name | $($res.Notes)" }
  Start-Sleep -Milliseconds 1200
  [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
}

# Labels from Form.xml expressed as Unicode escapes (ASCII-safe test source)
$lbl = [pscustomobject]@{
  SlopTopic = U('\u0422\u0435\u043c\u0430\u0020\u0438\u043b\u0438\u0020\u0441\u044b\u0440\u0430\u044f\u0020\u0438\u0434\u0435\u044f\u0020\u0028\u0052\u0055\u0020\u002f\u0020\u0055\u0041\u0020\u002f\u0020\u0045\u004e\u0029')
  SlopIncludeImage = U('\u0041\u006c\u0073\u006f\u0020\u0067\u0065\u006e\u0065\u0072\u0061\u0074\u0065\u0020\u0069\u006d\u0061\u0067\u0065\u0020\u0076\u0069\u0061\u0020\u0063\u006f\u006e\u0066\u0069\u0067\u0075\u0072\u0065\u0064\u0020\u0041\u0049\u0020\u0070\u0072\u006f\u0076\u0069\u0064\u0065\u0072')
  SlopGenerateButton = U('\u0421\u0434\u0435\u043b\u0430\u0442\u044c\u0020\u0051\u0075\u0069\u0063\u006b\u0020\u0053\u006c\u006f\u0070')
  ImagePrompt = U('\u041f\u0440\u043e\u043c\u043f\u0442\u0020\u0434\u043b\u044f\u0020\u0438\u0437\u043e\u0431\u0440\u0430\u0436\u0435\u043d\u0438\u044f\u0020\u0028\u0052\u0055\u0020\u002f\u0020\u0055\u0041\u0020\u002f\u0020\u0045\u004e\u0029')
  ImageProviderInput = U('\u041f\u0440\u043e\u0432\u0430\u0439\u0434\u0435\u0440\u003a\u0020\u004f\u0070\u0065\u006e\u0041\u0049\u0020\u0028\u0052\u0045\u0041\u004c\u0029\u0020\u0438\u043b\u0438\u0020\u004d\u006f\u0063\u006b')
  ImageModelInput = U('\u041c\u043e\u0434\u0435\u043b\u044c\u003a\u0020\u0064\u0061\u006c\u006c\u002d\u0065\u002d\u0033\u002c\u0020\u0067\u0070\u0074\u002d\u0069\u006d\u0061\u0067\u0065\u002d\u0031\u0020\u0438\u043b\u0438\u0020\u0076\u0065\u0072\u0069\u0074\u0079\u002d\u006d\u006f\u0063\u006b\u002d\u0076\u0031')
  ImageProgress = U('\u041f\u0440\u043e\u0433\u0440\u0435\u0441\u0441\u0020\u002f\u0020\u0441\u0442\u0430\u0442\u0443\u0441\u0020\u0433\u0435\u043d\u0435\u0440\u0430\u0446\u0438\u0438')
  ImageGenerateButton = U('\u0421\u0433\u0435\u043d\u0435\u0440\u0438\u0440\u043e\u0432\u0430\u0442\u044c\u0020\u0438\u0437\u043e\u0431\u0440\u0430\u0436\u0435\u043d\u0438\u0435')
  LibraryQuery = U('\u041f\u043e\u0438\u0441\u043a\u0020\u043f\u043e\u0020\u043d\u0430\u0437\u0432\u0430\u043d\u0438\u044e\u002c\u0020\u043f\u0440\u043e\u043c\u043f\u0442\u0443\u002c\u0020\u0442\u0435\u0433\u0430\u043c\u0020\u0438\u0020\u0442\u0435\u043a\u0441\u0442\u0443')
  LibraryList = U('\u041a\u043e\u043d\u0442\u0435\u043d\u0442\u002d\u0431\u0438\u0431\u043b\u0438\u043e\u0442\u0435\u043a\u0430\u0020\u0028\u0432\u044b\u0431\u0435\u0440\u0438\u0442\u0435\u0020\u043d\u043e\u043c\u0435\u0440\u0020\u0437\u0430\u043f\u0438\u0441\u0438\u0029')
  LibraryNumber = U('\u041d\u043e\u043c\u0435\u0440\u0020\u0437\u0430\u043f\u0438\u0441\u0438\u0020\u0432\u0020\u0441\u043f\u0438\u0441\u043a\u0435')
  LibraryPreviewButton = U('\u041f\u0440\u0435\u0434\u043f\u0440\u043e\u0441\u043c\u043e\u0442\u0440')
  ChaosSeed = U('\u0053\u0065\u0065\u0064\u0020\u0028\u0030\u0020\u003d\u0020\u0066\u0072\u0065\u0073\u0068\u0020\u0072\u0061\u006e\u0064\u006f\u006d\u0020\u0063\u0068\u0061\u006f\u0073\u0029')
  ChaosGenerateButton = U('\u0053\u0075\u0072\u0070\u0072\u0069\u0073\u0065\u0020\u006d\u0065')
  ContentStatus = U('\u0421\u0442\u0430\u0442\u0443\u0441\u0020\u0041\u0049\u0020\u0043\u006f\u006e\u0074\u0065\u006e\u0074\u0020\u0053\u0074\u0075\u0064\u0069\u006f')
  ContentOutput = U('\u0420\u0435\u0437\u0443\u043b\u044c\u0442\u0430\u0442\u003a\u0020\u0442\u0435\u043a\u0441\u0442\u002c\u0020\u043f\u0440\u043e\u043c\u043f\u0442\u002c\u0020\u043c\u0435\u0442\u0430\u0434\u0430\u043d\u043d\u044b\u0435')
  MascotTooltip = 'Friendly yellow Verity companion; artwork-free fallback is automatic'
}
$connector = $null; $cn = $null; $p = $null
$orig = $null
try {
  $connector = New-Object -ComObject V83.COMConnector
  $cn = $connector.Connect("File=`"$Infobase`";")
  $orig = Parse-KV (Call-Bridge $cn 'VerityBridge_Content_GetSettings')
  [void](Call-Bridge $cn 'VerityBridge_Content_SaveSettings' @('Mock','verity-mock-v1','1024x1024',30,2,2,4))

  $p = Start-VerityGuiProcess -FilePath $ThinClient -ArgumentList @('ENTERPRISE','/F',$Infobase,'/DisableStartupDialogs','/DisableStartupMessages') -PassThru
  $target = [uint32]$p.Id
  $mainHwnd = [long]0
  $deadline = (Get-Date).AddSeconds(90)
  do {
    $q = Get-Process -Id $target -ErrorAction SilentlyContinue
    if ($q -and $q.MainWindowHandle -ne 0 -and $q.MainWindowTitle -like '*VERITY*') { break }
    Start-Sleep -Milliseconds 300
  } while ((Get-Date) -lt $deadline)
  $win = Get-VerityMainWindow -TargetPid $target
  $mainHwnd = $win.Hwnd
  $fgOk = Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd
  Add-Test 'gui_client_launch' ($mainHwnd -ne 0 -and $fgOk) ("title=$($win.Title) hwnd=$mainHwnd fg=$fgOk")

  $all = $null
  $uiDeadline = (Get-Date).AddSeconds(60)
  do {
    [void](Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd)
    $all = Get-VerityUiaControls -TargetPid $target
    $ready = $all -and (Find-ButtonExact -All $all -Name 'Quick Slop') -and (Find-ButtonExact -All $all -Name 'Chaos') -and (Find-EditExact -All $all -Name $lbl.SlopTopic) -and (@($all | Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Image' }).Count -gt 0)
    if ($ready) { break }
    Start-Sleep -Milliseconds 400
  } while ((Get-Date) -lt $uiDeadline)

  $navNames = @('Quick Slop','Image','Meme','Social','Character','Story','Chaos','Library','Verity Chat','Settings and AI Providers')
  $navFound = @($navNames | Where-Object { Find-ButtonExact -All $all -Name $_ })
  Add-Test 'gui_ten_workspaces' ($navFound.Count -eq 10) ("found=$($navFound.Count)/10; controls=$($all.Count)")

  $mascotBtn = @($all | Where-Object { $_.Current.Name -eq $lbl.MascotTooltip })[0]
  Add-Test 'gui_mascot_and_fallback' ($mascotBtn -ne $null -and @($all | Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Image' }).Count -gt 0) ("companionTooltip=$($mascotBtn -ne $null); imageElements=$(@($all | Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Image' }).Count)")

  $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $cx = [Math]::Min(1920, $screen.Width); $cy = [Math]::Min(1080, $screen.Height)
  [void][VerityGuiInput]::Resize($mainHwnd, 0, 0, $cx, $cy)
  Start-Sleep -Milliseconds 600
  [void](Set-VerityMainForeground -TargetPid $target -TargetHwnd $mainHwnd)
  $shot1 = Capture-Screen -Hwnd $mainHwnd -Name 'stage059-quick-slop.png'

  # Quick Slop full pack through native GUI (Mock provider -> MOCK ONLY, honest)
  $topic = "A yellow AI creature accidentally becomes the president of Mars. $tag"
  $topicEdit = Find-EditExact -All $all -Name $lbl.SlopTopic
  if (-not $topicEdit) { throw 'Quick Slop topic edit not found' }
  $typed = Set-EditText -El $topicEdit -Text $topic -TargetPid $target -Hwnd $mainHwnd -Phase 'quick-slop:topic'
  $rb = $topic
  $chk = @($all | Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.CheckBox' -and $_.Current.Name -like ($lbl.SlopIncludeImage + '*') })[0]
  $checkOn = $false
  if ($chk) {
    try { $checkOn = ($chk.GetCurrentPattern([System.Windows.Automation.TogglePattern]::Pattern).Current.ToggleState -eq [System.Windows.Automation.ToggleState]::On) } catch {}
  }
  $genBtn = Find-ButtonExact -All $all -Name $lbl.SlopGenerateButton
  if (-not $genBtn) { throw 'Quick Slop generate button not found' }
  $genClick = Invoke-ButtonGuarded -Button $genBtn -TargetPid $target -Hwnd $mainHwnd -Name 'Quick Slop generate'
  if (-not $genClick.SendInputCalled) { throw "Quick Slop generate refused: $($genClick.Notes)" }
  $all = Wait-Uia -TargetPid $target -Hwnd $mainHwnd -Predicate { param($a) $v = Read-VerityValue (Find-EditExact -All $a -Name $lbl.ContentOutput); $v -match 'Caption:' -and $v -match 'Visual prompt:' } -TimeoutMs 25000
  $outEdit = Find-EditExact -All $all -Name $lbl.ContentOutput
  $statusEdit = Find-EditExact -All $all -Name $lbl.ContentStatus
  $outVal = [string](Read-VerityValue $outEdit)
  $statusVal = [string](Read-VerityValue $statusEdit)
  $shot2 = Capture-Screen -Hwnd $mainHwnd -Name 'stage059-quick-slop-result.png'
  Dump-Uia -All $all -Stage 'after-quick-slop'
  $okPack = ($rb -eq $topic) -and ($chk -ne $null) -and ($outVal -match 'Caption:') -and ($outVal -match 'Visual prompt:') -and ($outVal -match 'MOCK ONLY') -and ($statusVal -match 'MOCK ONLY') -and ($outVal -notmatch 'MissingCredential')
  Add-Test 'gui_quick_slop_pack' $okPack ("typed=$($typed.Returned)/$($typed.Requested) includeImageControl=$($chk -ne $null) toggleState=$checkOn status=$statusVal; outputHasCaption=$($outVal -match 'Caption:'); outputHasMockImage=$($outVal -match 'MOCK ONLY'); capture=$shot2")

  # Image Generator through native GUI
  Invoke-Nav -Name 'Image' -TargetPid $target -Hwnd $mainHwnd
  $all = Wait-Uia -TargetPid $target -Hwnd $mainHwnd -Predicate { param($a) (Find-EditExact -All $a -Name $lbl.ImagePrompt) -ne $null -and (Find-ButtonExact -All $a -Name $lbl.ImageGenerateButton) -ne $null } -TimeoutMs 18000
  $promptEdit = Find-EditExact -All $all -Name $lbl.ImagePrompt
  $provEdit = Find-EditExact -All $all -Name $lbl.ImageProviderInput
  $modelEdit = Find-EditExact -All $all -Name $lbl.ImageModelInput
  Dump-Uia -All $all -Stage 'image-workspace'
  $diag = "prompt=$($promptEdit -ne $null) prov=$($provEdit -ne $null) model=$($modelEdit -ne $null) btn=$((Find-ButtonExact -All $all -Name $lbl.ImageGenerateButton) -ne $null); lblPromptLen=$($lbl.ImagePrompt.Length); expected=$((-join ($lbl.ImagePrompt.ToCharArray() | ForEach-Object { '{0:x4}' -f [int]$_ }))); actual=$((-join (($all | Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Edit' } | Select-Object -First 2 | ForEach-Object { $_.Current.Name }).ToCharArray() | ForEach-Object { '{0:x4}' -f [int]$_ })))"
  if (-not $promptEdit -or -not $provEdit -or -not $modelEdit) { throw "Image Generator controls not found | $diag" }
  [void](Set-EditText -El $promptEdit -Text "friendly yellow sphere on Mars, $tag" -TargetPid $target -Hwnd $mainHwnd -Phase 'image:prompt')
  [void](Set-EditText -El $provEdit -Text 'Mock' -TargetPid $target -Hwnd $mainHwnd -Phase 'image:provider')
  [void](Set-EditText -El $modelEdit -Text 'verity-mock-v1' -TargetPid $target -Hwnd $mainHwnd -Phase 'image:model')
  $imgBtn = Find-ButtonExact -All $all -Name $lbl.ImageGenerateButton
  $imgClick = Invoke-ButtonGuarded -Button $imgBtn -TargetPid $target -Hwnd $mainHwnd -Name 'Image generate'
  if (-not $imgClick.SendInputCalled) { throw "Image generate refused: $($imgClick.Notes)" }
  $all = Get-VerityUiaControls -TargetPid $target
  $progVal = Wait-Edit -El (Find-EditExact -All $all -Name $lbl.ImageProgress) -Predicate { param($v) $v -match 'MOCK ONLY' -or $v -match ':' } -TimeoutMs 20000
  $imgOut = Read-VerityValue (Find-EditExact -All $all -Name $lbl.ContentOutput)
  $shot3 = Capture-Screen -Hwnd $mainHwnd -Name 'stage059-image-result.png'
  Add-Test 'gui_image_generator_mock' ($progVal -match 'MOCK ONLY' -and $imgOut -match 'MOCK ONLY' -and $imgOut -match 'not real AI image generation') ("progress=$progVal; outputContainsMockLabel=$($imgOut -match 'MOCK ONLY'); capture=$shot3")

  # Library workspace and preview (exercises local picture preview path)
  Invoke-Nav -Name 'Library' -TargetPid $target -Hwnd $mainHwnd
  $all = Wait-Uia -TargetPid $target -Hwnd $mainHwnd -Predicate { param($a) (Find-EditExact -All $a -Name $lbl.LibraryList) -ne $null -and (Find-ButtonExact -All $a -Name $lbl.LibraryPreviewButton) -ne $null } -TimeoutMs 18000
  $libList = Find-EditExact -All $all -Name $lbl.LibraryList
  $libNum = Find-EditExact -All $all -Name $lbl.LibraryNumber
  $listVal = Read-VerityValue $libList
  $firstId = ''
  $m = [regex]::Match([string]$listVal, '\[1\]\s+\*?\s*(ct-\d+)')
  if ($m.Success) { $firstId = $m.Groups[1].Value }
  if ($firstId -and $libNum) {
    [void](Set-EditText -El $libNum -Text '1' -TargetPid $target -Hwnd $mainHwnd -Phase 'library:number')
    $prevBtn = Find-ButtonExact -All $all -Name $lbl.LibraryPreviewButton
    [void](Invoke-ButtonGuarded -Button $prevBtn -TargetPid $target -Hwnd $mainHwnd -Name 'Library preview')
    Start-Sleep -Milliseconds 800
  }
  $shot4 = Capture-Screen -Hwnd $mainHwnd -Name 'stage059-library.png'
  $statusAfterPreview = Read-VerityValue (Find-EditExact -All (Get-VerityUiaControls -TargetPid $target) -Name $lbl.ContentStatus)
  Add-Test 'gui_library_preview' ($listVal -match 'ct-\d+' -and $firstId -ne '' -and $statusAfterPreview -notmatch 'Error|Exception') ("firstId=$firstId; listLines=$((([string]$listVal) -split "`n").Count); status=$statusAfterPreview; capture=$shot4")

  # Random Chaos workspace through native GUI
  Invoke-Nav -Name 'Chaos' -TargetPid $target -Hwnd $mainHwnd
  $all = Wait-Uia -TargetPid $target -Hwnd $mainHwnd -Predicate { param($a) (Find-EditExact -All $a -Name $lbl.ChaosSeed) -ne $null -and (Find-ButtonExact -All $a -Name $lbl.ChaosGenerateButton) -ne $null } -TimeoutMs 18000
  $chaosBtn = Find-ButtonExact -All $all -Name $lbl.ChaosGenerateButton
  $chaosSeedEdit = Find-EditExact -All $all -Name $lbl.ChaosSeed
  if (-not $chaosBtn -or -not $chaosSeedEdit) { throw 'Random Chaos controls not found' }
  [void](Set-EditText -El $chaosSeedEdit -Text '2026' -TargetPid $target -Hwnd $mainHwnd -Phase 'chaos:seed')
  [void](Invoke-ButtonGuarded -Button $chaosBtn -TargetPid $target -Hwnd $mainHwnd -Name 'Chaos generate')
  $chaosOut = Wait-Edit -El (Find-EditExact -All (Get-VerityUiaControls -TargetPid $target) -Name $lbl.ContentOutput) -Predicate { param($v) $v -match 'RANDOM CHAOS' } -TimeoutMs 20000
  $shot5 = Capture-Screen -Hwnd $mainHwnd -Name 'stage059-chaos.png'
  Add-Test 'gui_random_chaos' ($chaosOut -match 'RANDOM CHAOS \[' -and $chaosOut -match 'Caption:') ("outputPrefix=$(($chaosOut -split "`n")[0]); capture=$shot5")

  $finalOutput = [string](Read-VerityValue (Find-EditExact -All (Get-VerityUiaControls -TargetPid $target) -Name $lbl.ContentOutput))
  $finalStatus = [string](Read-VerityValue (Find-EditExact -All (Get-VerityUiaControls -TargetPid $target) -Name $lbl.ContentStatus))
  $errMatches = @([regex]::Matches(($finalOutput + "`n" + $finalStatus), '(?i)(Error:|Exception|Ошибка|Исключение|ExportFailed|AssetWriteFailed)')).Count
  Add-Test 'gui_no_runtime_errors' ($errMatches -eq 0) ("errorMatches=$errMatches; status=$finalStatus")
  Add-Test 'gui_1920x1080_layout_capture' ($shot1 -match ':\d+x\d+' -and (Test-Path -LiteralPath (Join-Path $OutDir 'stage059-quick-slop.png'))) ("screen=$($screen.Width)x$($screen.Height); designTarget=1920x1080; capture=$shot1")
}
catch {
  Add-Test 'gui_content_studio_fatal' $false $_.Exception.Message
}
finally {
  if ($p) {
    $proc = Get-Process -Id $p.Id -ErrorAction SilentlyContinue
    if ($proc) { $proc.CloseMainWindow() | Out-Null; Start-Sleep -Milliseconds 1500; if (-not $proc.HasExited) { Stop-Process -Id $p.Id -Force } }
  }
  if ($cn) {
    try {
      $list = Call-Bridge $cn 'VerityBridge_Content_List' @($tag,'',$false)
      $ids = @([regex]::Matches($list,'ct-\d+') | ForEach-Object { $_.Value } | Sort-Object -Unique)
      foreach ($id in $ids) { try { [void](Call-Bridge $cn 'VerityBridge_Content_Delete' @($id)) } catch {} }
      if ($orig -and $orig.imageProvider) {
        [void](Call-Bridge $cn 'VerityBridge_Content_SaveSettings' @($orig.imageProvider,$orig.imageModel,$orig.imageSize,[int]$orig.timeoutSeconds,[int]$orig.maxAttempts,[int]$orig.maxBatch,[int]$orig.costLimitUnits))
      }
    } catch {}
    try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($cn) } catch {}
  }
  if ($connector) { try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($connector) } catch {} }
}

[System.IO.File]::WriteAllText((Join-Path $OutDir 'content_studio_gui_results.json'), ([pscustomobject]@{timestamp=(Get-Date -Format o);tests=@($script:tests.ToArray())} | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
$lines = @($script:tests | ForEach-Object { "$($_.name) | $($_.status) | $($_.detail)" })
[System.IO.File]::WriteAllLines((Join-Path $OutDir 'content_studio_gui_results.txt'), $lines, (New-Object System.Text.UTF8Encoding($false)))
if (@($script:tests | Where-Object { $_.status -ne 'PASS' }).Count -gt 0) { exit 1 }
exit 0
