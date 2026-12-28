
# Custom aliases

Set-Alias -Name c -Value Clear-Host -Force

# eza integration
if (Get-Command eza -ErrorAction SilentlyContinue) {

    Remove-Item Alias:ls -ErrorAction SilentlyContinue
    Remove-Item Alias:ll -ErrorAction SilentlyContinue
    Remove-Item Alias:lt -ErrorAction SilentlyContinue

    function ls {
        eza --color=always --icons=always --group-directories-first @args
    }

    function ll {
        eza --long --header --git --color=always --icons=always --group-directories-first @args
    }

    function la {
        eza --all --long --header --git --color=always --icons=always --group-directories-first @args
    }

    function lt {
        eza --tree --level=2 --color=always --icons=always --group-directories-first @args
    }

    function lta {
        eza --tree --level=3 --all --color=always --icons=always --group-directories-first @args
    }
}
else {
    Set-Alias -Name ll -Value Get-ChildItem -Force
}

# broot
if (Get-Command broot -ErrorAction SilentlyContinue) {
    Set-Alias -Name br -Value broot -Force
}
