# ==========================================
# PowerShell Configuration - Applications Installer
# https://github.com/waso99/PowerShell-Config
# ==========================================

$ErrorActionPreference = "Stop"

# Refresh PATH after installing applications
function Update-ProcessPath {
    $MachinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$MachinePath;$UserPath"
}

# Check Winget
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "Winget is not available. Install or update App Installer first."
}

# Applications installed through Winget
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

Write-Host "`n=== Installing Applications ===" -ForegroundColor Cyan

foreach ($App in $Applications) {

    Write-Host "`nChecking $($App.Name)..." -ForegroundColor Cyan

    if (Get-Command $App.Command -ErrorAction SilentlyContinue) {
        Write-Host "$($App.Name) is already installed." -ForegroundColor Yellow
        continue
    }

    Write-Host "Installing $($App.Name)..." -ForegroundColor Gray

    winget install --id $App.Id --exact --source winget `
        --accept-package-agreements `
        --accept-source-agreements `
        --silent

    if ($LASTEXITCODE -ne 0) {
        throw "Failed to install $($App.Name). Winget exit code: $LASTEXITCODE"
    }

    Update-ProcessPath

    if (Get-Command $App.Command -ErrorAction SilentlyContinue) {
        Write-Host "$($App.Name) installed successfully." -ForegroundColor Green
    }
    else {
        Write-Warning "$($App.Name) was installed, but its command is not yet available. Restart PowerShell if necessary."
    }
}

# Broot is provided by the modern-unix-win PowerShell module.
Write-Host "`nBroot is provided by modern-unix-win." -ForegroundColor Gray

# Install/update InalTerm from the portable ZIP release.
# The unsigned Setup.exe is deliberately never downloaded or executed.
Write-Host "`n=== InalTerm (portable ZIP) ===" -ForegroundColor Cyan

$InalTermInstallDirectory = Join-Path $env:LOCALAPPDATA "Programs\InalTerm"
$InalTermExecutable = Join-Path $InalTermInstallDirectory "inalterm.exe"

$InalTermAnswer = Read-Host "Do you want to install/update InalTerm portable? [Y/N]"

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

Write-Host "`nApplication setup completed!" -ForegroundColor Green
