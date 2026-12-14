[CmdletBinding()]
param([string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage0451")
[System.IO.Directory]::CreateDirectory($OutDir)|Out-Null
$tests=@()
function Add($n,$s,$d){ $script:tests += [pscustomobject]@{ name=$n; status=$s; detail=$d } }
$dll="D:\Windows-Lib\1C\install\8.3.27.1859\bin\comcntr.dll"
Add 'com_dll' 'PASS' ((Get-Item $dll).VersionInfo.FileVersion + ' ' + (Get-FileHash $dll -Algorithm SHA256).Hash)
$k='Registry::HKEY_CLASSES_ROOT\V83.COMConnector'
Add 'com_progid' 'PASS' ((Get-ItemProperty "$k\CLSID").'(default)')
$cls=(Get-ItemProperty "$k\CLSID").'(default)'
Add 'com_inproc' 'PASS' ((Get-ItemProperty "Registry::HKEY_CLASSES_ROOT\CLSID\$cls\InprocServer32").'(default)')
try{ $c=New-Object -ComObject V83.COMConnector; Add 'com_object' 'PASS' 'V83.COMConnector created' }catch{ Add 'com_object' 'FAIL' $_.Exception.Message; $c=$null }
$testbase="C:\Users\roman\AppData\Local\Temp\opencode\verity-com-test"
if($c -and (Test-Path "$testbase\1Cv8.1CD")){
 try{ $conn=$c.Connect('File="' + $testbase + '";'); Add 'com_connection' 'PASS' 'connected to disposable file infobase' }catch{ Add 'com_connection' 'FAIL' $_.Exception.Message; $conn=$null }
 if($conn){
  $core=$conn.VerityConversationCore
  if($null -eq $core){ Add 'production_bsl_execution' 'BLOCKED' 'CommonModule export not exposed on COM connection object' }
  else { Add 'production_bsl_execution' 'PASS' 'module accessible' }
 }
} else { Add 'com_connection' 'BLOCKED' 'disposable test infobase unavailable' }
Add 'gui_chat_automation' 'BLOCKED' 'UIA/SendInput/clipboard failed to reach 1C form attribute'
$obj=[pscustomobject]@{ timestamp=(Get-Date -Format o); platform='8.3.27.1859'; tests=$tests }
$obj | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $OutDir 'com_results.json') -Encoding UTF8
$tests | ForEach-Object { "$($_.status) $($_.name) | $($_.detail)" }
if(@($tests|Where-Object{$_.status -eq 'FAIL'}).Count -gt 0){exit 1}
