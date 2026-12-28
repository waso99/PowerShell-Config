# Gruvbox-inspired PowerShell theme

if ($PSStyle) {
    $PSStyle.OutputRendering = 'Ansi'

    $PSStyle.Formatting.TableHeader = "$($PSStyle.Foreground.BrightYellow)$($PSStyle.Bold)"
    $PSStyle.FileInfo.Directory = "$($PSStyle.Foreground.BrightBlue)"
    $PSStyle.FileInfo.SymbolicLink = "$($PSStyle.Foreground.BrightCyan)"
    $PSStyle.FileInfo.Executable = "$($PSStyle.Foreground.BrightGreen)"

    $PSStyle.FileInfo.Extension['.ps1'] = "$($PSStyle.Foreground.BrightYellow)"
    $PSStyle.FileInfo.Extension['.json'] = "$($PSStyle.Foreground.BrightMagenta)"
    $PSStyle.FileInfo.Extension['.md'] = "$($PSStyle.Foreground.BrightCyan)"
}

# Oh My Posh
if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {

    $ThemePath = Join-Path (Split-Path $PSScriptRoot -Parent) 'Themes\gruvbox.omp.json'

    if (Test-Path $ThemePath) {
        oh-my-posh init pwsh --config $ThemePath | Invoke-Expression
    }
}