<#
.SYNOPSIS
    VERITY ALISA AI - Safe 1C Infobase Synchronization Script
.DESCRIPTION
    Validates platform version 8.3.27.1859, checks paths, creates backups of the target file-mode infobase (.1CD),
    and performs non-destructive configuration load (/LoadConfigFromFiles) and database updates (/UpdateDBCfg).
.PARAMETER InfobasePath
    Path to the file-mode 1C infobase directory. Supply a local test base explicitly; no default is bundled.
.PARAMETER SourcePath
    Path to the native 1C configuration source tree (default: src/1c).
.PARAMETER Action
    Action to perform: Validate, Backup, LoadConfig, UpdateDB, or FullSync.
#>

[CmdletBinding()]
Param(
    [Parameter(Mandatory=$false)]
    [string]$InfobasePath = "",

    [Parameter(Mandatory=$false)]
    [string]$SourcePath = "src/1c",

    [Parameter(Mandatory=$false)]
    [string]$DesignerPath = "",

    [Parameter(Mandatory=$false)]
    [ValidateSet("Validate", "Backup", "LoadConfig", "UpdateDB", "FullSync")]
    [string]$Action = "Validate"
)

if ([string]::IsNullOrWhiteSpace($InfobasePath)) {
    Write-Error "Supply -InfobasePath for a local test infobase. No default is bundled."
    exit 1
}
if ([string]::IsNullOrWhiteSpace($DesignerPath)) {
    $found = Get-Command 1cv8.exe -ErrorAction SilentlyContinue
    if ($found) { $DesignerPath = $found.Source }
}
$ExpectedVersion = "8.3.27.1859"

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host " VERITY ALISA AI - Safe 1C Infobase Synchronization Tool    " -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan

# 1. Path & Baseline Validation
Write-Host "[1/5] Validating environment paths and baseline..." -ForegroundColor Yellow

if (-not (Test-Path $DesignerPath)) {
    Write-Error "Designer executable not found at: $DesignerPath"
    exit 1
}

$ActualVersion = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($DesignerPath).FileVersion
if ($ActualVersion -ne $ExpectedVersion) {
    Write-Error "Platform version mismatch! Expected: $ExpectedVersion, Found: $ActualVersion"
    exit 1
}
Write-Host "  -> Platform version verified: $ActualVersion" -ForegroundColor Green

if (-not (Test-Path $InfobasePath)) {
    Write-Error "Infobase directory not found at: $InfobasePath"
    exit 1
}
Write-Host "  -> Infobase directory verified: $InfobasePath" -ForegroundColor Green

if (-not (Test-Path $SourcePath)) {
    Write-Error "Source configuration path not found at: $SourcePath"
    exit 1
}
Write-Host "  -> Source configuration verified: $SourcePath" -ForegroundColor Green

if ($Action -eq "Validate") {
    Write-Host "`nValidation complete. Environment is ready." -ForegroundColor Green
    exit 0
}

# 2. Backup / Snapshot Creation
Write-Host "[2/5] Creating safe snapshot/backup of target infobase..." -ForegroundColor Yellow
$BackupDir = Join-Path $InfobasePath "backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

Get-ChildItem -Path $InfobasePath -Filter "*.1CD" | ForEach-Object {
    Copy-Item $_.FullName -Destination $BackupDir -Force
    Write-Host "  -> Backed up: $($_.Name) -> $BackupDir" -ForegroundColor DarkGreen
}

if ($Action -eq "Backup") {
    Write-Host "`nBackup complete." -ForegroundColor Green
    exit 0
}

# 3. Load Configuration from XML Files (/LoadConfigFromFiles)
Write-Host "[3/5] Loading configuration from XML source tree..." -ForegroundColor Yellow
$LogLoad = Join-Path $InfobasePath "load_config.log"
$LoadArgs = @(
    "DESIGNER",
    "/F", "`"$InfobasePath`"",
    "/LoadConfigFromFiles", "`"$SourcePath`"",
    "/Out", "`"$LogLoad`""
)

Write-Host "  Executing: $DesignerPath $($LoadArgs -join ' ')" -ForegroundColor DarkGray
$Process = Start-Process -FilePath $DesignerPath -ArgumentList $LoadArgs -Wait -NoNewWindow -PassThru

if ($Process.ExitCode -ne 0) {
    Write-Error "Configuration load failed with exit code $($Process.ExitCode). Check log: $LogLoad"
    exit $Process.ExitCode
}
Write-Host "  -> Configuration successfully loaded into infobase." -ForegroundColor Green

if ($Action -eq "LoadConfig") {
    exit 0
}

# 4. Update Database Configuration Structure (/UpdateDBCfg)
Write-Host "[4/5] Updating database configuration structure..." -ForegroundColor Yellow
$LogUpdate = Join-Path $InfobasePath "update_db.log"
$UpdateArgs = @(
    "DESIGNER",
    "/F", "`"$InfobasePath`"",
    "/UpdateDBCfg",
    "/Out", "`"$LogUpdate`""
)

Write-Host "  Executing: $DesignerPath $($UpdateArgs -join ' ')" -ForegroundColor DarkGray
$Process = Start-Process -FilePath $DesignerPath -ArgumentList $UpdateArgs -Wait -NoNewWindow -PassThru

if ($Process.ExitCode -ne 0) {
    Write-Error "Database configuration update failed with exit code $($Process.ExitCode). Check log: $LogUpdate"
    exit $Process.ExitCode
}
Write-Host "  -> Database configuration successfully updated." -ForegroundColor Green

if ($Action -eq "UpdateDB" -or $Action -eq "FullSync") {
    Write-Host "[5/5] Full synchronization complete successfully!" -ForegroundColor Cyan
    exit 0
}
