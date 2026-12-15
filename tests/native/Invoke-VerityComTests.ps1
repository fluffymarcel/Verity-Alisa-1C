[CmdletBinding()]
param(
    [string]$TestBase = "C:\Users\roman\AppData\Local\Temp\opencode\verity-com-test",
    [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage046"
)

[System.IO.Directory]::CreateDirectory($OutDir) | Out-Null
$tests = New-Object System.Collections.Generic.List[object]

function Add-Test {
    param([string]$Name, [string]$Status, [string]$Detail, $Evidence)
    $tests.Add([pscustomobject]@{ name=$Name; status=$Status; detail=$Detail; evidence=$Evidence })
}
function Invoke-Bridge {
    param($Conn, [string]$Name, [object[]]$Arguments)
    return $Conn.GetType().InvokeMember($Name,
        [System.Reflection.BindingFlags]::InvokeMethod, $null, $Conn, $Arguments)
}
function B { param($Conn,$Name,$Arguments) [string](Invoke-Bridge $Conn $Name $Arguments) }
function Parse-KV {
    param([string]$Text)
    $d = @{}
    foreach ($part in ($Text -split '\|')) {
        $i = $part.IndexOf('=')
        if ($i -gt 0) { $d[$part.Substring(0,$i)] = $part.Substring($i+1) }
    }
    return $d
}
function Parse-History {
    param([string]$Text)
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($rec in ($Text -split '~')) {
        if ([string]::IsNullOrWhiteSpace($rec)) { continue }
        $d = @{}
        foreach ($field in ($rec -split ';')) {
            $i = $field.IndexOf('=')
            if ($i -gt 0) {
                $v = $field.Substring($i+1).Replace('%7E','~').Replace('%3B',';').Replace('%7C','|')
                $d[$field.Substring(0,$i)] = $v
            }
        }
        $list.Add($d)
    }
    return $list.ToArray()
}

$dll = "D:\Windows-Lib\1C\install\8.3.27.1859\bin\comcntr.dll"
$connector = $null; $conn = $null

try {
    try {
        $connector = New-Object -ComObject V83.COMConnector
        Add-Test 'com_object' 'PASS' 'V83.COMConnector created' @{ sha256=(Get-FileHash $dll -Algorithm SHA256).Hash }
    } catch { Add-Test 'com_object' 'FAIL' $_.Exception.Message $null }

    if ($null -ne $connector) {
        try {
            $conn = $connector.Connect('File="' + $TestBase + '";')
            Add-Test 'com_connection' 'PASS' 'connected to disposable file infobase' @{ testbase=$TestBase }
        } catch { Add-Test 'com_connection' 'FAIL' $_.Exception.Message $null }

        if ($null -ne $conn) {
            # Ping + Core delegation
            $ping = $null
            try {
                $ping = Parse-KV (B $conn 'VerityBridge_Ping' @())
                $ok = ($ping['bridge'] -eq 'verity-external-bridge-v1' -and $ping['configuration'] -eq 'VerityAlisaAI' -and
                       $ping['platform'] -eq '8.3.27.1859' -and $ping['coreAvailable'] -eq 'true' -and $ping.ContainsKey('coreMood'))
                Add-Test 'bridge_ping' $(if($ok){'PASS'}else{'FAIL'}) 'ExternalConnectionModule reached' $ping
            } catch { Add-Test 'bridge_ping' 'FAIL' $_.Exception.Message $null }

            try {
                $st = Parse-KV (B $conn 'VerityBridge_GetState' @())
                Add-Test 'core_delegation' $(if($st['Mood'] -eq $ping['coreMood'] -and $st['Expression'] -eq $ping['coreExpression']){'PASS'}else{'FAIL'}) 'Ping read live Core state' @{ pingMood=$ping['coreMood']; stateMood=$st['Mood'] }
            } catch { Add-Test 'core_delegation' 'FAIL' $_.Exception.Message $null }

            # Legacy single-active-session operations (GUI-compatible path)
            try {
                $sent = Parse-KV (B $conn 'VerityBridge_SendMessage' @('Привет, Верити!'))
                Add-Test 'send_message' $(if(-not [string]::IsNullOrWhiteSpace($sent['Reply']) -and $sent['Mood'] -ne ''){'PASS'}else{'FAIL'}) 'legacy SendMessage delegated' $sent
            } catch { Add-Test 'send_message' 'FAIL' $_.Exception.Message $null }
            try {
                $h = Parse-History (B $conn 'VerityBridge_GetHistory' @())
                Add-Test 'get_history' $(if($h.Count -ge 2 -and $h[$h.Count-2]['role'] -eq 'user'){'PASS'}else{'FAIL'}) 'history roles/ordering' @{ count=$h.Count }
            } catch { Add-Test 'get_history' 'FAIL' $_.Exception.Message $null }
            try {
                $st = Parse-KV (B $conn 'VerityBridge_GetState' @())
                Add-Test 'get_state' 'PASS' 'state read through Core' $st
            } catch { Add-Test 'get_state' 'FAIL' $_.Exception.Message $null }
            try {
                $before = (Parse-History (B $conn 'VerityBridge_GetHistory' @())).Count
                $say = Parse-KV (B $conn 'VerityBridge_SaySomething' @())
                $after = (Parse-History (B $conn 'VerityBridge_GetHistory' @())).Count
                Add-Test 'say_something' $(if($after -eq $before+1 -and $say['Reply'] -ne ''){'PASS'}else{'FAIL'}) 'SaySomething appended one entry' @{ before=$before; after=$after }
            } catch { Add-Test 'say_something' 'FAIL' $_.Exception.Message $null }
            try {
                [void](B $conn 'VerityBridge_ResetSession' @())
                $after = (Parse-History (B $conn 'VerityBridge_GetHistory' @())).Count
                $st = Parse-KV (B $conn 'VerityBridge_GetState' @())
                Add-Test 'reset_session' $(if($after -eq 0 -and $st['Mood'] -eq 'Idle'){'PASS'}else{'FAIL'}) 'active session reset' @{ after=$after; mood=$st['Mood'] }
            } catch { Add-Test 'reset_session' 'FAIL' $_.Exception.Message $null }

            # Persistence across new connection and new process
            try {
                $marker = "verity-persist-" + [guid]::NewGuid().ToString('N')
                [void](B $conn 'VerityBridge_SendMessage' @($marker))
                $same = B $conn 'VerityBridge_GetHistory' @()
                [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($conn); $conn = $null
                [System.GC]::Collect(); [System.GC]::WaitForPendingFinalizers()
                $childOut = Join-Path $OutDir 'reconnect_child.txt'
                $childScript = Join-Path $env:TEMP 'verity_reconnect_read.ps1'
                $childCode = @'
param([string]$Base,[string]$Out)
$c = New-Object -ComObject V83.COMConnector
$cn = $null
try {
  $cn = $c.Connect('File="' + $Base + '";')
  $h = $cn.GetType().InvokeMember('VerityBridge_GetHistory',[System.Reflection.BindingFlags]::InvokeMethod,$null,$cn,@())
  [System.IO.File]::WriteAllText($Out,[string]$h,(New-Object System.Text.UTF8Encoding($false)))
} finally {
  if ($cn) { [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($cn) }
  [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($c)
}
'@
                [System.IO.File]::WriteAllText($childScript,$childCode,(New-Object System.Text.UTF8Encoding($false)))
                & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $childScript -Base $TestBase -Out $childOut 2>$null | Out-Null
                $childHist = if(Test-Path $childOut){[System.IO.File]::ReadAllText($childOut,(New-Object System.Text.UTF8Encoding($false)))}else{''}
                $conn = $connector.Connect('File="' + $TestBase + '";')
                $again = B $conn 'VerityBridge_GetHistory' @()
                Add-Test 'persistence_reconnect' $(if($same.Contains($marker) -and $childHist.Contains($marker) -and $again.Contains($marker)){'PASS'}else{'FAIL'}) 'same/new connection and new process' @{ same=$same.Contains($marker); process=$childHist.Contains($marker); reconnect=$again.Contains($marker) }
            } catch {
                Add-Test 'persistence_reconnect' 'FAIL' $_.Exception.Message $null
                if($null -eq $conn){try{$conn=$connector.Connect('File="' + $TestBase + '";')}catch{}}
            }

            # Same-user conversation isolation
            $idA = $null; $idB = $null
            try {
                $idA = (Parse-KV (B $conn 'VerityBridge_NewConversation' @()))['ConversationId']
                $idB = (Parse-KV (B $conn 'VerityBridge_NewConversation' @()))['ConversationId']
                $mA = "marker-A-" + [guid]::NewGuid().ToString('N')
                $mB = "marker-B-" + [guid]::NewGuid().ToString('N')
                $rA = Parse-KV (B $conn 'VerityBridge_SendMessageTo' @($idA,$mA))
                $rB = Parse-KV (B $conn 'VerityBridge_SendMessageTo' @($idB,$mB))
                $hA = B $conn 'VerityBridge_GetHistoryFor' @($idA)
                $hB = B $conn 'VerityBridge_GetHistoryFor' @($idB)
                [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($conn); $conn = $null
                [System.GC]::Collect(); [System.GC]::WaitForPendingFinalizers()
                $conn = $connector.Connect('File="' + $TestBase + '";')
                $restored = Parse-KV (B $conn 'VerityBridge_RestoreConversation' @($idA))
                $hA2 = B $conn 'VerityBridge_GetHistoryFor' @($idA)
                $list = B $conn 'VerityBridge_ListConversations' @()
                $ok = ($idA -ne $idB -and $rA['Error'] -eq '' -and $rB['Error'] -eq '' -and
                       $hA.Contains($mA) -and -not $hA.Contains($mB) -and
                       $hB.Contains($mB) -and -not $hB.Contains($mA) -and
                       $restored['Restored'] -eq 'true' -and $hA2.Contains($mA) -and
                       $list.Contains($idA) -and $list.Contains($idB))
                Add-Test 'session_isolation' $(if($ok){'PASS'}else{'FAIL'}) 'two conversations isolated and restored after reconnect' @{ idA=$idA; idB=$idB; aHasA=$hA.Contains($mA); aHasB=$hA.Contains($mB); bHasA=$hB.Contains($mA); bHasB=$hB.Contains($mB); restored=$hA2.Contains($mA); errA=$rA['Error']; errB=$rB['Error']; restoredFlag=$restored['Restored']; list=$list; listOk=($list.Contains($idA) -and $list.Contains($idB)) }
            } catch { Add-Test 'session_isolation' 'FAIL' $_.Exception.Message $null }

            try {
                $pA = "reset-A-" + [guid]::NewGuid().ToString('N')
                $pB = "reset-B-" + [guid]::NewGuid().ToString('N')
                [void](B $conn 'VerityBridge_SendMessageTo' @($idA,$pA))
                [void](B $conn 'VerityBridge_SendMessageTo' @($idB,$pB))
                $rr = Parse-KV (B $conn 'VerityBridge_ResetConversation' @($idA))
                $hA = B $conn 'VerityBridge_GetHistoryFor' @($idA)
                $hB = B $conn 'VerityBridge_GetHistoryFor' @($idB)
                $stA = Parse-KV (B $conn 'VerityBridge_GetStateFor' @($idA))
                $aCleared = ($hA -notlike ('*' + $pA + '*'))
                $ok = ($aCleared -and $hB.Contains($pB) -and $stA['Mood'] -eq 'Idle' -and $rr['Error'] -eq '')
                Add-Test 'session_reset_isolation' $(if($ok){'PASS'}else{'FAIL'}) 'reset affects only target conversation' @{ aCleared=$aCleared; bIntact=$hB.Contains($pB); mood=$stA['Mood']; archive='reset clears target history; no separate archive implemented' }
            } catch { Add-Test 'session_reset_isolation' 'FAIL' $_.Exception.Message $null }

            Add-Test 'user_isolation' 'BLOCKED' 'SystemSettingsStorage is per authenticated 1C user by platform design, but no second authorized infobase user was provisioned; isolation was not simulated with a caller-supplied string.' @{ storage='SystemSettingsStorage'; simulated=$false }

            try {
                $mig = Parse-KV (B $conn 'VerityBridge_MigrationStatus' @())
                Add-Test 'migration_status' $(if($mig['Status'] -match '^(no-legacy-data|legacy-preserved-unassigned)$'){'PASS'}else{'FAIL'}) 'legacy data preserved; ownership ambiguity never assigned' $mig
            } catch { Add-Test 'migration_status' 'FAIL' $_.Exception.Message $null }

            try {
                $bad = Parse-KV (B $conn 'VerityBridge_SendMessageTo' @('not-a-valid-id','x'))
                $blank = Parse-KV (B $conn 'VerityBridge_SendMessageTo' @($idB,'   '))
                $long = Parse-KV (B $conn 'VerityBridge_SendMessageTo' @($idB,('x' * 5000)))
                $ok = ($bad['Error'] -eq 'InvalidConversationId' -and $blank['Reply'] -eq '' -and $long['Reply'] -ne '' -and $long['Error'] -eq '')
                Add-Test 'error_handling' $(if($ok){'PASS'}else{'FAIL'}) 'invalid ID, blank and long input handled safely' @{ invalid=$bad; blank=$blank; longOk=($long['Reply'] -ne '') }
            } catch { Add-Test 'error_handling' 'FAIL' $_.Exception.Message $null }

            # Production dialogue: Russian, Ukrainian, Surzhyk, punctuation, Unicode
            try {
                $inputs = @('Привет, Верити!','Ты сегодня какая-то подозрительно милая.','А почему?','Что ты задумала?',
                            'Привіт, Вериті!','Я тобі довіряю.','А чому?','Що ти задумала?',
                            'Привіт, Верити, як справи?!','Класно! 😊','   ','')
                $lines = @(); $allOk = $true
                foreach ($line in $inputs) {
                    $r = Parse-KV (B $conn 'VerityBridge_SendMessageTo' @($idB,$line))
                    $expectEmpty = [string]::IsNullOrWhiteSpace($line)
                    $ok = ($r['Error'] -eq '' -and $(if($expectEmpty){$r['Reply'] -eq ''}else{$r['Reply'] -ne ''}) -and $r['Mood'] -ne '' -and $r['Expression'] -ne '')
                    if(-not $ok){$allOk=$false}
                    $lines += [pscustomobject]@{ input=$line; reply=$r['Reply']; mood=$r['Mood']; expression=$r['Expression']; ok=$ok }
                }
                Add-Test 'dialogue_extended' $(if($allOk){'PASS'}else{'FAIL'}) 'RU/UK/Surzhyk/Unicode/punctuation/empty through production BSL' $lines
            } catch { Add-Test 'dialogue_extended' 'FAIL' $_.Exception.Message $null }

            try {
                $names = @('Idle','Happy','Smug','Confused','Suspicious','Offended','EvilGrin','Wholesome','Sleepy','Chaos','Genius','Shocked')
                $missing = @()
                foreach($n in $names){ if(-not (Test-Path "D:\Windows-Lib\1C\Verity_alisa\src\1c\CommonPictures\VerityExpression$n\Ext\Picture\Picture.png")){$missing += $n} }
                $unmapped = @()
                foreach($line in $lines){
                    if($names -notcontains $line.expression -and $unmapped -notcontains $line.expression){$unmapped += $line.expression}
                }
                Add-Test 'expression_mapping' $(if($missing.Count -eq 0 -and $unmapped.Count -eq 0){'PASS'}else{'FAIL'}) 'BSL-selected expressions map to the 12 expression resources; GUI picture update tested separately' @{ pictures=$names.Count; missing=$missing; unmapped=$unmapped; mascotPresent=(Test-Path 'D:\Windows-Lib\1C\Verity_alisa\src\1c\CommonPictures\VerityMascot\Ext\Picture\Picture.png') }
            } catch { Add-Test 'expression_mapping' 'FAIL' $_.Exception.Message $null }
        }
    }
    Add-Test 'gui_chat_automation' 'BLOCKED' 'UIA/SendInput/clipboard text injection still fails; COM BSL PASS is not GUI PASS.' $null
}
catch { Add-Test 'harness' 'FAIL' $_.Exception.Message $null }
finally {
    if($null -ne $conn){try{[void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($conn)}catch{}}
    if($null -ne $connector){try{[void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($connector)}catch{}}
    [System.GC]::Collect(); [System.GC]::WaitForPendingFinalizers()
}

$result=[pscustomobject]@{ timestamp=(Get-Date -Format o); platform='8.3.27.1859'; testBase=$TestBase; bridge='ExternalConnectionModule -> VerityConversationCore'; tests=$tests.ToArray() }
$jsonPath=Join-Path $OutDir 'com_results.json'
[System.IO.File]::WriteAllText($jsonPath,($result|ConvertTo-Json -Depth 12),(New-Object System.Text.UTF8Encoding($false)))
foreach($t in $tests){"$($t.status) $($t.name) | $($t.detail)"}
"json=$jsonPath"
if(@($tests|Where-Object{$_.status -eq 'FAIL'}).Count -gt 0){exit 1}
exit 0
