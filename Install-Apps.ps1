# ==========================================
# PowerShell Configuration - Applications Installer
# https://github.com/waso99/PowerShell-Config
# ==========================================

$ErrorActionPreference = "Stop"

# ------------------------------------------
# Helper Functions
# ------------------------------------------

function Confirm-AppAction {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $false)]
        [string]$Action = "update"
    )

    $Prompt = "Do you want to $Action $($Name)? [Y/N]"
    $Answer = Read-Host -Prompt $Prompt

    return ($Answer -match '^(Y|YES)$')
}

function Update-ProcessPath {
    $MachinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")

    $env:Path = "$MachinePath;$UserPath"
}

function ConvertTo-TomlString {
    param(
        [Parameter(Mandatory)]
        [string]$Value
    )

    $Value = $Value.Replace('\', '\\')
    $Value = $Value.Replace('"', '\"')

    return '"' + $Value + '"'
}

# ------------------------------------------
# 1. Check Winget
# ------------------------------------------

Write-Host "`n==========================================" -ForegroundColor Cyan
Write-Host "       Applications Installation" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "Winget is not available. Install or update Windows App Installer first."
}

# ------------------------------------------
# 2. Applications
# ------------------------------------------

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

Write-Host "`n=== Standard Applications ===" -ForegroundColor Cyan

foreach ($App in $Applications) {

    $Installed = Get-Command $App.Command -ErrorAction SilentlyContinue

    if ($Installed) {
        $Action = "update"
        Write-Host "`n$($App.Name) is already installed." -ForegroundColor Yellow
    }
    else {
        $Action = "install"
        Write-Host "`n$($App.Name) is not installed." -ForegroundColor Yellow
    }

    if (-not (Confirm-AppAction -Name $App.Name -Action $Action)) {
        Write-Host "Skipped $($App.Name)." -ForegroundColor DarkGray
        continue
    }

    Write-Host "`n$Action $($App.Name)..." -ForegroundColor Cyan

    if ($Installed) {
        $WingetOutput = & winget upgrade --id $App.Id --exact --source winget `
            --accept-package-agreements `
            --accept-source-agreements 2>&1 | Out-String
    }
    else {
        $WingetOutput = & winget install --id $App.Id --exact --source winget `
            --accept-package-agreements `
            --accept-source-agreements 2>&1 | Out-String
    }

    $ExitCode = $LASTEXITCODE
    if ($WingetOutput) {
        Write-Host $WingetOutput.TrimEnd()
    }

    # Winget returns a non-zero code when no upgrade is available.
    # Treat its explicit "No available upgrade found" response as a successful check.
    if ($Installed -and $WingetOutput -match 'No available upgrade found|No newer package versions are available') {
        Write-Host "$($App.Name) is already up to date." -ForegroundColor Green
        continue
    }

    if ($ExitCode -ne 0) {
        Write-Warning "$($App.Name) operation failed. Exit code: $ExitCode"
        continue
    }

    Update-ProcessPath

    Write-Host "$($App.Name) operation completed." -ForegroundColor Green
}

# Install/update InalTerm from the portable ZIP release.
# The unsigned Setup.exe is deliberately never downloaded or executed.
Write-Host "`n=== InalTerm (portable ZIP) ===" -ForegroundColor Cyan

$InalTermInstallDirectory = Join-Path $env:LOCALAPPDATA "Programs\InalTerm"
$InalTermExecutable = Join-Path $InalTermInstallDirectory "inalterm.exe"

$InalTermAction = if (Test-Path $InalTermExecutable) { "update" } else { "install" }
$InalTermAnswer = Read-Host "Do you want to $InalTermAction InalTerm portable? [Y/N]"

