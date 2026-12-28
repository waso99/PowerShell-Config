
# ==========================================
# PowerShell Configuration
# https://github.com/waso99/PowerShell-Config
# ==========================================

$SettingsPath = Join-Path $PSScriptRoot 'Settings'

$Settings = @(
    'Modules.ps1'
    'PSReadLine.ps1'
    'Aliases.ps1'
    'Chocolatey.ps1'
    'Theme.ps1'
)

foreach ($File in $Settings) {
    $Path = Join-Path $SettingsPath $File

    if (Test-Path $Path) {
        . $Path
    }
}
