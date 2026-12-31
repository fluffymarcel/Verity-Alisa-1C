[CmdletBinding()]
param(
  [string]$Infobase = 'D:\1C-Infobases\VERITY-ALISA-LOADTEST-003',
  [string]$OutDir = 'D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage061'
)
$ErrorActionPreference = 'Stop'
[System.IO.Directory]::CreateDirectory($OutDir) | Out-Null
$tests = New-Object System.Collections.Generic.List[object]
$tracked = New-Object System.Collections.Generic.List[string]
$runTag = 'cs061-' + [guid]::NewGuid().ToString('N').Substring(0,8)
function Add-Test { param([string]$Name,[bool]$Ok,[string]$Detail)
  $tests.Add([pscustomobject]@{name=$Name;status=$(if($Ok){'PASS'}else{'FAIL'});detail=$Detail})
  Write-Output ("$(if($Ok){'PASS'}else{'FAIL'}) $Name | $Detail")
}
function Call-Bridge { param($Conn,[string]$Name,[object[]]$Arguments=@())
  return [string]$Conn.GetType().InvokeMember($Name,[Reflection.BindingFlags]::InvokeMethod,$null,$Conn,$Arguments)
}
function B { param([string]$Name,[object[]]$Arguments=@()) return [string](Call-Bridge $script:cn $Name $Arguments) }
function Parse-KV { param([string]$Text)
  $d=@{}; if($null -eq $Text){return $d}
  foreach($part in ($Text -split '\|')){ $i=$part.IndexOf('='); if($i -gt 0){ $d[$part.Substring(0,$i)]=$part.Substring($i+1) } }
  return $d
}
$U = { param([string]$e) [regex]::Unescape($e) }
function Unesc { param([string]$V) if($null -eq $V){return ''}; return $V.Replace('%0A',"`n").Replace('%7C','|') }
function Track-Id { param([string]$Id) if($Id -match '^ct-\d+$' -and -not $script:tracked.Contains($Id)){ $script:tracked.Add($Id) } }
function Meta-Json { param([string]$Id)
  $e=Parse-KV (B 'VerityBridge_Content_Export' @($Id,'JSON'))
  if($e.success -ne 'true' -or -not (Test-Path -LiteralPath $e.exportedPath)){ throw "JSON export failed for $Id : $($e.errorCode)" }
  return (Get-Content -LiteralPath $e.exportedPath -Raw -Encoding UTF8 | ConvertFrom-Json)
}

