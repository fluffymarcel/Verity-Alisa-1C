[CmdletBinding()]
param(
    [string]$Root = "D:\Windows-Lib\1C\Verity_alisa",
    [string]$OutDir = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage0452"
)

[System.IO.Directory]::CreateDirectory($OutDir) | Out-Null
$ps = "powershell.exe"
function Run-Script([string]$File, [string[]]$Extra) {
    $argsList = @("-NoProfile","-ExecutionPolicy","Bypass","-File",(Join-Path $Root $File)) + $Extra
    $out = & $ps @argsList 2>&1
    $code = $LASTEXITCODE
    return [pscustomobject]@{ output=[string[]]$out; exit=$code }
}

$bsl = Run-Script 'tests\native\Verify-BslCore.ps1' @()
$native = Run-Script 'tests\native\Verify-VerityNative.ps1' @("-OutDir",$OutDir)
$com = Run-Script 'tests\native\Invoke-VerityComTests.ps1' @("-OutDir",$OutDir)
$export = Run-Script 'tests\native\Export-TestResults.ps1' @("-ResultsPath",(Join-Path $OutDir 'results.txt'))

$bslData = Get-Content (Join-Path $Root 'reports\runtime-verification\stage044\bsl_core_results.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$bslTests = if ($bslData -is [array]) { $bslData } else { $bslData.tests }
$comJson = Get-Content (Join-Path $OutDir 'com_results.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$nativeTests = @()
foreach ($line in (Get-Content (Join-Path $OutDir 'results.txt') -Encoding UTF8)) {
    $p = $line -split '\|',3
    if ($p.Count -eq 3) { $nativeTests += [pscustomobject]@{ name=$p[0].Trim(); status=$p[1].Trim(); detail=$p[2].Trim() } }
}

$all = @()
$all += $bslTests | ForEach-Object { [pscustomobject]@{ group='bsl_core'; name=$_.name; status=$_.status; detail=$_.detail } }
$all += $nativeTests | ForEach-Object { [pscustomobject]@{ group='native_gui'; name=$_.name; status=$_.status; detail=$_.detail } }
$all += $comJson.tests | ForEach-Object { [pscustomobject]@{ group='com_bridge'; name=$_.name; status=$_.status; detail=$_.detail } }
$summary = [pscustomobject]@{
    PASS = @($all | Where-Object { $_.status -eq 'PASS' }).Count
    FAIL = @($all | Where-Object { $_.status -eq 'FAIL' }).Count
    BLOCKED = @($all | Where-Object { $_.status -eq 'BLOCKED' }).Count
}
$agg = [pscustomobject]@{
    timestamp=(Get-Date -Format o); platform='8.3.27.1859'; summary=$summary; groups=@('bsl_core','native_gui','com_bridge')
    scriptExit=@{ bsl_core=$bsl.exit; native_gui=$native.exit; com_bridge=$com.exit; exporter=$export.exit }
    tests=$all
}
$path = Join-Path $OutDir 'aggregate_results.json'
[System.IO.File]::WriteAllText($path,($agg | ConvertTo-Json -Depth 10),(New-Object System.Text.UTF8Encoding($false)))
$summary | Format-List | Out-String
"aggregate=$path"
$all | Where-Object { $_.status -ne 'PASS' } | ForEach-Object { "$($_.status) [$($_.group)] $($_.name) | $($_.detail)" }
if ($summary.FAIL -gt 0) { exit 1 }
exit 0
