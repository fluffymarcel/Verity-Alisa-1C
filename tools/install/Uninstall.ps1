[CmdletBinding()]
param(
  [string]$InstallDir = "$env:LOCALAPPDATA\VERITY ALISA AI",
  [string]$InfobaseDir = "$env:LOCALAPPDATA\VERITY ALISA AI\Infobase",
  [switch]$ConfirmRemoveInfobase
)
$ErrorActionPreference='Stop'
$lnk="$env:USERPROFILE\Desktop\VERITY ALISA AI.lnk"
if(Test-Path $lnk){
  $shell=New-Object -ComObject WScript.Shell
  $sc=$shell.CreateShortcut($lnk)
  if($sc.TargetPath -like '*1cv8c.exe*' -and $sc.Arguments -like "*$InfobaseDir*"){
    [System.IO.File]::Delete($lnk)
    Write-Host "Removed VERITY shortcut: $lnk"
  } else {
    Write-Host "Shortcut does not reference this installation; left untouched: $lnk"
  }
}
if(Test-Path $InfobaseDir){
  if($ConfirmRemoveInfobase){
    $dest="$InfobaseDir.removed-$(Get-Date -Format yyyyMMdd_HHmmss)"
    [System.IO.Directory]::Move($InfobaseDir,$dest)
    Write-Host "Infobase moved to $dest (recoverable). Permanent deletion was not performed."
  } else {
    $dest="$env:LOCALAPPDATA\VERITY-ALISA-AI-Infobase-preserved-$(Get-Date -Format yyyyMMdd_HHmmss)"
    [System.IO.Directory]::Move($InfobaseDir,$dest)
    Write-Host "User infobase preserved at $dest"
  }
}
if(Test-Path $InstallDir){
  [System.IO.Directory]::Delete($InstallDir,$true)
  Write-Host "Removed VERITY application files: $InstallDir"
}
Write-Host 'Shared 1C platform files, other installations and license state were not modified.'
