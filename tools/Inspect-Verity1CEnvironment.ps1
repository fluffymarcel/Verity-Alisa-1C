[CmdletBinding()]
param(
    [string]$ProjectRoot = (Get-Location).Path,
    [string]$InstallRoot = (Join-Path (Get-Location).Path 'install')
)

$ErrorActionPreference = 'SilentlyContinue'

function Write-Section {
    param([string]$Title)
    Write-Host ''
    Write-Host ('=' * 78) -ForegroundColor DarkGray
    Write-Host $Title -ForegroundColor Cyan
    Write-Host ('=' * 78) -ForegroundColor DarkGray
}

function Get-SafeFileInfo {
    param([System.IO.FileInfo]$File)
    $version = $null
    $signature = $null
    try {
        $version = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($File.FullName)
    } catch {}
    try {
        $signature = Get-AuthenticodeSignature -LiteralPath $File.FullName
    } catch {}

    [pscustomobject]@{
        Name           = $File.Name
        FullName       = $File.FullName
        Length         = $File.Length
        LastWriteTime  = $File.LastWriteTime
        FileVersion    = if ($version) { $version.FileVersion } else { $null }
        ProductVersion = if ($version) { $version.ProductVersion } else { $null }
        Signature      = if ($signature) { [string]$signature.Status } else { 'Not checked' }
        Signer         = if ($signature -and $signature.SignerCertificate) { $signature.SignerCertificate.Subject } else { $null }
    }
}

Write-Host 'VERITY ALISA AI - read-only 1C environment inventory' -ForegroundColor Green
Write-Host "Project root: $ProjectRoot"
Write-Host "Install root: $InstallRoot"
Write-Host 'This script does not install, execute, move, modify, or delete anything.' -ForegroundColor Yellow

Write-Section '1. Known 1C / EDT directories'
$knownDirs = @(
    $InstallRoot,
    (Join-Path $InstallRoot '8.3.27.1859'),
    'C:\Program Files\1cv8',
    'C:\Program Files (x86)\1cv8',
    'C:\Program Files\1C',
    'C:\Program Files (x86)\1C',
    (Join-Path $env:LOCALAPPDATA 'Programs\1C'),
    (Join-Path $env:LOCALAPPDATA 'Programs\1cv8')
) | Select-Object -Unique

foreach ($dir in $knownDirs) {
    if (Test-Path -LiteralPath $dir -PathType Container) {
        $item = Get-Item -LiteralPath $dir
        Write-Host ("FOUND  {0}" -f $item.FullName) -ForegroundColor Green
    } else {
        Write-Host ("MISSING {0}" -f $dir) -ForegroundColor DarkGray
    }
}

Write-Section '2. Relevant executable and installer files (scoped paths only)'
$files = @()
foreach ($dir in $knownDirs) {
    if (Test-Path -LiteralPath $dir -PathType Container) {
        # Depth is intentionally limited. No whole-disk or profile-wide search.
        $files += Get-ChildItem -LiteralPath $dir -File -Recurse -Depth 5 -Force
    }
}

$matches = $files | Where-Object {
    $_.Name -match '^(1cv8\.exe|1cv8c\.exe|1cv8s\.exe|1cestart\.exe|1CE\.exe|1CECmd\.exe|eclipse\.exe|setup\.exe)$' -or
    $_.Name -match '(?i)(1c|edt|enterprise|setup)' -and $_.Extension -in '.exe','.msi','.msp','.cab','.zip','.7z','.rar' -or
    $_.Extension -in '.msi','.msp','.cab'
} | Sort-Object FullName -Unique

if ($matches) {
    $matches | ForEach-Object { Get-SafeFileInfo -File $_ } | Format-List
} else {
    Write-Host 'No matching files found in the scoped locations.' -ForegroundColor Yellow
}

Write-Section '3. Relevant installed-software registration entries'
$uninstallRoots = @(
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$apps = foreach ($key in $uninstallRoots) {
    Get-ItemProperty -Path $key | Where-Object {
        $_.DisplayName -match '(?i)(1C|1С|Enterprise Development Tools|\bEDT\b|Підприємство)'
    } | Select-Object DisplayName, DisplayVersion, Publisher, InstallLocation
}
if ($apps) {
    $apps | Sort-Object DisplayName,DisplayVersion -Unique | Format-List
} else {
    Write-Host 'No matching uninstall registration entries found in the inspected registry locations.' -ForegroundColor Yellow
}

Write-Section '4. Existing project and Git state (read-only)'
if (Test-Path -LiteralPath $ProjectRoot -PathType Container) {
    Write-Host "Project exists: $ProjectRoot" -ForegroundColor Green
    if (Get-Command git -ErrorAction SilentlyContinue) {
        git -C $ProjectRoot branch --show-current
        git -C $ProjectRoot log -1 --format='Latest commit: %h %s'
        git -C $ProjectRoot status --short
    } else {
        Write-Host 'Git command not found in PATH.' -ForegroundColor Yellow
    }
} else {
    Write-Host "Project root not found: $ProjectRoot" -ForegroundColor Red
}

Write-Section 'Finished'
Write-Host 'Inventory only. No files, registry entries, installations, licenses, or infobases were changed.' -ForegroundColor Green
