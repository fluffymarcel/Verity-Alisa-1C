[CmdletBinding()]
param(
  [string]$InstallDir = "$env:LOCALAPPDATA\VERITY ALISA AI",
  [string]$InfobaseDir = "$env:LOCALAPPDATA\VERITY ALISA AI\Infobase",
  [string]$ShortcutPath = "$env:USERPROFILE\Desktop\VERITY ALISA AI.lnk",
  [string]$PreservedRoot = "$env:LOCALAPPDATA",
  [switch]$ConfirmRemoveInfobase
)
$ErrorActionPreference='Stop'
$lnk=$ShortcutPath
if(Test-Path $lnk){
  $shell=New-Object -ComObject WScript.Shell
  $sc=$shell.CreateShortcut($lnk)
  $target = if($sc.TargetPath){ [string]$sc.TargetPath } else { '' }
  $arguments = if($sc.Arguments){ [string]$sc.Arguments } else { '' }
  if($target -match '(?i)1cv8c?\.exe$' -and $arguments -like "*$InfobaseDir*"){
    [System.IO.File]::Delete($lnk)
    Write-Host "Removed VERITY shortcut: $lnk"
  } else {
    Write-Host "Shortcut does not reference this installation; left untouched: $lnk"
  }
}
if(Test-Path $InfobaseDir){
  $destRoot = $PreservedRoot
  [System.IO.Directory]::CreateDirectory($destRoot) | Out-Null
  if($ConfirmRemoveInfobase){
    $dest="$InfobaseDir.removed-$(Get-Date -Format yyyyMMdd_HHmmss)"
    [System.IO.Directory]::Move($InfobaseDir,$dest)
    Write-Host "Infobase moved to $dest (recoverable). Permanent deletion was not performed."
  } else {
    $dest="$destRoot\VERITY-ALISA-AI-Infobase-preserved-$(Get-Date -Format yyyyMMdd_HHmmss)"
    [System.IO.Directory]::Move($InfobaseDir,$dest)
    Write-Host "User infobase preserved at $dest"
  }
}
if(Test-Path $InstallDir){
  $owned = (Test-Path (Join-Path $InstallDir 'src\1c\Configuration.xml')) -or (Test-Path (Join-Path $InstallDir 'install-report.txt'))
  if($owned){
    [System.IO.Directory]::Delete($InstallDir,$true)
    Write-Host "Removed VERITY application files: $InstallDir"
  } else {
    Write-Host "Directory does not look like a VERITY installation; left untouched: $InstallDir"
  }
}
if(Test-Path "$InstallDir.previous"){ Write-Host "Preserved previous installation backup: $InstallDir.previous" }
Write-Host 'Shared 1C platform files, other installations and license state were not modified.'
