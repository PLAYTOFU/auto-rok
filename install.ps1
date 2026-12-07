$ErrorActionPreference = "Stop"

$Repo = "PLAYTOFU/auto-rok"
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

try {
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

    # Move out of $InstallRoot so PowerShell itself does not hold a directory lock
    # when replacing an existing installation during in-app self-update.
    Set-Location -LiteralPath ([System.IO.Path]::GetTempPath())

    $Running = Get-Process -Name $AppName -ErrorAction SilentlyContinue
    if ($Running) {
        Write-Host "==> Closing running $AppName..."
        $Running | Stop-Process -Force -ErrorAction SilentlyContinue
        $Running | Wait-Process -Timeout 10 -ErrorAction SilentlyContinue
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
        $Removed = $false
        for ($Attempt = 1; $Attempt -le 5; $Attempt++) {
            try {
                Remove-Item -Path $InstallRoot -Recurse -Force -ErrorAction Stop
                $Removed = $true
                break
            } catch {
                if ($Attempt -eq 5) {
                    throw "Could not replace $InstallRoot (files still in use): $($_.Exception.Message)"
                }
                Start-Sleep -Seconds 1
            }
        }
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
        try {
            Start-Process -FilePath $ExePath -WorkingDirectory $InstallRoot
        } catch {
            $ErrMsg = $_.Exception.Message
            $SacState = $null
            try {
                $SacState = (Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy" -Name "VerifiedAndReputablePolicyState" -ErrorAction SilentlyContinue).VerifiedAndReputablePolicyState
            } catch {
                # Ignore registry read errors.
            }

            $IsAppControlBlock = (
                $SacState -eq 1 -or
                $ErrMsg -match "Application Control policy" -or
                $ErrMsg -match "blocked this file" -or
                $ErrMsg -match "group policy"
            )

            Write-Host ""
            if ($IsAppControlBlock) {
                Write-Host "WARNING: Windows Smart App Control blocked launching $AppName." -ForegroundColor Yellow
                Write-Host "$AppName is already installed, so you do NOT need to re-install." -ForegroundColor Yellow
                Write-Host ""
                Write-Host "To fix this:" -ForegroundColor Cyan
                Write-Host "  1. Open Windows Security -> App & browser control -> Smart App Control settings"
                Write-Host "  2. Switch Smart App Control to Off"
                Write-Host "  3. Double-click the $AppName shortcut on your Desktop"
                Write-Host ""
                Write-Host "Opening Windows Security settings for you..." -ForegroundColor Cyan
                try {
                    Start-Process "windowsdefender://appbrowser"
                } catch {
                    # Ignore if Windows Security URI cannot be opened.
                }
            } else {
                Write-Host "Warning: Could not launch $AppName automatically ($ErrMsg)." -ForegroundColor Yellow
                Write-Host "Please open $AppName from the Desktop shortcut or: $ExePath" -ForegroundColor Yellow
            }
        }
    }
} finally {
    if (Test-Path $TmpDir) {
        Remove-Item -Path $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
