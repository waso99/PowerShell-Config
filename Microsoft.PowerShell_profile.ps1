# Import modules
Import-Module modern-unix-win -ErrorAction SilentlyContinue
Import-Module -Name Terminal-Icons -ErrorAction SilentlyContinue

# PSReadLine settings (only apply when the module is available)
Import-Module PSReadLine -ErrorAction SilentlyContinue
if (Get-Module -Name PSReadLine) {
    Set-PSReadLineOption -EditMode Windows -ErrorAction SilentlyContinue
    Set-PSReadLineOption -PredictionSource History -ErrorAction SilentlyContinue
    Set-PSReadLineOption -PredictionViewStyle ListView -ErrorAction SilentlyContinue
}

# oh-my-posh prompt
try {
    oh-my-posh init pwsh --config 'C:\Users\waso9\AppData\Local\Programs\oh-my-posh\themes\quick-term.omp.json' |
        Invoke-Expression
}
catch {
    # Keep PowerShell startup usable if oh-my-posh fails to initialize.
}

# Aliases
Set-Alias -Name ll -Value Get-ChildItem
Set-Alias -Name lt -Value broot
Set-Alias -Name c -Value cls

# Import the Chocolatey Profile that enables tab completion for choco.
# See https://ch0.co/tab-completion for details.
$ChocolateyProfile = "$env:ChocolateyInstall\helpers\chocolateyProfile.psm1"
if (Test-Path -LiteralPath $ChocolateyProfile) {
    Import-Module -Name $ChocolateyProfile -ErrorAction SilentlyContinue
}

# >>> inalterm Gruvbox PowerShell setup >>>
# eza: colourful file listings with Nerd Font icons
# Remove PowerShell's built-in ls alias so the eza function takes precedence.
Remove-Item Alias:ls -ErrorAction SilentlyContinue
if (Get-Command eza -ErrorAction SilentlyContinue) {
    function ls  { eza --color=always --icons=always --group-directories-first @args }
    function ll  { eza --long --header --git --color=always --icons=always --group-directories-first @args }
    function la  { eza --all --long --header --git --color=always --icons=always --group-directories-first @args }
    function lt  { eza --tree --level=2 --color=always --icons=always --group-directories-first @args }
    function lta { eza --tree --level=3 --all --color=always --icons=always --group-directories-first @args }
}

# Gruvbox-inspired PowerShell syntax colours
$PSStyle.OutputRendering = 'Ansi'
$PSStyle.Formatting.TableHeader = "$($PSStyle.Foreground.BrightYellow)$($PSStyle.Bold)"
$PSStyle.FileInfo.Directory = "$($PSStyle.Foreground.BrightBlue)"
$PSStyle.FileInfo.SymbolicLink = "$($PSStyle.Foreground.BrightCyan)"
$PSStyle.FileInfo.Executable = "$($PSStyle.Foreground.BrightGreen)"
$PSStyle.FileInfo.Extension['.ps1'] = "$($PSStyle.Foreground.BrightYellow)"
$PSStyle.FileInfo.Extension['.json'] = "$($PSStyle.Foreground.BrightMagenta)"
$PSStyle.FileInfo.Extension['.md'] = "$($PSStyle.Foreground.BrightCyan)"

# Oh My Posh prompt
if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    $ompConfig = Join-Path $HOME '.config\ohmyposh\gruvbox.omp.json'
    if (Test-Path $ompConfig) {
        oh-my-posh init pwsh --config $ompConfig | Invoke-Expression
    }
}
# <<< inalterm Gruvbox PowerShell setup <<<


# Modern Unix Tools
if (Get-Module -ListAvailable -Name modern-unix-win) {
    Import-Module modern-unix-win
}

