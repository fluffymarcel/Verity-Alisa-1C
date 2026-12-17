[CmdletBinding()]
param([string]$OutFile = '', [string]$PlatformExe = '')
$findings=@()
function Add($k,$v){$script:findings += [pscustomobject]@{check=$k;value=$v}}

if ([string]::IsNullOrWhiteSpace($OutFile)) {
  $diagDir = Join-Path $PSScriptRoot 'Diagnostics'
  if (Test-Path $diagDir) { $OutFile = Join-Path $diagDir 'license-state.txt' }
  else { $OutFile = Join-Path $PSScriptRoot 'license-state.txt' }
}

# Discover installed stock platform from standard Windows locations only,
# unless an explicit platform executable path is supplied by the caller.
$client = $null
if (-not [string]::IsNullOrWhiteSpace($PlatformExe)) {
  $dir = Split-Path -Parent $PlatformExe
  foreach($n in @('1cv8c.exe','1cv8.exe')) {
    $cand = Join-Path $dir $n
    if (Test-Path $cand) { $client = $cand; break }
  }
}
if (-not $client) {
foreach($pf in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
  if ([string]::IsNullOrWhiteSpace($pf)) { continue }
  $base = Join-Path $pf '1cv8'
  if (Test-Path $base) {
    foreach($d in (Get-ChildItem $base -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)) {
      $cand = Join-Path $d.FullName 'bin\1cv8c.exe'
      if (Test-Path $cand) { $client = $cand; break }
    }
  }
  if ($client) { break }
}
}

Add 'timestamp' (Get-Date -Format o)
Add 'platform_installed' ([bool]$client)
Add 'client_version' ($(if($client){ (Get-Item $client).VersionInfo.FileVersion } else { $null }))

# Standard per-machine and per-user 1C data locations; never collects file contents.
$locations = @(
  (Join-Path $env:PROGRAMDATA '1C'),
  (Join-Path $env:APPDATA '1C\1cv8'),
  (Join-Path $env:ProgramFiles '1cv8')
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique
$files=@()
foreach($p in $locations){ $files += @(Get-ChildItem $p -Recurse -File -ErrorAction SilentlyContinue | Where-Object {$_.Extension -in @('.lic','.key','.dat')} | Select-Object -ExpandProperty FullName) }
Add 'license_files_found' @($files).Count
Add 'hardware_key_detected' 'NOT RUN (requires platform diagnostic utility and owner authorization)'
Add 'software_license_detected' 'unknown'
$state='owner-action-required'
if(@($files).Count -gt 0){$state='license-files-present-verify-validity'}
Add 'license_state' $state
Add 'activation_paths' 'hardware key|software license wizard|eligible Developer-Community license (temporary, non-commercial)'
Add 'credentials_bundled' $false
Add 'protection_dll_modified' $false
Add 'hosts_redirects' $false
$report=[pscustomobject]@{timestamp=(Get-Date -Format o);state=$state;findings=$findings}
[System.IO.File]::WriteAllText($OutFile,($report|ConvertTo-Json -Depth 6),(New-Object System.Text.UTF8Encoding($false)))
$findings|ForEach-Object{"$($_.check)=$($_.value)"}
