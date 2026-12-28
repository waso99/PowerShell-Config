
# ==========================================
# PowerShell Configuration - Main Installer
# https://github.com/waso99/PowerShell-Config
# ==========================================

param(
    [switch]$SkipApps,
    [switch]$SkipModules
)

$ErrorActionPreference = "Stop"

$RepoPath = $PSScriptRoot

# Source files
$ProfileSource = Join-Path $RepoPath "Microsoft.PowerShell_profile.ps1"
$SettingsSource = Join-Path $RepoPath "Settings"
$ThemesSource = Join-Path $RepoPath "Themes"

$AppsInstaller = Join-Path $RepoPath "Install-Apps.ps1"
$ModulesInstaller = Join-Path $RepoPath "Install-Modules.ps1"

# Validate repository files
$RequiredPaths = @(
    $ProfileSource
    $SettingsSource
    $ThemesSource
)

foreach ($Path in $RequiredPaths) {
    if (-not (Test-Path $Path)) {
        throw "Required file or directory not found: $Path"
    }
}

Write-Host "`n==========================================" -ForegroundColor Cyan
Write-Host "     PowerShell Configuration Setup" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

# 1. Install applications
if (-not $SkipApps) {
    if (-not (Test-Path $AppsInstaller)) {
        throw "Install-Apps.ps1 was not found."
    }

    Write-Host "`n=== Step 1: Applications ===" -ForegroundColor Cyan
    & $AppsInstaller
}

# 2. Install PowerShell modules
if (-not $SkipModules) {
    if (-not (Test-Path $ModulesInstaller)) {
        throw "Install-Modules.ps1 was not found."
    }

    Write-Host "`n=== Step 2: PowerShell Modules ===" -ForegroundColor Cyan
    & $ModulesInstaller
}

# 3. Deploy PowerShell profile
Write-Host "`n=== Step 3: Deploying Configuration ===" -ForegroundColor Cyan

$ProfilePath = $PROFILE
$ProfileDirectory = Split-Path $ProfilePath -Parent

New-Item -ItemType Directory -Path $ProfileDirectory -Force | Out-Null

# Create timestamped backup
$BackupRoot = Join-Path $ProfileDirectory "PowerShell-Config-Backup"
$Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$BackupDirectory = Join-Path $BackupRoot $Timestamp

$ExistingSettings = Join-Path $ProfileDirectory "Settings"
$ExistingThemes = Join-Path $ProfileDirectory "Themes"

$HasExistingConfiguration = (
    (Test-Path $ProfilePath) -or
    (Test-Path $ExistingSettings) -or
    (Test-Path $ExistingThemes)
)

if ($HasExistingConfiguration) {

    New-Item -ItemType Directory -Path $BackupDirectory -Force | Out-Null

    if (Test-Path $ProfilePath) {
        Copy-Item $ProfilePath $BackupDirectory -Force
    }

    if (Test-Path $ExistingSettings) {
        Copy-Item $ExistingSettings $BackupDirectory -Recurse -Force
    }

    if (Test-Path $ExistingThemes) {
        Copy-Item $ExistingThemes $BackupDirectory -Recurse -Force
    }

    Write-Host "Previous configuration backed up to:" -ForegroundColor Yellow
    Write-Host $BackupDirectory -ForegroundColor Gray
}

# Replace old configuration folders
if (Test-Path $ExistingSettings) {
    Remove-Item $ExistingSettings -Recurse -Force
}

if (Test-Path $ExistingThemes) {
    Remove-Item $ExistingThemes -Recurse -Force
}

# Deploy profile
Copy-Item $ProfileSource $ProfilePath -Force
Copy-Item $SettingsSource $ProfileDirectory -Recurse -Force
Copy-Item $ThemesSource $ProfileDirectory -Recurse -Force

Write-Host "`n==========================================" -ForegroundColor Green
Write-Host " PowerShell Configuration Installed!" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green

Write-Host "`nProfile: $ProfilePath" -ForegroundColor Gray
Write-Host "Settings: $ExistingSettings" -ForegroundColor Gray
Write-Host "Themes: $ExistingThemes" -ForegroundColor Gray

Write-Host "`nRestart PowerShell to apply all changes." -ForegroundColor Yellow
