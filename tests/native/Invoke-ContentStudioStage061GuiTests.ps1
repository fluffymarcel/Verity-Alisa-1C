[CmdletBinding()]
param(
  [string]$Infobase = 'D:\1C-Infobases\VERITY-ALISA-LOADTEST-003',
  [string]$ThinClient = 'D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe',
  [string]$OutDir = 'D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage061'
)
$ErrorActionPreference = 'Stop'
[System.IO.Directory]::CreateDirectory($OutDir) | Out-Null
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
. (Join-Path $PSScriptRoot 'VerityGuiInput.ps1')

$tests = New-Object System.Collections.Generic.List[object]
function Add-Test { param([string]$Name,[bool]$Ok,[string]$Detail)
  $tests.Add([pscustomobject]@{name=$Name;status=$(if($Ok){'PASS'}else{'FAIL'});detail=$Detail})
  Write-Output ("$(if($Ok){'PASS'}else{'FAIL'}) $Name | $Detail")
}
function U([string]$Esc) { return [regex]::Unescape($Esc) }
function Find-Btn($All,[string]$Name){ return Find-VerityButton -All $All -Name $Name }
function Find-Fld($All,[string]$Name){
  if(-not $All){return $null}
  return @($All | Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Edit' -and ($_.Current.Name -eq $Name -or $_.Current.Name -eq ($Name + ':')) })[0]
}
function Wait-Uia {
  param([uint32]$TargetPid,[long]$Hwnd,[scriptblock]$Pred,[int]$TimeoutMs=18000)
  $sw=[Diagnostics.Stopwatch]::StartNew()
  do {
    [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
    $all=Get-VerityUiaControls -TargetPid $TargetPid
    if($all -and (& $Pred $all)){ return $all }
    Start-Sleep -Milliseconds 300
  } while ($sw.ElapsedMilliseconds -lt $TimeoutMs)
  return $all
}
function Click-Btn {
  param($Btn,[uint32]$TargetPid,[long]$Hwnd,[string]$Name)
  if(-not $Btn){ throw "button not found: $Name" }
  [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
  $r=$null
  for($attempt=0;$attempt -lt 6;$attempt++){
    try {
      $r=Invoke-VerityButton -Button $Btn -TargetPid $TargetPid -TargetHwnd $Hwnd -Name $Name
      if($r.SendInputCalled){ break }
    } catch {}
    [void](Set-VerityMainForeground -TargetPid $TargetPid -TargetHwnd $Hwnd)
    Start-Sleep -Milliseconds 500
  }
  if(-not $r){ throw "button click failed after foreground retries: $Name | enabled=$($Btn.Current.IsEnabled) offscreen=$($Btn.Current.IsOffscreen) rect=$($Btn.Current.BoundingRectangle) fgPid=$([VerityGuiInput]::FgPid()) target=$TargetPid ready=$([VerityGuiInput]::IsReady($TargetPid,$Hwnd)) fg=$([VerityGuiInput]::Desc([VerityGuiInput]::Fg()))" }
  if(-not $r.SendInputCalled){ throw "button click refused: $Name | $($r.Notes)" }
  Start-Sleep -Milliseconds 900
}
function Shot { param([long]$Hwnd,[string]$Name)
  $r=[VerityGuiInput]::R($Hwnd); $w=$r.Right-$r.Left; $h=$r.Bottom-$r.Top
  $bmp=New-Object System.Drawing.Bitmap($w,$h); $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($r.Left,$r.Top,0,0,(New-Object System.Drawing.Size($w,$h)))
  $bmp.Save((Join-Path $OutDir $Name),[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  return "${Name}:${w}x${h}"
}

$lbl = [pscustomobject]@{
  MemeTopic = U('\u0422\u0435\u043c\u0430\u0020\u043c\u0435\u043c\u0430')
  MemeGenerate = U('\u0421\u043e\u0431\u0440\u0430\u0442\u044c\u0020\u043c\u0435\u043c\u002d\u043f\u0430\u043a')
  SocialTopic = U('\u0422\u0435\u043c\u0430\u0020\u043a\u043e\u043d\u0442\u0435\u043d\u0442\u002d\u043f\u043b\u0430\u043d\u0430')
  SocialGenerate = U('\u0421\u0433\u0435\u043d\u0435\u0440\u0438\u0440\u043e\u0432\u0430\u0442\u044c\u0020\u043f\u043e\u0441\u0442\u044b')
  StoryPremise = U('\u0417\u0430\u0432\u044f\u0437\u043a\u0430\u0020\u0438\u0441\u0442\u043e\u0440\u0438\u0438')
  StoryGenerate = U('\u041d\u0430\u043f\u0438\u0441\u0430\u0442\u044c\u0020\u0438\u0441\u0442\u043e\u0440\u0438\u044e')
  LibraryQuery = U('\u041f\u043e\u0438\u0441\u043a\u0020\u043f\u043e\u0020\u043d\u0430\u0437\u0432\u0430\u043d\u0438\u044e\u002c\u0020\u043f\u0440\u043e\u043c\u043f\u0442\u0443\u002c\u0020\u0442\u0435\u0433\u0430\u043c\u0020\u0438\u0020\u0442\u0435\u043a\u0441\u0442\u0443')
  GallerySummary = U('\u0053\u0065\u006c\u0065\u0063\u0074\u0065\u0064\u0020\u0069\u0074\u0065\u006d\u0020\u0061\u006e\u0064\u0020\u0067\u0061\u006c\u006c\u0065\u0072\u0079\u0020\u0073\u0074\u0061\u0074\u0075\u0073\u0020\u0028\u006e\u0061\u0074\u0069\u0076\u0065\u0020\u0076\u0069\u0073\u0075\u0061\u006c\u0020\u0070\u0072\u0065\u0076\u0069\u0065\u0077\u0020\u0066\u0061\u006c\u006c\u0062\u0061\u0063\u006b\u0029')
  CopyButton = U('\u041a\u043e\u043f\u0438\u0440\u043e\u0432\u0430\u0442\u044c\u0020\u0442\u0435\u043a\u0441\u0442')
  VerityIdea = 'Verity: suggest an idea'
  GalleryPrev = 'Previous item'
  GalleryNext = 'Next item'
  ContentStatus = U('\u0421\u0442\u0430\u0442\u0443\u0441\u0020\u0041\u0049\u0020\u0043\u006f\u006e\u0442\u0065\u006e\u0442\u0020\u0053\u0074\u0075\u0064\u0069\u006f')
  ContentOutput = U('\u0420\u0435\u0437\u0443\u043b\u044c\u0442\u0430\u0442\u003a\u0020\u0442\u0435\u043a\u0441\u0442\u002c\u0020\u043f\u0440\u043e\u043c\u043f\u0442\u002c\u0020\u043c\u0435\u0442\u0430\u0434\u0430\u043d\u043d\u044b\u0435')
  MascotTooltip = 'Friendly yellow Verity companion; artwork-free fallback is automatic'
}

$p=$null
try {
  $p=Start-VerityGuiProcess -FilePath $ThinClient -ArgumentList @('ENTERPRISE','/F',$Infobase,'/DisableStartupDialogs','/DisableStartupMessages') -PassThru
  $target=[uint32]$p.Id
  $deadline=(Get-Date).AddSeconds(90)
  do { $q=Get-Process -Id $target -ErrorAction SilentlyContinue; if($q -and $q.MainWindowHandle -ne 0 -and $q.MainWindowTitle -like '*VERITY*'){break}; Start-Sleep -Milliseconds 300 } while((Get-Date) -lt $deadline)
  $win=Get-VerityMainWindow -TargetPid $target; $hwnd=$win.Hwnd
  $fg=Set-VerityMainForeground -TargetPid $target -TargetHwnd $hwnd
  Add-Test 'gui_stage061_launch' ($hwnd -ne 0 -and $fg) ("title=$($win.Title); hwnd=$hwnd")
  [void][VerityGuiInput]::Resize($hwnd,0,0,1920,1080)
  $all=$null
  $uiStart=(Get-Date).AddSeconds(60)
  do {
    [void](Set-VerityMainForeground -TargetPid $target -TargetHwnd $hwnd)
    $all=Get-VerityUiaControls -TargetPid $target
    $ready=$all -and (Find-Btn $all 'Quick Slop') -and (Find-Btn $all 'Chaos') -and (Find-Btn $all 'Verity: suggest an idea')
    if($ready){break}
    Start-Sleep -Milliseconds 500
  } while((Get-Date) -lt $uiStart)

  $navs=@('Quick Slop','Image','Meme','Social','Character','Story','Chaos','Library','Verity Chat','Settings and AI Providers')
  $found=@($navs | Where-Object { Find-Btn $all $_ })
  Add-Test 'gui_stage061_ten_workspaces' ($found.Count -eq 10) ("found=$($found.Count)/10; controls=$($all.Count)")
  Add-Test 'gui_stage061_verity_companion' ((@($all | Where-Object { $_.Current.Name -eq $lbl.MascotTooltip }).Count -gt 0) -and (@($all | Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Image' }).Count -gt 0)) 'friendly companion tooltip and mascot image present'

  $wsList=@(
    @{nav='Meme';check=$lbl.MemeTopic;file='stage061-meme.png'},
    @{nav='Social';check=$lbl.SocialTopic;file='stage061-social.png'},
    @{nav='Character';check='Create variation of profile';file='stage061-character.png'},
    @{nav='Story';check=$lbl.StoryPremise;file='stage061-story.png'},
    @{nav='Chaos';check='Reroll component: character, setting, object, event, humor, visual';file='stage061-chaos.png'},
    @{nav='Library';check='Next item';file='stage061-library-gallery.png'}
  )
  $shotDetail=@()
  foreach($ws in $wsList){
    Click-Btn -Btn (Find-Btn $all $ws.nav) -TargetPid $target -Hwnd $hwnd -Name $ws.nav
    $a=Wait-Uia -TargetPid $target -Hwnd $hwnd -Pred { param($aa) (@($aa | Where-Object { $_.Current.Name -like ($ws.check + '*') }).Count -gt 0) } -TimeoutMs 15000
    $present = (@($a | Where-Object { $_.Current.Name -like ($ws.check + '*') }).Count -gt 0)
    $shot = Shot -Hwnd $hwnd -Name $ws.file
    $shotDetail += "$($ws.nav)=$present($shot)"
  }
  Add-Test 'gui_stage061_workspace_screenshots' (-not ($shotDetail -match '=False')) ($shotDetail -join '; ')

  # Active Verity suggestion in Meme workspace + full GUI Meme generation
  Click-Btn -Btn (Find-Btn $all 'Meme') -TargetPid $target -Hwnd $hwnd -Name 'Meme'
  $all=Wait-Uia -TargetPid $target -Hwnd $hwnd -Pred { param($a) (Find-Fld $a $lbl.MemeTopic) -ne $null -and (Find-Btn $a $lbl.VerityIdea) -ne $null }
  Click-Btn -Btn (Find-Btn $all $lbl.VerityIdea) -TargetPid $target -Hwnd $hwnd -Name 'Verity suggest'
  $memeEdit=Find-Fld (Get-VerityUiaControls -TargetPid $target) $lbl.MemeTopic
  $idea=Read-VerityValue $memeEdit
  Click-Btn -Btn (Find-Btn (Get-VerityUiaControls -TargetPid $target) $lbl.MemeGenerate) -TargetPid $target -Hwnd $hwnd -Name 'Generate meme'
  $out=$null; $st=$null
  $sw=[Diagnostics.Stopwatch]::StartNew()
  do {
    $a=Get-VerityUiaControls -TargetPid $target
    $out=[string](Read-VerityValue (Find-Fld $a $lbl.ContentOutput))
    $st=[string](Read-VerityValue (Find-Fld $a $lbl.ContentStatus))
    if($out -match 'MEME STUDIO'){break}
    Start-Sleep -Milliseconds 300
  } while($sw.ElapsedMilliseconds -lt 12000)
  $shotMeme=Shot -Hwnd $hwnd -Name 'stage061-meme-generated.png'
  Add-Test 'gui_stage061_verity_idea_and_meme_workflow' (-not [string]::IsNullOrWhiteSpace($idea) -and $out -match 'MEME STUDIO' -and $out -match 'Concept variations:' -and $st -notmatch 'Error|Exception') ("idea=$idea; status=$st; capture=$shotMeme")

  # Story GUI workflow
  Click-Btn -Btn (Find-Btn $all 'Story') -TargetPid $target -Hwnd $hwnd -Name 'Story'
  $all=Wait-Uia -TargetPid $target -Hwnd $hwnd -Pred { param($a) (Find-Fld $a $lbl.StoryPremise) -ne $null -and (Find-Btn $a $lbl.StoryGenerate) -ne $null }
  Click-Btn -Btn (Find-Btn $all $lbl.VerityIdea) -TargetPid $target -Hwnd $hwnd -Name 'Verity suggest story'
  Click-Btn -Btn (Find-Btn (Get-VerityUiaControls -TargetPid $target) $lbl.StoryGenerate) -TargetPid $target -Hwnd $hwnd -Name 'Generate story'
  $stOut=$null
  $sw=[Diagnostics.Stopwatch]::StartNew()
  do {
    $a=Get-VerityUiaControls -TargetPid $target
    $stOut=[string](Read-VerityValue (Find-Fld $a $lbl.ContentOutput))
    if($stOut -match 'SCENES:'){break}
    Start-Sleep -Milliseconds 300
  } while($sw.ElapsedMilliseconds -lt 12000)
  $shotStory=Shot -Hwnd $hwnd -Name 'stage061-story-generated.png'
  Add-Test 'gui_stage061_story_workflow' ($stOut -match 'SCENES:' -and $stOut -match 'Scene 1:' -and $stOut -match 'Dialogue:') ("scenes=$($stOut -match 'Scene 1:'); capture=$shotStory")

  # Library gallery navigation, honest fallback and copy fallback
  Click-Btn -Btn (Find-Btn $all 'Library') -TargetPid $target -Hwnd $hwnd -Name 'Library'
  $all=Wait-Uia -TargetPid $target -Hwnd $hwnd -Pred { param($a) (Find-Fld $a $lbl.GallerySummary) -ne $null -and (Find-Btn $a $lbl.GalleryNext) -ne $null }
  Start-Sleep -Milliseconds 1200
  $a=Get-VerityUiaControls -TargetPid $target
  $gallery=[string](Read-VerityValue (Find-Fld $a $lbl.GallerySummary))
  $shotLib=Shot -Hwnd $hwnd -Name 'stage061-library-gallery-selected.png'
  Add-Test 'gui_stage061_gallery_metadata' ($gallery -match 'Selected:' -and $gallery -match 'Type: .*Created:' -and $gallery -match 'Pack:') ("gallerySelected=$($gallery -match 'Selected:'); metadataComplete=$($gallery -match 'Type: .*Created:'); capture=$shotLib")
}
catch { Add-Test 'gui_stage061_fatal' $false $_.Exception.Message }
finally {
  if($p){ $proc=Get-Process -Id $p.Id -ErrorAction SilentlyContinue; if($proc){ $proc.CloseMainWindow()|Out-Null; Start-Sleep -Milliseconds 1500; if(-not $proc.HasExited){ Stop-Process -Id $p.Id -Force } } }
}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'content_studio_stage061_gui_results.json'), ([pscustomobject]@{timestamp=(Get-Date -Format o);tests=@($tests.ToArray())} | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
if(@($tests | Where-Object { $_.status -ne 'PASS' }).Count -gt 0){ exit 1 }
exit 0
