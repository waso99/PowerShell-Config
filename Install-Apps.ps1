
# ==========================================
# PowerShell Configuration - Applications Installer
# https://github.com/waso99/PowerShell-Config
# ==========================================

$ErrorActionPreference = "Stop"

# Refresh PATH after installing applications
function Update-ProcessPath {
    $MachinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$MachinePath;$UserPath"
}

# Check Winget
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "Winget is not available. Install or update App Installer first."
}

# Applications installed through Winget
$Applications = @(
    @{
        Name    = "Git"
        Id      = "Git.Git"
        Command = "git"
    }
    @{
        Name    = "Oh My Posh"
        Id      = "JanDeDobbeleer.OhMyPosh"
        Command = "oh-my-posh"
    }
    @{
        Name    = "eza"
        Id      = "eza-community.eza"
        Command = "eza"
    }
)

Write-Host "`n=== Installing Applications ===" -ForegroundColor Cyan

foreach ($App in $Applications) {

    Write-Host "`nChecking $($App.Name)..." -ForegroundColor Cyan

    if (Get-Command $App.Command -ErrorAction SilentlyContinue) {
        Write-Host "$($App.Name) is already installed." -ForegroundColor Yellow
        continue
    }

    Write-Host "Installing $($App.Name)..." -ForegroundColor Gray

    winget install --id $App.Id --exact --source winget `
        --accept-package-agreements `
        --accept-source-agreements `
        --silent

    if ($LASTEXITCODE -ne 0) {
        throw "Failed to install $($App.Name). Winget exit code: $LASTEXITCODE"
    }

    Update-ProcessPath

    if (Get-Command $App.Command -ErrorAction SilentlyContinue) {
        Write-Host "$($App.Name) installed successfully." -ForegroundColor Green
    }
    else {
        Write-Warning "$($App.Name) was installed, but its command is not yet available. Restart PowerShell if necessary."
    }
}

# Broot is provided by the modern-unix-win PowerShell module.
Write-Host "`nBroot is provided by modern-unix-win." -ForegroundColor Gray

# Clone InalTerm source code only.
# This script deliberately does NOT download or execute InalTerm release binaries.
Write-Host "`n=== InalTerm (source code only) ===" -ForegroundColor Cyan
Write-Warning "InalTerm's Windows installer was blocked by Microsoft Defender as a severe Trojan threat. Do not restore, exclude, or run that installer unless its safety has been independently verified."

$InalTermDirectory = Join-Path $HOME "source\inalterm"

if (Test-Path $InalTermDirectory) {
    Write-Host "InalTerm source directory already exists: $InalTermDirectory" -ForegroundColor Yellow
}
else {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        throw "Git is required to clone InalTerm. Restart PowerShell and run this script again."
    }

    $ParentDirectory = Split-Path $InalTermDirectory -Parent
    New-Item -ItemType Directory -Path $ParentDirectory -Force | Out-Null

    git clone https://github.com/gelenmedya/inalterm.git $InalTermDirectory

    if ($LASTEXITCODE -ne 0) {
        throw "Failed to clone InalTerm."
    }

    Write-Host "InalTerm source code cloned successfully. No executable was installed or run." -ForegroundColor Green
    Write-Host "Location: $InalTermDirectory" -ForegroundColor Gray
}

Write-Host "`nApplication setup completed!" -ForegroundColor Green
