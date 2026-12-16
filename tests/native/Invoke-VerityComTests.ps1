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
    # Comma keeps a one-element result an array instead of unrolling to a hashtable.
    return ,$list.ToArray()
}
function Parse-Detailed {
    param([string]$Text)
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($rec in ($Text -split '~')) {
        if ([string]::IsNullOrWhiteSpace($rec)) { continue }
        $d = @{}
        foreach ($field in ($rec -split ';')) {
            $i = $field.IndexOf('=')
            if ($i -gt 0) {
                $v = $field.Substring($i+1).Replace('%3B',';').Replace('%7E','~').Replace('%7C','|')
                $d[$field.Substring(0,$i)] = $v
            }
        }
        $list.Add($d)
    }
    # Comma keeps a one-element result an array instead of unrolling to a hashtable.
    return ,$list.ToArray()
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
                [void](B $conn 'VerityBridge_ResetSession' @())
                $before = (Parse-History (B $conn 'VerityBridge_GetHistory' @())).Count
                $say = Parse-KV (B $conn 'VerityBridge_SaySomething' @())
                $after = (Parse-History (B $conn 'VerityBridge_GetHistory' @())).Count
                Add-Test 'say_something' $(if($before -eq 0 -and $after -eq 1 -and $say['Reply'] -ne ''){'PASS'}else{'FAIL'}) 'SaySomething appended one entry to a clean conversation' @{ before=$before; after=$after }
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

            # ---------------- Stage 049: persistent character preferences ----------------
            $pref0 = @{}
            try {
                $pref0 = Parse-KV (B $conn 'VerityBridge_LoadPreferences' @())
                $ok = ($pref0.ContainsKey('ThemeMode') -and $pref0['ThemeMode'] -in @('Brainrot','Balanced','Calm') -and
                       $pref0['LanguageMode'] -in @('Auto','Russian') -and
                       $pref0['CharacterVisibility'] -in @('true','false') -and
                       $pref0['ShowTimestamps'] -in @('true','false') -and
                       $pref0['ShowStatus'] -in @('true','false'))
                Add-Test 'preferences_defaults' $(if($ok){'PASS'}else{'FAIL'}) 'preference set readable with validated values' $pref0
            } catch { Add-Test 'preferences_defaults' 'FAIL' $_.Exception.Message $null }

            try {
                $p1 = Parse-KV (B $conn 'VerityBridge_SavePreferences' @('Balanced',$false,$false,'Russian',$false,$false))
                $ok = ($p1['ThemeMode'] -eq 'Balanced' -and $p1['ReducedMotion'] -eq 'false' -and
                       $p1['CharacterVisibility'] -eq 'false' -and $p1['LanguageMode'] -eq 'Russian' -and
                       $p1['ShowTimestamps'] -eq 'false' -and $p1['ShowStatus'] -eq 'false')
                Add-Test 'preferences_save_restore' $(if($ok){'PASS'}else{'FAIL'}) 'save returns normalized stored values' $p1
            } catch { Add-Test 'preferences_save_restore' 'FAIL' $_.Exception.Message $null }

            try {
                [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($conn); $conn = $null
                [System.GC]::Collect(); [System.GC]::WaitForPendingFinalizers()
                $conn = $connector.Connect('File="' + $TestBase + '";')
                $p1r = Parse-KV (B $conn 'VerityBridge_LoadPreferences' @())
                $ok = ($p1r['ThemeMode'] -eq 'Balanced' -and $p1r['CharacterVisibility'] -eq 'false' -and $p1r['LanguageMode'] -eq 'Russian')
                Add-Test 'preferences_persistence_reconnect' $(if($ok){'PASS'}else{'FAIL'}) 'preferences survive a new COM connection' $p1r
            } catch {
                Add-Test 'preferences_persistence_reconnect' 'FAIL' $_.Exception.Message $null
                if($null -eq $conn){try{$conn=$connector.Connect('File="' + $TestBase + '";')}catch{}}
            }

            try {
                $p2 = Parse-KV (B $conn 'VerityBridge_SavePreferences' @('Hacker','yes','yes','Ukrainian','no','no'))
                $ok = ($p2['ThemeMode'] -eq 'Brainrot' -and $p2['ReducedMotion'] -eq 'true' -and
                       $p2['CharacterVisibility'] -eq 'true' -and $p2['LanguageMode'] -eq 'Auto' -and
                       $p2['ShowTimestamps'] -eq 'false' -and $p2['ShowStatus'] -eq 'false')
                Add-Test 'preferences_invalid_values' $(if($ok){'PASS'}else{'FAIL'}) 'unknown theme/language rejected; booleans coerced; no fake Ukrainian mode' $p2
            } catch { Add-Test 'preferences_invalid_values' 'FAIL' $_.Exception.Message $null }

            # ---------------- Stage 049: conversation history metadata ----------------
            $idH1 = $null; $idH2 = $null
            try {
                $idH1 = (Parse-KV (B $conn 'VerityBridge_NewConversation' @()))['ConversationId']
                $det0 = Parse-Detailed (B $conn 'VerityBridge_ListConversationsDetailed' @())
                $rec0 = @($det0 | Where-Object { $_.id -eq $idH1 })[0]
                $ok = ($rec0 -ne $null -and $rec0['title'] -eq 'Нова розмова' -and $rec0['count'] -eq '0' -and $rec0['active'] -eq 'true' -and $rec0['created'] -ne '')
                Add-Test 'conversation_title_fallback' $(if($ok){'PASS'}else{'FAIL'}) 'empty conversation has fallback title, zero count, created timestamp' $rec0
            } catch { Add-Test 'conversation_title_fallback' 'FAIL' $_.Exception.Message $null }

            try {
                $titleSource = 'Заголовок разговора для проверки ' + ('ж' * 80)
                [void](B $conn 'VerityBridge_SendMessageTo' @($idH1,$titleSource))
                $det1 = Parse-Detailed (B $conn 'VerityBridge_ListConversationsDetailed' @())
                $rec1 = @($det1 | Where-Object { $_.id -eq $idH1 })[0]
                $ok = ($rec1 -ne $null -and $rec1['title'].Length -le 63 -and $rec1['title'].StartsWith('Заголовок разговора') -and [int]$rec1['count'] -eq 2 -and $rec1['updated'] -ne '')
                Add-Test 'conversation_title_derived' $(if($ok){'PASS'}else{'FAIL'}) 'title derived from first user message, truncated, 2 stored entries' $rec1
            } catch { Add-Test 'conversation_title_derived' 'FAIL' $_.Exception.Message $null }

            try {
                [void](B $conn 'VerityBridge_RestoreConversation' @($idH1))
                $det2 = Parse-Detailed (B $conn 'VerityBridge_ListConversationsDetailed' @())
                $actives = @($det2 | Where-Object { $_.active -eq 'true' })
                $recA = @($det2 | Where-Object { $_.id -eq $idH1 })[0]
                $ok = ($actives.Count -eq 1 -and $recA['active'] -eq 'true')
                Add-Test 'conversation_listing_active' $(if($ok){'PASS'}else{'FAIL'}) 'exactly one active conversation marker after restore' @{ active=$actives.Count; total=@($det2).Count }
            } catch { Add-Test 'conversation_listing_active' 'FAIL' $_.Exception.Message $null }

            try {
                $hBefore = (Parse-History (B $conn 'VerityBridge_GetHistoryFor' @($idH1))).Count
                $cont = Parse-KV (B $conn 'VerityBridge_SendMessageTo' @($idH1,'Продолжаем этот разговор'))
                $hAfter = (Parse-History (B $conn 'VerityBridge_GetHistoryFor' @($idH1))).Count
                $ok = ($cont['Error'] -eq '' -and $hAfter -eq $hBefore + 2)
                Add-Test 'conversation_open_continue' $(if($ok){'PASS'}else{'FAIL'}) 'restored conversation continues and appends 2 entries' @{ before=$hBefore; after=$hAfter }
            } catch { Add-Test 'conversation_open_continue' 'FAIL' $_.Exception.Message $null }

            try {
                $idH2 = (Parse-KV (B $conn 'VerityBridge_NewConversation' @()))['ConversationId']
                $markerH2 = 'marker-H2-' + [guid]::NewGuid().ToString('N')
                [void](B $conn 'VerityBridge_SendMessageTo' @($idH2,$markerH2))
                $del = Parse-KV (B $conn 'VerityBridge_DeleteConversation' @($idH1))
                $h1 = B $conn 'VerityBridge_GetHistoryFor' @($idH1)
                $h2 = B $conn 'VerityBridge_GetHistoryFor' @($idH2)
                $det3 = Parse-Detailed (B $conn 'VerityBridge_ListConversationsDetailed' @())
                $ok = ($del['Deleted'] -eq 'true' -and $del['Error'] -eq '' -and
                       [string]::IsNullOrWhiteSpace($h1) -and
                       $h2.Contains($markerH2) -and
                       -not ($det3 | Where-Object { $_.id -eq $idH1 }) -and
                       ($det3 | Where-Object { $_.id -eq $idH2 }))
                Add-Test 'conversation_delete' $(if($ok){'PASS'}else{'FAIL'}) 'targeted deletion clears only the selected conversation' @{ deleted=$del['Deleted']; h1Empty=[string]::IsNullOrWhiteSpace($h1); unrelatedIntact=$h2.Contains($markerH2) }
            } catch { Add-Test 'conversation_delete' 'FAIL' $_.Exception.Message $null }

            try {
                $baddel = Parse-KV (B $conn 'VerityBridge_DeleteConversation' @('vc-99999999'))
                $ok = ($baddel['Deleted'] -eq 'false' -and $baddel['Error'] -eq 'InvalidConversationId')
                Add-Test 'conversation_delete_invalid' $(if($ok){'PASS'}else{'FAIL'}) 'unregistered ID cannot be deleted' $baddel
            } catch { Add-Test 'conversation_delete_invalid' 'FAIL' $_.Exception.Message $null }

            try {
                [void](B $conn 'VerityBridge_RestoreConversation' @($idH2))
                $delActive = Parse-KV (B $conn 'VerityBridge_DeleteConversation' @($idH2))
                $newActive = $delActive['NewActiveId']
                $ok = ($delActive['Deleted'] -eq 'true' -and -not [string]::IsNullOrWhiteSpace($newActive))
                if ($ok) {
                    $stNew = Parse-KV (B $conn 'VerityBridge_GetStateFor' @($newActive))
                    $ok = ($stNew['Error'] -eq '' -and $stNew['Mood'] -ne '')
                }
                Add-Test 'conversation_delete_active_switch' $(if($ok){'PASS'}else{'FAIL'}) 'deleting the active conversation selects a valid active replacement' @{ newActive=$newActive }
            } catch { Add-Test 'conversation_delete_active_switch' 'FAIL' $_.Exception.Message $null }

            # ---------------- Stage 049: character state ----------------
            try {
                $idE = (Parse-KV (B $conn 'VerityBridge_NewConversation' @()))['ConversationId']
                $stE = Parse-KV (B $conn 'VerityBridge_GetStateFor' @($idE))
                $ok = ($stE['Mood'] -eq 'Idle' -and $stE['Expression'] -eq 'Idle' -and $stE['Error'] -eq '')
                Add-Test 'expression_default_state' $(if($ok){'PASS'}else{'FAIL'}) 'new conversation starts Idle/Idle' $stE
            } catch { Add-Test 'expression_default_state' 'FAIL' $_.Exception.Message $null }

            try {
                $sentE = Parse-KV (B $conn 'VerityBridge_SendMessageTo' @($idE,'Ты сегодня очень милая'))
                $stE2 = Parse-KV (B $conn 'VerityBridge_GetStateFor' @($idE))
                $ok = ($sentE['Reply'] -ne '' -and $stE2['Expression'] -eq $sentE['Expression'] -and $stE2['Mood'] -eq $sentE['Mood'] -and $stE2['Expression'] -ne '')
                Add-Test 'expression_state_restored' $(if($ok){'PASS'}else{'FAIL'}) 'stored state matches the generated reply after send' @{ mood=$stE2['Mood']; expression=$stE2['Expression'] }
            } catch { Add-Test 'expression_state_restored' 'FAIL' $_.Exception.Message $null }

            # ---------------- Stage 049: language preference behaviour ----------------
            try {
                [void](B $conn 'VerityBridge_SavePreferences' @('Brainrot',$false,$true,'Russian',$true,$true))
                $tags = @('Bro','No cap','Sigma mode','NPC energy','Rizz','Skibidi','Actually','Whatever','Trust me','Okay')
                $violations = @()
                for ($i = 1; $i -le 14; $i++) {
                    $lr = Parse-KV (B $conn 'VerityBridge_SendMessageTo' @($idE,'Расскажи что-нибудь про ауру и калькулятор'))
                    foreach ($tg in $tags) { if ($lr['Reply'] -like ('*' + $tg + '*')) { $violations += $tg } }
                }
                for ($i = 1; $i -le 6; $i++) {
                    $sp = Parse-KV (B $conn 'VerityBridge_SaySomethingTo' @($idE))
                    foreach ($tg in $tags) { if ($sp['Reply'] -like ('*' + $tg + '*')) { $violations += $tg } }
                }
                Add-Test 'language_mode_russian' $(if($violations.Count -eq 0){'PASS'}else{'FAIL'}) 'Russian mode produces no English slang tags across 14 replies and 6 spontaneous phrases' @{ violations=@($violations | Sort-Object -Unique) }
            } catch { Add-Test 'language_mode_russian' 'FAIL' $_.Exception.Message $null }

            try {
                $rest = Parse-KV (B $conn 'VerityBridge_SavePreferences' @($pref0['ThemeMode'],($pref0['ReducedMotion'] -eq 'true'),($pref0['CharacterVisibility'] -eq 'true'),$pref0['LanguageMode'],($pref0['ShowTimestamps'] -eq 'true'),($pref0['ShowStatus'] -eq 'true')))
                $ok = ($rest['ThemeMode'] -eq $pref0['ThemeMode'] -and $rest['LanguageMode'] -eq $pref0['LanguageMode'] -and
                       $rest['CharacterVisibility'] -eq $pref0['CharacterVisibility'] -and $rest['ShowTimestamps'] -eq $pref0['ShowTimestamps'])
                Add-Test 'preferences_restored_after_tests' $(if($ok){'PASS'}else{'FAIL'}) 'original preferences restored after the suite' $rest
            } catch { Add-Test 'preferences_restored_after_tests' 'FAIL' $_.Exception.Message $null }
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
