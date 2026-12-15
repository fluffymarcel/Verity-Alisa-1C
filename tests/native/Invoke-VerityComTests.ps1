[CmdletBinding()]
param(
    [string]$TestBase = "C:\Users\roman\AppData\Local\Temp\opencode\verity-com-test",
    [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage0452"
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
$connector = $null
$conn = $null

try {
    # Group 1: COM object creation
    try {
        $connector = New-Object -ComObject V83.COMConnector
        $dllHash = (Get-FileHash $dll -Algorithm SHA256).Hash
        Add-Test 'com_object' 'PASS' 'V83.COMConnector created' @{ dll_sha256=$dllHash; dll_version=(Get-Item $dll).VersionInfo.FileVersion }
    } catch {
        Add-Test 'com_object' 'FAIL' $_.Exception.Message $null
    }

    if ($null -ne $connector) {
        # Group 2: COM connection
        try {
            $conn = $connector.Connect('File="' + $TestBase + '";')
            Add-Test 'com_connection' 'PASS' 'connected to disposable file infobase' @{ testbase=$TestBase }
        } catch {
            Add-Test 'com_connection' 'FAIL' $_.Exception.Message $null
        }

        if ($null -ne $conn) {
            # Group 3: bridge Ping (identity + Core delegation via GetState)
            $ping = $null
            try {
                $pingRaw = [string](Invoke-Bridge $conn 'VerityBridge_Ping' @())
                $ping = Parse-KV $pingRaw
                $ok = ($ping['bridge'] -eq 'verity-external-bridge-v1' -and
                       $ping['configuration'] -eq 'VerityAlisaAI' -and
                       $ping['platform'] -eq '8.3.27.1859' -and
                       $ping['coreAvailable'] -eq 'true' -and
                       $ping.ContainsKey('coreMood'))
                Add-Test 'bridge_ping' $(if($ok){'PASS'}else{'FAIL'}) 'ExternalConnectionModule reached; identity verified' $ping
            } catch {
                Add-Test 'bridge_ping' 'FAIL' $_.Exception.Message $null
            }

            # Group 4: Core delegation - Ping's coreMood must equal live Core GetState
            try {
                $stateRaw = [string](Invoke-Bridge $conn 'VerityBridge_GetState' @())
                $state = Parse-KV $stateRaw
                $ok = ($null -ne $ping -and $state['Mood'] -eq $ping['coreMood'] -and
                       $state['Expression'] -eq $ping['coreExpression'])
                Add-Test 'core_delegation' $(if($ok){'PASS'}else{'FAIL'}) 'Ping read live VerityConversationCore.GetState()' @{ pingMood=$ping['coreMood']; stateMood=$state['Mood'] }
            } catch {
                Add-Test 'core_delegation' 'FAIL' $_.Exception.Message $null
            }

            # Group 5: SendMessage (real production engine call)
            $sent = $null
            try {
                $sendRaw = [string](Invoke-Bridge $conn 'VerityBridge_SendMessage' @('Привет, Верити!'))
                $sent = Parse-KV $sendRaw
                $ok = (-not [string]::IsNullOrWhiteSpace($sent['Reply']) -and
                       -not [string]::IsNullOrWhiteSpace($sent['Mood']) -and
                       -not [string]::IsNullOrWhiteSpace($sent['Expression']))
                Add-Test 'send_message' $(if($ok){'PASS'}else{'FAIL'}) 'SendMessage delegated to VerityConversationCore.SendMessage' $sent
            } catch {
                Add-Test 'send_message' 'FAIL' $_.Exception.Message $null
            }

            # Group 6: GetHistory (ordering and roles)
            try {
                $hist = Parse-History ([string](Invoke-Bridge $conn 'VerityBridge_GetHistory' @()))
                $lastUser = $hist.Count - 2
                $ok = ($hist.Count -ge 2 -and $hist[$lastUser]['role'] -eq 'user' -and
                       $hist[$lastUser]['text'] -eq 'Привет, Верити!' -and
                       $hist[$hist.Count-1]['role'] -eq 'verity')
                Add-Test 'get_history' $(if($ok){'PASS'}else{'FAIL'}) 'history returned with correct roles and ordering' @{ count=$hist.Count; last=$hist }
            } catch {
                Add-Test 'get_history' 'FAIL' $_.Exception.Message $null
            }

            # Group 7: GetState reflects the sent message
            try {
                $st = Parse-KV ([string](Invoke-Bridge $conn 'VerityBridge_GetState' @()))
                $ok = ($st['Mood'] -eq $sent['Mood'] -and $st['Expression'] -eq $sent['Expression'])
                Add-Test 'get_state' $(if($ok){'PASS'}else{'FAIL'}) 'state matches SendMessage result' $st
            } catch {
                Add-Test 'get_state' 'FAIL' $_.Exception.Message $null
            }

            # Group 8: SaySomething
            try {
                $before = (Parse-History ([string](Invoke-Bridge $conn 'VerityBridge_GetHistory' @()))).Count
                $say = Parse-KV ([string](Invoke-Bridge $conn 'VerityBridge_SaySomething' @()))
                $after = (Parse-History ([string](Invoke-Bridge $conn 'VerityBridge_GetHistory' @()))).Count
                $ok = (-not [string]::IsNullOrWhiteSpace($say['Reply']) -and $after -eq ($before + 1))
                Add-Test 'say_something' $(if($ok){'PASS'}else{'FAIL'}) 'SaySomething generated reply and appended one entry' @{ before=$before; after=$after; reply=$say['Reply'] }
            } catch {
                Add-Test 'say_something' 'FAIL' $_.Exception.Message $null
            }

            # Group 9: ResetSession
            try {
                [void](Invoke-Bridge $conn 'VerityBridge_ResetSession' @())
                $after = (Parse-History ([string](Invoke-Bridge $conn 'VerityBridge_GetHistory' @()))).Count
                $st = Parse-KV ([string](Invoke-Bridge $conn 'VerityBridge_GetState' @()))
                $ok = ($after -eq 0 -and $st['Mood'] -eq 'Idle' -and $st['Expression'] -eq 'Idle')
                Add-Test 'reset_session' $(if($ok){'PASS'}else{'FAIL'}) 'reset cleared active session history and state' @{ countAfter=$after; state=$st }
            } catch {
                Add-Test 'reset_session' 'FAIL' $_.Exception.Message $null
            }

            # Group 10: persistence - same connection, new connection, new process
            try {
                $marker = "verity-persist-probe-" + [guid]::NewGuid().ToString('N')
                [void](Invoke-Bridge $conn 'VerityBridge_ResetSession' @())
                [void](Invoke-Bridge $conn 'VerityBridge_SendMessage' @($marker))
                $same = [string](Invoke-Bridge $conn 'VerityBridge_GetHistory' @())

                [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($conn)
                $conn = $null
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
                $childHist = if (Test-Path $childOut) { [System.IO.File]::ReadAllText($childOut,(New-Object System.Text.UTF8Encoding($false))) } else { "" }

                $conn = $connector.Connect('File="' + $TestBase + '";')
                $reconnected = [string](Invoke-Bridge $conn 'VerityBridge_GetHistory' @())
                $ok = ($same.Contains($marker) -and $childHist.Contains($marker) -and $reconnected.Contains($marker))
                Add-Test 'persistence_reconnect' $(if($ok){'PASS'}else{'FAIL'}) 'history survived same connection, new connection and new process' @{
                    sameConnection=$same.Contains($marker); newProcess=$childHist.Contains($marker); newConnection=$reconnected.Contains($marker); marker=$marker
                }
            } catch {
                Add-Test 'persistence_reconnect' 'FAIL' $_.Exception.Message $null
                if ($null -eq $conn) { try { $conn = $connector.Connect('File="' + $TestBase + '";') } catch {} }
            }

            # Group 11: session isolation (current production Core has one global key)
            Add-Test 'session_isolation' 'BLOCKED' 'VerityConversationCore uses a single global CommonSettingsStorage key "VerityConversation"; no per-session namespace exists. Native alternative: session-scoped storage key derived from an authenticated session ID.' @{ storageKey='VerityConversation'; scope='global' }

            # Group 12: error handling / input validation
            try {
                $bad = Parse-KV ([string](Invoke-Bridge $conn 'VerityBridge_SendMessage' @(12345)))
                $blank = Parse-KV ([string](Invoke-Bridge $conn 'VerityBridge_SendMessage' @('   ')))
                $ok = ($bad['Reply'] -eq '' -and $blank['Reply'] -eq '' -and $bad['Mood'] -eq 'Idle')
                Add-Test 'error_handling' $(if($ok){'PASS'}else{'FAIL'}) 'non-string and blank inputs coerced without BSL exception' @{ nonString=$bad; blank=$blank }
            } catch {
                Add-Test 'error_handling' 'FAIL' $_.Exception.Message $null
            }

            # Group 13: Russian and Ukrainian production dialogue
            try {
                [void](Invoke-Bridge $conn 'VerityBridge_ResetSession' @())
                $lines = @('Привет, Верити!','Ты сегодня какая-то подозрительно милая.','А почему?',
                           'Привіт, Вериті!','Я тобі довіряю.','А чому?')
                $results = @()
                $allOk = $true
                foreach ($line in $lines) {
                    $r = Parse-KV ([string](Invoke-Bridge $conn 'VerityBridge_SendMessage' @($line)))
                    $ok = (-not [string]::IsNullOrWhiteSpace($r['Reply']) -and
                           -not [string]::IsNullOrWhiteSpace($r['Mood']) -and
                           -not [string]::IsNullOrWhiteSpace($r['Expression']))
                    if (-not $ok) { $allOk = $false }
                    $results += [pscustomobject]@{ input=$line; reply=$r['Reply']; mood=$r['Mood']; expression=$r['Expression']; ok=$ok }
                }
                Add-Test 'dialogue_ru_uk' $(if($allOk){'PASS'}else{'FAIL'}) 'six consecutive localized messages through production BSL' $results
            } catch {
                Add-Test 'dialogue_ru_uk' 'FAIL' $_.Exception.Message $null
            }
        }
    }

    # GUI chat remains a separate, unchanged category
    Add-Test 'gui_chat_automation' 'BLOCKED' 'UIA/SendInput/clipboard text injection into native 1C form still fails; COM BSL PASS does not prove GUI PASS.' $null
}
catch {
    Add-Test 'harness' 'FAIL' $_.Exception.Message $null
}
finally {
    if ($null -ne $conn) { try { [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($conn) } catch {} }
    if ($null -ne $connector) { try { [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($connector) } catch {} }
    [System.GC]::Collect(); [System.GC]::WaitForPendingFinalizers()
}

$result = [pscustomobject]@{
    timestamp = (Get-Date -Format o)
    platform = '8.3.27.1859'
    testBase = $TestBase
    bridge = 'ExternalConnectionModule -> VerityConversationCore'
    tests = $tests.ToArray()
}
$jsonPath = Join-Path $OutDir 'com_results.json'
[System.IO.File]::WriteAllText($jsonPath, ($result | ConvertTo-Json -Depth 12), (New-Object System.Text.UTF8Encoding($false)))

foreach ($t in $tests) { "$($t.status) $($t.name) | $($t.detail)" }
"json=$jsonPath"
if (@($tests | Where-Object { $_.status -eq 'FAIL' }).Count -gt 0) { exit 1 }
exit 0
