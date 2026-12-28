
# ==========================================
# PowerShell Configuration - Modules Installer
# ==========================================

$ErrorActionPreference = "Stop"

$Modules = @(
    "modern-unix-win"
    "Terminal-Icons"
)

Write-Host "`n=== Installing PowerShell Modules ===" -ForegroundColor Cyan

# Ensure NuGet provider is available
if (-not (Get-PackageProvider -Name NuGet -ListAvailable -ErrorAction SilentlyContinue)) {
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force
}

foreach ($Module in $Modules) {

    Write-Host "`nChecking $Module..." -ForegroundColor Cyan

    if (Get-Module -ListAvailable -Name $Module) {
        Write-Host "$Module is already installed." -ForegroundColor Yellow
        continue
    }

    Install-Module -Name $Module -Scope CurrentUser -Force -AllowClobber

    Write-Host "$Module installed successfully." -ForegroundColor Green
}

Write-Host "`nAll PowerShell modules are ready!" -ForegroundColor Green
