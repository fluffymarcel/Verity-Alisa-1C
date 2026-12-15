[CmdletBinding()]
param([string]$OutFile = "$PSScriptRoot\license-state.txt")
$findings=@()
function Add($k,$v){$script:findings += [pscustomobject]@{check=$k;value=$v}}
Add 'timestamp' (Get-Date -Format o)
Add 'platform_installed' (Test-Path 'D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe')
Add 'client_version' ((Get-Item 'D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8c.exe' -ErrorAction SilentlyContinue).VersionInfo.FileVersion)
$locations=@('C:\ProgramData\1C','C:\Users\roman\AppData\Roaming\1C\1cv8','C:\Program Files\1cv8')
$files=@()
foreach($p in $locations){if(Test-Path $p){$files += @(Get-ChildItem $p -Recurse -File -ErrorAction SilentlyContinue | Where-Object {$_.Extension -in @('.lic','.key','.dat')} | Select-Object -ExpandProperty FullName)}}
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
