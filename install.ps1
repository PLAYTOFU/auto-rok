$ErrorActionPreference = "Stop"

$Repo = "lo-fin/auto-rok-release"
$AppName = "AutoRok"
$ArtifactPrefix = "AutoRok"
$InstallRoot = Join-Path $env:LOCALAPPDATA "Programs\$AppName"
$ExePath = Join-Path $InstallRoot "$AppName.exe"

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Tag = $env:VERSION
if ([string]::IsNullOrWhiteSpace($Tag)) {
    Write-Host "==> Checking latest release from $Repo..."
    $Release = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers @{ "User-Agent" = "RoK-Installer" }
    $Tag = $Release.tag_name
}

if ([string]::IsNullOrWhiteSpace($Tag)) {
    throw "Could not determine latest release tag."
}

$ZipName = "$ArtifactPrefix-$Tag-windows-x64.zip"
$BaseUrl = "https://github.com/$Repo/releases/download/$Tag"
$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("rok-install-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null

function Test-BlueStacksInstalled {
    $RegPaths = @(
        "HKLM:\SOFTWARE\BlueStacks_nxt",
        "HKLM:\SOFTWARE\WOW6432Node\BlueStacks_nxt",
        "HKLM:\SOFTWARE\BlueStacks"
    )
    foreach ($RegPath in $RegPaths) {
        try {
            $InstallDir = (Get-ItemProperty -Path $RegPath -Name "InstallDir" -ErrorAction SilentlyContinue).InstallDir
            if (-not [string]::IsNullOrWhiteSpace($InstallDir)) {
                if ((Test-Path (Join-Path $InstallDir "HD-Player.exe")) -or (Test-Path (Join-Path $InstallDir "HD-Adb.exe"))) {
                    return $true
                }
            }
        } catch {
            # Ignore registry read errors and continue checking other paths.
        }
    }

    $KnownPaths = @(
        "C:\Program Files\BlueStacks_nxt\HD-Player.exe",
        "C:\Program Files (x86)\BlueStacks_nxt\HD-Player.exe",
        "C:\Program Files\BlueStacks\HD-Player.exe",
        "C:\Program Files\BlueStacks_nxt\HD-Adb.exe",
        "C:\Program Files (x86)\BlueStacks_nxt\HD-Adb.exe",
        "C:\Program Files\BlueStacks\HD-Adb.exe"
    )
    foreach ($Candidate in $KnownPaths) {
        if (Test-Path $Candidate) {
            return $true
        }
    }
    return $false
}

function Install-BlueStacks {
    param(
        [Parameter(Mandatory = $true)]
        [string]$TempDir
    )

    if ($env:SKIP_BLUESTACKS -eq "1") {
        Write-Host "==> Skipping BlueStacks 5 check (SKIP_BLUESTACKS=1)."
        return
    }

    if (Test-BlueStacksInstalled) {
        Write-Host "==> BlueStacks 5 is already installed."
        return
    }

    Write-Host "==> BlueStacks 5 not found. Installing BlueStacks 5..."

    $Winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($Winget) {
        try {
            & $Winget.Source install --id BlueStack.BlueStacks -e --source winget --accept-package-agreements --accept-source-agreements
            if ($LASTEXITCODE -eq 0 -or (Test-BlueStacksInstalled)) {
                Write-Host "==> BlueStacks 5 installed via winget."
                return
            }
            Write-Host "Warning: winget install did not complete (exit $LASTEXITCODE), falling back to official installer..." -ForegroundColor Yellow
        } catch {
            Write-Host "Warning: winget install failed ($($_.Exception.Message)), falling back to official installer..." -ForegroundColor Yellow
        }
    }

    $InstallerUrl = $null
    $InstallerSha = $null
    try {
        $Versions = Invoke-RestMethod -Uri "https://api.github.com/repos/microsoft/winget-pkgs/contents/manifests/b/BlueStack/BlueStacks" -Headers @{ "User-Agent" = "RoK-Installer" }
        $LatestVer = $Versions | Where-Object { $_.type -eq "dir" } | ForEach-Object {
            $Parsed = $null
            if ([version]::TryParse($_.name, [ref]$Parsed)) {
                [PSCustomObject]@{ Name = $_.name; Version = $Parsed }
            }
        } | Sort-Object Version -Descending | Select-Object -First 1

        if ($LatestVer) {
            $ManifestUrl = "https://raw.githubusercontent.com/microsoft/winget-pkgs/master/manifests/b/BlueStack/BlueStacks/$($LatestVer.Name)/BlueStack.BlueStacks.installer.yaml"
            $ManifestText = (Invoke-WebRequest -Uri $ManifestUrl -Headers @{ "User-Agent" = "RoK-Installer" } -UseBasicParsing).Content

            $X64Match = [regex]::Match($ManifestText, '(?s)Architecture:\s*x64.*?InstallerUrl:\s*(\S+).*?InstallerSha256:\s*([0-9A-Fa-f]{64})')
            if ($X64Match.Success) {
                $InstallerUrl = $X64Match.Groups[1].Value.Trim()
                $InstallerSha = $X64Match.Groups[2].Value.Trim().ToLower()
            } else {
                $UrlMatch = [regex]::Match($ManifestText, '(?m)^\s*InstallerUrl:\s*(\S+)')
                $ShaMatch = [regex]::Match($ManifestText, '(?m)^\s*InstallerSha256:\s*([0-9A-Fa-f]{64})')
                if ($UrlMatch.Success) { $InstallerUrl = $UrlMatch.Groups[1].Value.Trim() }
                if ($ShaMatch.Success) { $InstallerSha = $ShaMatch.Groups[1].Value.Trim().ToLower() }
            }
        }
    } catch {
        # Handled below if InstallerUrl could not be resolved.
    }

    if ([string]::IsNullOrWhiteSpace($InstallerUrl)) {
        Write-Host "Warning: Could not resolve official BlueStacks 5 download URL." -ForegroundColor Yellow
        Write-Host "Please install BlueStacks 5 manually from: https://www.bluestacks.com/download.html" -ForegroundColor Yellow
        return
    }

    $InstallerPath = Join-Path $TempDir "BlueStacks5Installer.exe"
    try {
        Write-Host "==> Downloading BlueStacks 5 installer..."
        Invoke-WebRequest -Uri $InstallerUrl -OutFile $InstallerPath -UseBasicParsing

        if (-not [string]::IsNullOrWhiteSpace($InstallerSha)) {
            $ActualSha = (Get-FileHash -Path $InstallerPath -Algorithm SHA256).Hash.ToLower()
            if ($InstallerSha -ne $ActualSha) {
                Write-Host "Warning: BlueStacks 5 checksum mismatch. Skipping automatic install." -ForegroundColor Yellow
                return
            }
            Write-Host "==> BlueStacks 5 SHA-256 verified."
        }

        Write-Host "==> Running BlueStacks 5 installer (approve UAC prompt if asked)..."
        $Proc = Start-Process -FilePath $InstallerPath -ArgumentList "-s" -Verb RunAs -Wait -PassThru
        if ($Proc.ExitCode -eq 0 -or (Test-BlueStacksInstalled)) {
            Write-Host "==> BlueStacks 5 installed successfully."
        } else {
            Write-Host "Warning: BlueStacks 5 installation did not complete (exit $($Proc.ExitCode)). Install manually from https://www.bluestacks.com/download.html" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "Warning: BlueStacks 5 installation did not complete ($($_.Exception.Message)). Install manually from https://www.bluestacks.com/download.html" -ForegroundColor Yellow
    }
}

try {
    Install-BlueStacks -TempDir $TmpDir

    $ZipPath = Join-Path $TmpDir $ZipName
    $SumsPath = Join-Path $TmpDir "SHA256SUMS.txt"

    Write-Host "==> Downloading $ZipName..."
    Invoke-WebRequest -Uri "$BaseUrl/$ZipName" -OutFile $ZipPath -UseBasicParsing

    try {
        Invoke-WebRequest -Uri "$BaseUrl/SHA256SUMS.txt" -OutFile $SumsPath -UseBasicParsing
        $Line = Get-Content $SumsPath | Where-Object { $_ -match ("\s+" + [regex]::Escape($ZipName) + "$") } | Select-Object -First 1
        if ($Line) {
            $Expected = ($Line -split "\s+")[0].ToLower()
            $Actual = (Get-FileHash -Path $ZipPath -Algorithm SHA256).Hash.ToLower()
            if ($Expected -ne $Actual) {
                throw "SHA-256 checksum mismatch! Expected $Expected, got $Actual."
            }
            Write-Host "==> SHA-256 verified."
        }
    } catch {
        if ($_.Exception.Message -like "SHA-256 checksum mismatch*") {
            throw
        }
    }

    $Running = Get-Process -Name $AppName -ErrorAction SilentlyContinue
    if ($Running) {
        Write-Host "==> Closing running $AppName..."
        $Running | Stop-Process -Force
        Start-Sleep -Seconds 1
    }

    $ExtractDir = Join-Path $TmpDir "extracted"
    Write-Host "==> Extracting archive..."
    Expand-Archive -Path $ZipPath -DestinationPath $ExtractDir -Force

    $SourceDir = Join-Path $ExtractDir $AppName
    if (-not (Test-Path $SourceDir)) {
        $SourceDir = $ExtractDir
    }

    Write-Host "==> Installing to $InstallRoot..."
    if (Test-Path $InstallRoot) {
        Remove-Item -Path $InstallRoot -Recurse -Force
    }
    New-Item -ItemType Directory -Path (Split-Path $InstallRoot -Parent) -Force | Out-Null
    Copy-Item -Path $SourceDir -Destination $InstallRoot -Recurse -Force

    # Remove Windows Mark-of-the-Web so SmartScreen does not nag on every launch.
    Get-ChildItem -Path $InstallRoot -Recurse -File | Unblock-File -ErrorAction SilentlyContinue

    # Create Start Menu and Desktop shortcuts.
    $WshShell = New-Object -ComObject WScript.Shell
    $StartMenuDir = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs"
    $DesktopDir = [Environment]::GetFolderPath("Desktop")

    foreach ($ShortcutDir in @($StartMenuDir, $DesktopDir)) {
        if (Test-Path $ShortcutDir) {
            $ShortcutPath = Join-Path $ShortcutDir "$AppName.lnk"
            $Shortcut = $WshShell.CreateShortcut($ShortcutPath)
            $Shortcut.TargetPath = $ExePath
            $Shortcut.WorkingDirectory = $InstallRoot
            $Shortcut.Save()
        }
    }

    Write-Host ""
    Write-Host "Installed $AppName $Tag successfully!" -ForegroundColor Green
    Write-Host "Location: $InstallRoot"
    Write-Host "Shortcuts created on Desktop and Start Menu."
    Write-Host "Reminder: Enable ADB in BlueStacks (1280x720, DPI 240) before running."

    if ($env:NO_LAUNCH -ne "1" -and (Test-Path $ExePath)) {
        Write-Host "==> Launching $AppName..."
        Start-Process -FilePath $ExePath -WorkingDirectory $InstallRoot
    }
} finally {
    if (Test-Path $TmpDir) {
        Remove-Item -Path $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