if ($InalTermAnswer -match '^(Y|YES)$') {

    $ReleaseApi = "https://api.github.com/repos/gelenmedya/inalterm/releases/latest"
    $DownloadDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("InalTerm-" + [guid]::NewGuid().ToString("N"))
    $ExtractDirectory = Join-Path $DownloadDirectory "Extracted"
    $StageDirectory = Join-Path (Split-Path $InalTermInstallDirectory -Parent) ("InalTerm-Stage-" + [guid]::NewGuid().ToString("N"))
    $BackupDirectory = Join-Path (Split-Path $InalTermInstallDirectory -Parent) ("InalTerm-Backup-" + [guid]::NewGuid().ToString("N"))

    try {
        New-Item -ItemType Directory -Path $DownloadDirectory -Force | Out-Null
        New-Item -ItemType Directory -Path $ExtractDirectory -Force | Out-Null

        Write-Host "Checking latest InalTerm release..." -ForegroundColor Gray
        $Release = Invoke-RestMethod -Uri $ReleaseApi -Headers @{ "User-Agent" = "PowerShell-Config" }

        if (-not $Release.tag_name -or -not $Release.assets) {
            throw "GitHub did not return valid release information."
        }

        $Architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()

        switch ($Architecture) {
            "X64" {
                $ZipName = "inalterm-$($Release.tag_name.TrimStart('v'))-x64.zip"
            }
            "Arm64" {
                $ZipName = "inalterm-$($Release.tag_name.TrimStart('v'))-arm64.zip"
            }
            default {
                throw "Unsupported Windows architecture: $Architecture"
            }
        }

        $ZipAsset = $Release.assets | Where-Object { $_.name -eq $ZipName } | Select-Object -First 1

        if (-not $ZipAsset) {
            throw "Portable ZIP asset '$ZipName' was not found in release $($Release.tag_name)."
        }

        if (-not $ZipAsset.digest -or $ZipAsset.digest -notmatch '^sha256:([a-fA-F0-9]{64})$') {
            throw "The release does not provide a valid SHA-256 digest for $ZipName. Download cancelled."
        }

        $ExpectedHash = $Matches[1].ToLowerInvariant()
        $ZipPath = Join-Path $DownloadDirectory $ZipName

        Write-Host "Latest version: $($Release.tag_name)" -ForegroundColor Green
        Write-Host "Downloading portable ZIP: $ZipName" -ForegroundColor Gray
        Invoke-WebRequest -Uri $ZipAsset.browser_download_url -OutFile $ZipPath

        Write-Host "Verifying SHA-256..." -ForegroundColor Gray
        $ActualHash = (Get-FileHash -Path $ZipPath -Algorithm SHA256).Hash.ToLowerInvariant()

        if ($ActualHash -ne $ExpectedHash) {
            throw "SHA-256 verification failed. The downloaded archive will not be extracted or installed."
        }

        Write-Host "SHA-256 verified successfully." -ForegroundColor Green

        Expand-Archive -LiteralPath $ZipPath -DestinationPath $ExtractDirectory -Force

        $ExecutableFile = Get-ChildItem -Path $ExtractDirectory -Filter "inalterm.exe" -File -Recurse |
            Select-Object -First 1

        if (-not $ExecutableFile) {
            throw "inalterm.exe was not found in the portable archive."
        }

        $PortableSource = $ExecutableFile.Directory.FullName
        $RequiredFiles = @("conpty.dll", "OpenConsole.exe")

        foreach ($RequiredFile in $RequiredFiles) {
            if (-not (Test-Path (Join-Path $PortableSource $RequiredFile))) {
                throw "Required portable file '$RequiredFile' is missing. Installation cancelled."
            }
        }

        New-Item -ItemType Directory -Path $StageDirectory -Force | Out-Null
        Copy-Item -Path (Join-Path $PortableSource "*") -Destination $StageDirectory -Recurse -Force

        if (-not (Test-Path (Join-Path $StageDirectory "inalterm.exe"))) {
            throw "Staged InalTerm executable is missing."
        }

        $InstallParent = Split-Path $InalTermInstallDirectory -Parent
        New-Item -ItemType Directory -Path $InstallParent -Force | Out-Null

        # Replace the previous portable copy only after the new archive is verified and staged.
        if (Test-Path $InalTermInstallDirectory) {
            Move-Item -LiteralPath $InalTermInstallDirectory -Destination $BackupDirectory
        }

        try {
            Move-Item -LiteralPath $StageDirectory -Destination $InalTermInstallDirectory

            if (-not (Test-Path $InalTermExecutable)) {
                throw "InalTerm installation verification failed."
            }
        }
        catch {
            if (Test-Path $InalTermInstallDirectory) {
                Remove-Item -LiteralPath $InalTermInstallDirectory -Recurse -Force
            }

            if (Test-Path $BackupDirectory) {
                Move-Item -LiteralPath $BackupDirectory -Destination $InalTermInstallDirectory
            }

            throw
        }

        if (Test-Path $BackupDirectory) {
            Remove-Item -LiteralPath $BackupDirectory -Recurse -Force
        }

        Write-Host "InalTerm $($Release.tag_name) installed successfully." -ForegroundColor Green
        Write-Host "Executable: $InalTermExecutable" -ForegroundColor Gray
        Write-Host "Portable version does not update itself; run this script again to update it." -ForegroundColor Yellow
    }
    catch {
        Write-Warning "InalTerm portable installation failed: $($_.Exception.Message)"
        throw
    }
    finally {
        if (Test-Path $DownloadDirectory) {
            Remove-Item -LiteralPath $DownloadDirectory -Recurse -Force -ErrorAction SilentlyContinue
        }

        if (Test-Path $StageDirectory) {
            Remove-Item -LiteralPath $StageDirectory -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
else {
    Write-Host "Skipped InalTerm installation." -ForegroundColor Yellow
}

# ------------------------------------------
# 4. Antigravity CLI
# ------------------------------------------

Write-Host "`n=== Antigravity CLI ===" -ForegroundColor Cyan

$AgyPath = Join-Path $env:LOCALAPPDATA "agy\bin\agy.exe"

# Detect existing installation
$AgyCommand = Get-Command agy -ErrorAction SilentlyContinue

if ($AgyCommand -and $AgyCommand.Source) {
    $AgyPath = $AgyCommand.Source
}

$AgyInstalled = Test-Path $AgyPath

$AgyAction = if ($AgyInstalled) { "update" } else { "install" }

if (Confirm-AppAction -Name "Antigravity CLI" -Action $AgyAction) {

    try {
        Write-Host "$AgyAction Antigravity CLI..." -ForegroundColor Cyan

        # Official Google installer.
        # Running it again also installs the current release over an existing installation.
        $InstallScript = Invoke-RestMethod `
            -Uri "https://antigravity.google/cli/install.ps1"

        Invoke-Expression $InstallScript

        Update-ProcessPath

        $AgyPath = Join-Path $env:LOCALAPPDATA "agy\bin\agy.exe"

        if (-not (Test-Path $AgyPath)) {
            $AgyCommand = Get-Command agy -ErrorAction SilentlyContinue

            if ($AgyCommand -and $AgyCommand.Source) {
                $AgyPath = $AgyCommand.Source
            }
        }

        if (-not (Test-Path $AgyPath)) {
            throw "Antigravity CLI installation could not be verified."
        }

        Write-Host "Antigravity CLI is ready." -ForegroundColor Green
        Write-Host "Path: $AgyPath" -ForegroundColor Gray
    }
    catch {
        Write-Warning "Antigravity CLI operation failed: $_"
    }

}
else {
    Write-Host "Skipped Antigravity CLI." -ForegroundColor DarkGray
}

# ------------------------------------------
# 5. Update InalTerm settings.toml
# ------------------------------------------

Write-Host "`n=== InalTerm Settings ===" -ForegroundColor Cyan

# Update settings only if Antigravity CLI exists.
if (Test-Path $AgyPath) {

    if (Confirm-AppAction -Name "InalTerm Antigravity shell settings" -Action "update") {

        try {
            $InalTermConfigDirectory = Join-Path $env:APPDATA "inalterm"
            $SettingsFile = Join-Path $InalTermConfigDirectory "settings.toml"

            New-Item -ItemType Directory -Path $InalTermConfigDirectory -Force |
                Out-Null

            # Read existing settings
            if (Test-Path $SettingsFile) {
                $ExistingLines = @(
                    Get-Content -Path $SettingsFile
                )
            }
            else {
                $ExistingLines = @()
            }

            $UpdatedLines = [System.Collections.Generic.List[string]]::new()

            # Set InalTerm's terminal font to the Nerd Font used by Oh My Posh.
            # Remove only an existing top-level font_family setting; preserve all other settings.
            $ExistingLines = @(
                $ExistingLines | Where-Object {
                    $_ -notmatch '^\s*font_family\s*='
                }
            )

            $Index = 0

            while ($Index -lt $ExistingLines.Count) {

                $Line = $ExistingLines[$Index]

                if ($Line -match '^\s*\[\[shells\]\]\s*(#.*)?$') {

                    $ShellBlock = [System.Collections.Generic.List[string]]::new()

                    $ShellBlock.Add($Line)
                    $Index++

                    while (
                        $Index -lt $ExistingLines.Count -and
                        $ExistingLines[$Index] -notmatch '^\s*\['
                    ) {
                        $ShellBlock.Add($ExistingLines[$Index])
                        $Index++
                    }

                    $IsAntigravity = $ShellBlock |
                        Where-Object {
                            $_ -match '^\s*name\s*=\s*["'']Antigravity CLI["'']\s*(#.*)?$'
                        }

                    # Preserve all other shells
                    if (-not $IsAntigravity) {
                        foreach ($ShellLine in $ShellBlock) {
                            $UpdatedLines.Add($ShellLine)
                        }
                    }

                    continue
                }

                $UpdatedLines.Add($Line)
                $Index++
            }

            # Make the requested Nerd Font the default terminal font.
            $UpdatedLines.Insert(0, 'font_family = "MesloLGL Nerd Font Mono"')

            # Check whether the requested font family is installed for this user or system.
            $FontInstalled = $false
            try {
                Add-Type -AssemblyName System.Drawing
                $FontInstalled = [System.Drawing.FontFamily]::Families |
                    Where-Object { $_.Name -eq "MesloLGL Nerd Font Mono" } |
                    Select-Object -First 1
            }
            catch {
                Write-Warning "Could not verify installed fonts: $($_.Exception.Message)"
            }

            if ($FontInstalled) {
                Write-Host "MesloLGL Nerd Font Mono is installed." -ForegroundColor Green
            }
            else {
                Write-Warning "MesloLGL Nerd Font Mono is not detected. InalTerm will use a fallback until this font is installed."
                Write-Host "Install the MesloLGL Nerd Font Mono TTF files, then restart InalTerm." -ForegroundColor Yellow
            }

            # Add the updated Antigravity shell
            $AgyTomlPath = ConvertTo-TomlString $AgyPath
            $HomeTomlPath = ConvertTo-TomlString $HOME

            if (
                $UpdatedLines.Count -gt 0 -and
                $UpdatedLines[$UpdatedLines.Count - 1].Trim() -ne ""
            ) {
                $UpdatedLines.Add("")
            }

            $UpdatedLines.Add("[[shells]]")
            $UpdatedLines.Add('name = "Antigravity CLI"')
            $UpdatedLines.Add("program = $AgyTomlPath")
            $UpdatedLines.Add("args = []")
            $UpdatedLines.Add("cwd = $HomeTomlPath")
            $UpdatedLines.Add('icon = "shell"')

            # Write UTF-8 without BOM
            $Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

            [System.IO.File]::WriteAllText(
                $SettingsFile,
                (($UpdatedLines -join [Environment]::NewLine) + [Environment]::NewLine),
                $Utf8NoBom
            )

            Write-Host "InalTerm settings updated successfully." -ForegroundColor Green
            Write-Host "Settings: $SettingsFile" -ForegroundColor Gray
        }
        catch {
            Write-Warning "Could not update InalTerm settings: $_"
        }

    }
    else {
        Write-Host "Skipped InalTerm settings update." -ForegroundColor DarkGray
    }

}
else {
    Write-Host "Antigravity CLI is not installed. Settings were not changed." -ForegroundColor Yellow
}

# ------------------------------------------
# 6. Broot Information
# ------------------------------------------

Write-Host "`n=== Broot ===" -ForegroundColor Cyan
Write-Host "Broot is provided by the modern-unix-win PowerShell module." -ForegroundColor Gray
Write-Host "No separate installation is required." -ForegroundColor Gray

# ------------------------------------------
# 7. Summary
# ------------------------------------------

Write-Host "`n==========================================" -ForegroundColor Green
Write-Host " Applications Setup Finished!" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green

Write-Host "`nRestart PowerShell if newly installed commands are not available." -ForegroundColor Yellow
