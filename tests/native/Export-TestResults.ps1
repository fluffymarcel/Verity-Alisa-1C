[CmdletBinding()]
param([string]$ResultsPath = "D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage042\results.txt")
$lines = Get-Content $ResultsPath -Encoding UTF8
$tests = @()
foreach ($l in $lines) {
  $p = $l -split '\|',3
  if ($p.Count -eq 3) { $tests += [pscustomobject]@{ name=$p[0].Trim(); status=$p[1].Trim(); detail=$p[2].Trim() } }
}
$obj = [pscustomobject]@{
  timestamp = (Get-Date -Format o)
  platform = '1C:Enterprise 8.3.27.1859'
  executable = 'D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe'
  infobase = 'D:\1C-Infobases\VERITY-ALISA-LOADTEST-003'
  tests = $tests
  failed = @($tests | Where-Object { $_.status -ne 'PASS' }).Count
}
$dir = Split-Path $ResultsPath
$obj | ConvertTo-Json -Depth 5 | Set-Content -Path (Join-Path $dir 'results.json') -Encoding UTF8
$obj.tests | ForEach-Object { "$($_.status) $($_.name)" }
"FAILED=$($obj.failed)"
if ($obj.failed -gt 0) { exit 1 }
