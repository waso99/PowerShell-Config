
# Import installed modules

$Modules = @(
    "modern-unix-win"
    "Terminal-Icons"
)

foreach ($Module in $Modules) {
    if (Get-Module -ListAvailable -Name $Module) {
        Import-Module $Module -ErrorAction SilentlyContinue
    }
}
