
# Chocolatey profile and tab completion

if ($env:ChocolateyInstall) {
    $ChocolateyProfile = Join-Path $env:ChocolateyInstall 'helpers\chocolateyProfile.psm1'

    if (Test-Path -LiteralPath $ChocolateyProfile) {
        Import-Module $ChocolateyProfile -ErrorAction SilentlyContinue
    }
}
