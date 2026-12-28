
# ==========================================
# PowerShell Configuration - Module Installer
# ==========================================

$ErrorActionPreference = "Stop"

$Modules = @(
    "modern-unix-win"
    "Terminal-Icons"
)

# Ensure NuGet provider is available
if (-not (Get-PackageProvider -Name NuGet -ListAvailable -ErrorAction SilentlyContinue)) {
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force
}

# Ensure PSGallery is trusted
if ((Get-PSRepository -Name PSGallery).InstallationPolicy -ne "Trusted") {
    Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
}

foreach ($Module in $Modules) {
    Write-Host "`nChecking $Module..." -ForegroundColor Cyan

    if (-not (Get-Module -ListAvailable -Name $Module)) {
        Install-Module -Name $Module -Scope CurrentUser -Force -AllowClobber
        Write-Host "$Module installed successfully." -ForegroundColor Green
    }
    else {
        Write-Host "$Module already installed." -ForegroundColor Yellow
    }
}

Write-Host "`nAll modules are ready!" -ForegroundColor Green