$connector=$null; $cn=$null; $orig=$null
try {
  $connector=New-Object -ComObject V83.COMConnector
  $script:cn=$connector.Connect("File=`"$Infobase`";")
  $orig=Parse-KV (B 'VerityBridge_Content_GetSettings')
  [void](B 'VerityBridge_Content_SaveSettings' @('Mock','verity-mock-v1','1024x1024',30,2,2,4))

  # 1. Meme Factory: styles, concepts, editable caption, optional Mock image, pack
  $styles=@('absurd','reaction','relatable','gaming','workplace','tech','random')
  $styleOk=$true; $styleDetail=@()
  foreach($st in $styles){
    $r=Parse-KV (B 'VerityBridge_Content_MemeStudio' @("$runTag meme $st",$st,'','','Auto',0,$false,$false))
    Track-Id $r.contentId
    if(-not ($r.success -eq 'true' -and $r.packId -eq $r.contentId -and $r.visualPrompt -match 'no fangs')){ $styleOk=$false }
    $styleDetail += "$st=$($r.errorCode)"
  }
  Add-Test 'meme_styles_and_visual_prompt' $styleOk ($styleDetail -join ',')
  $meme=Parse-KV (B 'VerityBridge_Content_MemeStudio' @("A yellow AI creature becomes president of Mars $runTag",'absurd','MY BRAIN AT 3 AM','ONE MORE MEME PLEASE','English',2,$true,$false))
  Track-Id $meme.contentId; Track-Id $meme.imageContentId
  $mOut=Unesc $meme.output; $mM=Meta-Json $meme.contentId
  $okMeme=($meme.success -eq 'true') -and ($meme.classification -eq 'MOCK ONLY') -and ($meme.imageContentId -match '^ct-\d+$') -and ($mOut -match 'Top text: MY BRAIN AT 3 AM') -and ($mOut -match 'Bottom text: ONE MORE MEME PLEASE') -and ($mOut -match 'Concept variations:') -and ($mM.model -eq 'verity-meme-v2') -and ($mM.parameters -match 'style=absurd') -and ($mM.parameters -match 'variation=2') -and ($mM.packId -eq $meme.packId)
  Add-Test 'meme_factory_pack_and_mock_image' $okMeme ("id=$($meme.contentId); image=$($meme.imageContentId); classification=$($meme.classification); pack=$($meme.packId); top=$($mOut -match 'Top text: MY BRAIN AT 3 AM'); bottom=$($mOut -match 'Bottom text: ONE MORE MEME PLEASE'); concepts=$($mOut -match 'Concept variations:'); model=$($mM.model); params=$($mM.parameters); mMetaPack=$($mM.packId); outLen=$($mOut.Length); rawHead=$($meme.output.Substring(0,[Math]::Min(120,$meme.output.Length)))")

  # 2. Social Media Factory: platforms, tones, structured output, batch limit
  $platforms=@('Instagram','TikTok','YouTube','X','Facebook','Telegram')
  $tones=@('funny','casual','chaotic','informative','promotional','minimal')
  $socialOk=$true; $socialDetail=@()
  foreach($p in $platforms){
    $tn=$tones[[Array]::IndexOf($platforms,$p)]
    $r=Parse-KV (B 'VerityBridge_Content_SocialStudio' @($p,"$runTag social $p",$tn,'1',$false,$false,'English'))
    Track-Id $r.contentId
    $out=Unesc $r.output
    if(-not ($r.success -eq 'true' -and $out -match 'Post text:' -and $out -match 'Short caption:' -and $out -match 'Longer description:' -and $out -match 'Hashtags:' -and $out -match 'Suggested visual concept:' -and $out -match 'Image prompt:' -and $out -match 'manual only')){ $socialOk=$false }
    $socialDetail += "$p/$tn=$($r.errorCode)"
  }
  Add-Test 'social_platforms_tones_and_structure' $socialOk ($socialDetail -join ',')
  $soc=Parse-KV (B 'VerityBridge_Content_SocialStudio' @('Telegram',"$runTag social batch",'funny','2',$true,$false,'Russian'))
  Track-Id $soc.contentId; Track-Id $soc.imageContentId
  $sM=Meta-Json $soc.contentId
  $okSocBatch=($soc.success -eq 'true') -and ($soc.batchCount -eq '2') -and ($soc.imageContentId -match '^ct-\d+$') -and ($soc.classification -eq 'MOCK ONLY') -and ($sM.packId -eq $soc.packId)
  Add-Test 'social_batch_variants_and_pack' $okSocBatch ("pack=$($soc.packId); batch=$($soc.batchCount); image=$($soc.imageContentId)")
  $socLimit=Parse-KV (B 'VerityBridge_Content_SocialStudio' @('Telegram',"$runTag social limit",'funny','9',$false,$false,'Auto'))
  Add-Test 'social_batch_limit_guard' ($socLimit.errorCode -eq 'BatchLimitExceeded') ("limit=$($socLimit.errorCode)")

  # 3. Character Studio: persistent profile + variations
  $char=Parse-KV (B 'VerityBridge_Content_CharacterProfile' @("Nova-$runTag",'friendly yellow spherical engineer with goggles','curious, kind, quick-witted','storybook','Mars bakery','portrait',$true,$false,'English',0))
  Track-Id $char.contentId; Track-Id $char.imageContentId
  $cM=Meta-Json $char.contentId
  $cOut=Unesc $char.output
  $okChar=($char.success -eq 'true') -and ($cM.model -eq 'verity-character-v2') -and ($cM.parameters -match 'appearance|style=storybook') -and ($cM.parameters -match 'variationKind=portrait') -and ($cM.body -match 'Identity note:') -and ($cM.body -match 'distinct from the Verity mascot') -and ($cOut -match 'Appearance:') -and ($char.imageContentId -match '^ct-\d+$')
  Add-Test 'character_profile_and_reference_prompt' $okChar ("id=$($char.contentId); image=$($char.imageContentId); style=storybook")
  $varKinds=@('expression','pose','outfit')
  $varOk=$true; $varDetail=@()
  foreach($vk in $varKinds){
    $v=Parse-KV (B 'VerityBridge_Content_CharacterVariation' @($char.contentId,$vk,$false,$false))
    Track-Id $v.contentId
    $vM=Meta-Json $v.contentId
    if(-not ($v.success -eq 'true' -and $vM.parameters -match "variationKind=$vk" -and $vM.packId -eq $cM.packId)){ $varOk=$false }
    $varDetail += "$vk=$($v.contentId)"
  }
  Add-Test 'character_variations_linked_to_profile' $varOk ($varDetail -join ',')

  # 4. Story Generator: structure, scene ordering, explicit illustration confirmation
  $story=Parse-KV (B 'VerityBridge_Content_StoryStudio' @("A tiny Mars mayor loses the map to the best cookie shop $runTag",'Verity and a robot baker','sugar-powered Mars','absurd comedy','medium','4',$false,$false,'English'))
  Track-Id $story.contentId
  $stOut=Unesc $story.output; $stM=Meta-Json $story.contentId
  $okStory=($story.success -eq 'true') -and ($stM.model -eq 'verity-story-v2') -and ($stM.parameters -match 'scenes=4;sceneOrder=1-4') -and ($stOut -match 'TITLE:') -and ($stOut -match 'Scene 1:') -and ($stOut -match 'Scene 4:') -and ($stOut -match 'Dialogue:') -and ($stOut -match 'Scene 4 image prompt:') -and ($stM.packId -eq $story.packId)
  Add-Test 'story_structure_scene_ordering_and_prompts' $okStory ("id=$($story.contentId); pack=$($story.packId); params=$($stM.parameters)")
  [void](B 'VerityBridge_Content_SaveSettings' @('OpenAI','dall-e-3','1024x1024',30,2,2,4))
  $storyConfirm=Parse-KV (B 'VerityBridge_Content_StoryStudio' @("Illustration confirmation $runTag",'Verity','studio','playful','short','2',$true,$false,'English'))
  Track-Id $storyConfirm.contentId
  [void](B 'VerityBridge_Content_SaveSettings' @('Mock','verity-mock-v1','1024x1024',30,2,2,4))
  Add-Test 'story_illustration_requires_confirmation' ($storyConfirm.success -eq 'true' -and $storyConfirm.imageErrorCode -eq 'ConfirmationRequired' -and $storyConfirm.imageContentId -eq '') ("imageErrorCode=$($storyConfirm.imageErrorCode); imageContentId='$($storyConfirm.imageContentId)'")
  $storyIll=Parse-KV (B 'VerityBridge_Content_StoryStudio' @("Illustrated story $runTag",'Verity','studio','playful','short','2',$true,$true,'English'))
  Track-Id $storyIll.contentId; Track-Id $storyIll.imageContentId
  Add-Test 'story_confirmed_scene_illustration' ($storyIll.success -eq 'true' -and $storyIll.imageContentId -match '^ct-\d+$' -and $storyIll.classification -eq 'MOCK ONLY') ("image=$($storyIll.imageContentId); classification=$($storyIll.classification)")

  # 5. Random Chaos: deterministic, reroll, variations, pack
  $ch1=Parse-KV (B 'VerityBridge_Content_RandomChaosStudio' @(4242,$false,$false,2,''))
  $ch2=Parse-KV (B 'VerityBridge_Content_RandomChaosStudio' @(4242,$false,$false,2,''))
  $ch3=Parse-KV (B 'VerityBridge_Content_RandomChaosStudio' @(4242,$false,$false,2,'setting'))
  foreach($c in @($ch1,$ch2,$ch3)){ Track-Id $c.contentId }
  $chOut=Unesc $ch1.output
  $okChaos=($ch1.success -eq 'true') -and ($ch1.batchCount -eq '2') -and ($ch1.output -eq $ch2.output) -and ($ch1.output -ne $ch3.output) -and ($chOut -match 'Character:') -and ($chOut -match 'Setting:') -and ($chOut -match 'Object:') -and ($chOut -match 'Event:') -and ($chOut -match 'Caption:')
  Add-Test 'random_chaos_deterministic_components_and_reroll' $okChaos ("seed=$($ch1.chaosSeed); deterministic=$($ch1.output -eq $ch2.output); rerollChanged=$($ch1.output -ne $ch3.output)")

  # 6. Verity active companion suggestions
  $suggOk=$true; $suggDetail=@()
  foreach($w in @('QuickSlop','Meme','Social','Character','Story','Chaos')){
    $s=Parse-KV (B 'VerityBridge_Content_VeritySuggestion' @($w,0))
    if(-not ($s.success -eq 'true' -and -not [string]::IsNullOrWhiteSpace($s.contentId) -and -not [string]::IsNullOrWhiteSpace($s.caption))){ $suggOk=$false }
    $suggDetail += "$w=$($s.caption)"
  }
  Add-Test 'verity_suggestions_all_workspaces' $suggOk ($suggDetail -join ',')

  # 7. Unified library/gallery metadata, favorites, search, pack export and safe paths
  $fav=Parse-KV (B 'VerityBridge_Content_ToggleFavorite' @($meme.contentId))
  $cFav=[int](B 'VerityBridge_Content_LibraryCount' @($runTag,'Meme',$true))
  $pv=Parse-KV (B 'VerityBridge_Content_PreviewById' @($meme.contentId))
  $pvOut=Unesc $pv.output
  $packExp=Parse-KV (B 'VerityBridge_Content_ExportPack' @($meme.contentId))
  $okGallery=($fav.success -eq 'true') -and ($cFav -eq 1) -and ($pvOut -match 'Pack: ' + [regex]::Escape($meme.packId)) -and ($pvOut -match 'Created:') -and ($pvOut -match 'Favorite: yes') -and ($packExp.success -eq 'true') -and (Test-Path -LiteralPath $packExp.exportedPath)
  Add-Test 'gallery_metadata_favorites_search_and_pack_export' $okGallery ("favoriteCount=$cFav; packExport=$($packExp.exportedPath)")

  $meta=Meta-Json $meme.imageContentId
  $safePath=($meta.assetPath -eq ($meme.imageContentId + '.png')) -and ($meta.assetPath -notmatch '[\/:]|\.\.') -and ($meta.assetHash -match '^[0-9a-f]{64}$')
  Add-Test 'safe_local_paths_and_image_metadata' $safePath ("assetPath=$($meta.assetPath); hash=$($meta.assetHash)")

  # 8. Missing credential honesty after Stage 061 changes
  [void](B 'VerityBridge_Content_SaveSettings' @('OpenAI','dall-e-3','1024x1024',30,2,2,4))
  $miss=Parse-KV (B 'VerityBridge_Content_MemeStudio' @("$runTag openai meme",'absurd','','','English',0,$true,$true))
  Track-Id $miss.contentId
  $okMiss=($miss.success -eq 'true') -and ($miss.imageErrorCode -eq 'MissingCredential') -and ($miss.imageContentId -eq '') -and ($miss.imageClassification -eq 'REAL') -and ((Unesc $miss.output) -match 'Image not generated \(MissingCredential\)')
  # 9. Russian and Ukrainian localization across factories (ASCII-safe Unicode escapes)
  $memeIdea = "$runTag " + (& $U '\u043c\u0435\u043c \u043f\u0440\u043e \u043a\u043e\u0442\u0430')
  $ruMeme = Parse-KV (B 'VerityBridge_Content_MemeStudio' @($memeIdea,'absurd','','','Russian',0,$false,$false))
  Track-Id $ruMeme.contentId
  $ukMeme = Parse-KV (B 'VerityBridge_Content_MemeStudio' @($memeIdea,'absurd','','','Ukrainian',0,$false,$false))
  Track-Id $ukMeme.contentId
  $ruM = Meta-Json $ruMeme.contentId
  $ukM = Meta-Json $ukMeme.contentId
  $ruTopic = "$runTag " + (& $U '\u0440\u0443\u0441\u0441\u043a\u0438\u0439 \u043f\u043e\u0441\u0442 \u0434\u043b\u044f \u0434\u0440\u0443\u0437\u0435\u0439')
  $ukTopic = "$runTag " + (& $U '\u0443\u043a\u0440\u0430\u0457\u043d\u0441\u044c\u043a\u0438\u0439 \u0434\u043e\u043f\u0438\u0441 \u0434\u043b\u044f \u0434\u0440\u0443\u0437\u0456\u0432')
  $ruSocial = Parse-KV (B 'VerityBridge_Content_SocialStudio' @('Telegram',$ruTopic,'funny','1',$false,$false,'Auto'))
  Track-Id $ruSocial.contentId
  $ukSocial = Parse-KV (B 'VerityBridge_Content_SocialStudio' @('Telegram',$ukTopic,'funny','1',$false,$false,'Auto'))
  Track-Id $ukSocial.contentId
  $ruS = Meta-Json $ruSocial.contentId
  $ukS = Meta-Json $ukSocial.contentId
  $ruStoryIdea = "$runTag " + (& $U '\u0438\u0441\u0442\u043e\u0440\u0438\u044f \u043f\u0440\u043e \u0434\u043e\u0431\u0440\u043e\u0433\u043e \u0440\u043e\u0431\u043e\u0442\u0430')
  $ruSetting = & $U '\u043c\u0430\u0441\u0442\u0435\u0440\u0441\u043a\u0430\u044f'
  $ruStory = Parse-KV (B 'VerityBridge_Content_StoryStudio' @($ruStoryIdea,'Verity',$ruSetting,'playful','short','2',$false,$false,'Auto'))
  Track-Id $ruStory.contentId
  $ruStM = Meta-Json $ruStory.contentId
  $ukCharName = (& $U '\u0421\u043e\u043d\u044f-') + $runTag
  $ukAppearance = & $U '\u0434\u0440\u0443\u0436\u0435\u043b\u044e\u0431\u043d\u044b\u0439 \u0441\u0444\u0435\u0440\u0438\u0447\u0435\u0441\u043a\u0438\u0439 \u043f\u043e\u043c\u043e\u0449\u043d\u0438\u043a'
  $ukPersonality = & $U '\u043b\u044e\u0431\u043e\u043f\u044b\u0442\u043d\u0430\u044f \u0438 \u0434\u043e\u0431\u0440\u0430\u044f'
  $ukChar = Parse-KV (B 'VerityBridge_Content_CharacterProfile' @($ukCharName,$ukAppearance,$ukPersonality,'storybook',$ruSetting,'expression',$false,$false,'Auto',0))
  Track-Id $ukChar.contentId
  $ukChM = Meta-Json $ukChar.contentId
  $okLoc = ($ruM.parameters -match 'language=Russian') -and ($ukM.parameters -match 'language=Ukrainian') -and
    ($ruM.body -match (& $U '\u041a\u041e\u0413\u0414\u0410|\u041c\u041e\u0419|VERITY')) -and ($ukM.body -match (& $U '\u041a\u041e\u041b\u0418|\u041c\u041e\u042f|VERITY')) -and
    ((Unesc $ruSocial.output) -match (& $U '\u0420\u0430\u0441\u0448\u0438\u0440\u0435\u043d\u043d\u044b\u0439 \u0432\u0430\u0440\u0438\u0430\u043d\u0442 \u0434\u043b\u044f')) -and
    ((Unesc $ukSocial.output) -match (& $U '\u0420\u043e\u0437\u0433\u043e\u0440\u043d\u0443\u0442\u0438\u0439 \u0432\u0430\u0440\u0456\u0430\u043d\u0442 \u0434\u043b\u044f')) -and
    ($ruS.parameters -match 'language=Russian') -and ($ukS.parameters -match 'language=Ukrainian') -and
    ($ruStM.parameters -match 'language=Russian') -and ($ruStM.parameters -match 'scenes=2;sceneOrder=1-2') -and
    ($ukChM.parameters -match (& $U 'name=\u0421\u043e\u043d\u044f-')) -and ($ukChM.body -match 'Structured reference prompt:')
  Add-Test 'russian_ukrainian_factory_localization' $okLoc ("meme=$($ruM.parameters -match 'language=Russian')/$($ukM.parameters -match 'language=Ukrainian'); social=$($ruS.parameters -match 'language=Russian')/$($ukS.parameters -match 'language=Ukrainian'); story=$($ruStM.parameters -match 'language=Russian')")

  # 10. Character variation metadata and profile link persistence
  $varProfile = Parse-KV (B 'VerityBridge_Content_CharacterProfile' @("Nova-$runTag",'yellow spherical engineer with goggles','curious, kind','storybook','Mars bakery','portrait',$false,$false,'English',0))
  Track-Id $varProfile.contentId
  $varM = Meta-Json $varProfile.contentId
  $varOk = $true; $varDetail = @()
  foreach ($vk in @('expression','pose','outfit')) {
    $v = Parse-KV (B 'VerityBridge_Content_CharacterVariation' @($varProfile.contentId,$vk,$false,$false))
    Track-Id $v.contentId
    $vm = Meta-Json $v.contentId
    $hasRef = ($vm.body -match 'Structured reference prompt:') -and ($vm.body -match 'yellow spherical engineer with goggles') -and ($vm.body -match 'distinct from the Verity mascot')
    if (-not ($v.success -eq 'true' -and $vm.parameters -match "variationKind=$vk" -and $vm.parameters -match 'style=storybook' -and $vm.packId -eq $varM.packId -and $hasRef)) { $varOk = $false }
    $varDetail += "$vk=$($v.contentId)"
  }
  Add-Test 'character_variation_metadata_and_profile_link' $varOk ("profile=$($varProfile.contentId); pack=$($varM.packId); $($varDetail -join ',')")
  Add-Test 'missing_credential_honesty_in_factories' $okMiss ("imageErrorCode=$($miss.imageErrorCode); text=$($miss.contentId)")
}
catch { Add-Test 'stage061_com_fatal' $false $_.Exception.Message }
finally {
  try {
    if ($script:cn) {
      $list = B 'VerityBridge_Content_List' @($runTag,'',$false)
      $ids = @([regex]::Matches($list,'ct-\d+') | ForEach-Object { $_.Value } | Sort-Object -Unique)
      foreach($tid in $script:tracked){ if($ids -notcontains $tid){ $ids += $tid } }
      foreach($id in ($ids | Sort-Object -Unique)){ try { [void](Call-Bridge $script:cn 'VerityBridge_Content_Delete' @($id)) } catch {} }
      if($orig -and $orig.imageProvider){ [void](Call-Bridge $script:cn 'VerityBridge_Content_SaveSettings' @($orig.imageProvider,$orig.imageModel,$orig.imageSize,[int]$orig.timeoutSeconds,[int]$orig.maxAttempts,[int]$orig.maxBatch,[int]$orig.costLimitUnits)) }
    }
  } catch {}
  if($script:cn){ try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($script:cn) } catch {} }
  if($connector){ try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($connector) } catch {} }
}
[System.IO.File]::WriteAllText((Join-Path $OutDir 'content_studio_stage061_com_results.json'), ([pscustomobject]@{timestamp=(Get-Date -Format o);tests=@($tests.ToArray())} | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
if(@($tests | Where-Object { $_.status -ne 'PASS' }).Count -gt 0){ exit 1 }
exit 0
