$Modules = @(
    "modern-unix-win"
    "Terminal-Icons"
)

foreach ($Module in $Modules) {
    Write-Host "Checking $Module..." -ForegroundColor Cyan

    if (-not (Get-Module -ListAvailable -Name $Module)) {
        Install-Module $Module -Scope CurrentUser -Force -AllowClobber
        Write-Host "$Module installed." -ForegroundColor Green
    }
    else {
        Write-Host "$Module already installed." -ForegroundColor Yellow
    }
}
