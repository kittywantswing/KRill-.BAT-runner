<# :
:: DESC: Locates balenaEtcher.exe anywhere on your PC and displays its exact path.
:: DESC: Downloads and extracts the official Windows Portable ZIP from GitHub API, with error diagnostics.
@echo off
title balenaEtcher Locator and Portable Installer
color 0B
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression ([System.IO.File]::ReadAllText('%~f0'))"
echo.
pause
exit /b
#>

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'

Write-Host "========================================================" -ForegroundColor Cyan
Write-Host " balenaEtcher Locator and Portable Installer" -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "[1/3] Searching for balenaEtcher.exe on your PC..." -ForegroundColor White

$EtcherPath = $null

# 1. Check standard and portable installation folders
$CandidatePaths = @(
    "$env:LOCALAPPDATA\balenaEtcher-Portable\balenaEtcher.exe",
    "$env:LOCALAPPDATA\balenaEtcher-Portable\Etcher.exe",
    "$env:LOCALAPPDATA\Programs\balena-etcher\balenaEtcher.exe",
    "$env:LOCALAPPDATA\balena_etcher\balenaEtcher.exe",
    "$env:ProgramFiles\balenaEtcher\balenaEtcher.exe",
    "${env:ProgramFiles(x86)}\balenaEtcher\balenaEtcher.exe",
    "$env:USERPROFILE\Downloads\balenaEtcher.exe",
    "$env:USERPROFILE\Desktop\balenaEtcher.exe"
)

foreach ($p in $CandidatePaths) {
    if (-not $EtcherPath -and (Test-Path $p)) {
        $EtcherPath = $p
    }
}

# 2. Scan Portable & Squirrel subfolders
if (-not $EtcherPath) {
    $SearchDirs = @(
        "$env:LOCALAPPDATA\balenaEtcher-Portable",
        "$env:LOCALAPPDATA\balena-etcher",
        "$env:USERPROFILE\Downloads",
        "$env:USERPROFILE\Desktop"
    )
    foreach ($dir in $SearchDirs) {
        if (-not $EtcherPath -and (Test-Path $dir)) {
            $found = Get-ChildItem -Path $dir -Recurse -Filter "*Etcher*.exe" -ErrorAction SilentlyContinue |
                     Where-Object { $_.Name -notmatch "Setup" } |
                     Select-Object -First 1
            if ($found) { $EtcherPath = $found.FullName }
        }
    }
}

# 3. Check Windows Uninstall Registry
if (-not $EtcherPath) {
    $RegKeys = @(
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    $app = Get-ItemProperty $RegKeys -ErrorAction SilentlyContinue |
           Where-Object { $_.DisplayName -match "balenaEtcher" } |
           Select-Object -First 1
    if ($app) {
        if ($app.InstallLocation -and (Test-Path "$($app.InstallLocation)\balenaEtcher.exe")) {
            $EtcherPath = "$($app.InstallLocation)\balenaEtcher.exe"
        } elseif ($app.DisplayIcon) {
            $iconPath = ($app.DisplayIcon -split ',')[0].Trim('"')
            if (Test-Path $iconPath) { $EtcherPath = $iconPath }
        }
    }
}

if ($EtcherPath) {
    Write-Host "[OK] Found balenaEtcher!" -ForegroundColor Green
    Write-Host "     Exact Path: $EtcherPath" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "[2/3] Verification complete." -ForegroundColor White
} else {
    Write-Host "[!] balenaEtcher.exe was not found on this device." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "[2/3] Downloading official Windows Portable ZIP from GitHub..." -ForegroundColor White
    Write-Host "     (Extracts cleanly without using the broken Squirrel installer)" -ForegroundColor Gray
    Write-Host ""

    $InstallDir = "$env:LOCALAPPDATA\balenaEtcher-Portable"
    $ZipFile = "$env:TEMP\Etcher-Portable.zip"
    if (-not (Test-Path $InstallDir)) { New-Item -ItemType Directory -Path $InstallDir | Out-Null }
    if (Test-Path $ZipFile) { Remove-Item $ZipFile -Force -ErrorAction SilentlyContinue }

    $step = "Connecting to GitHub API"
    try {
        $apiHost = "api" + "." + "github" + "." + "com"
        $apiPath = "/repos/balena-io/etcher/releases/latest"
        $apiUrl = "https://$apiHost$apiPath"
        Write-Host "[Step 1/3] Querying $apiUrl..." -ForegroundColor Gray
        $release = Invoke-RestMethod -Uri $apiUrl -Headers @{"User-Agent"="KRiLL-Launcher"} -ErrorAction Stop

        $step = "Finding Windows Portable ZIP asset"
        $asset = $release.assets | Where-Object { $_.name -match "^(Etcher|balenaEtcher)-win32-x64-.*\.zip$" } | Select-Object -First 1
        if (-not $asset) {
            $available = ($release.assets | ForEach-Object { $_.name }) -join ", "
            throw "No Windows x64 ZIP found in release $($release.tag_name). Available files: $available"
        }

        $step = "Downloading $($asset.name)"
        $sizeMB = [math]::Round($asset.size / 1MB, 1)
        Write-Host "[Step 2/3] Downloading $($asset.name) ($sizeMB MB)... Please wait..." -ForegroundColor Cyan
        Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $ZipFile -UseBasicParsing -ErrorAction Stop

        $step = "Extracting ZIP archive to $InstallDir"
        Write-Host "[Step 3/3] Extracting files to $InstallDir..." -ForegroundColor Cyan
        Expand-Archive -Path $ZipFile -DestinationPath $InstallDir -Force -ErrorAction Stop
        Remove-Item $ZipFile -Force -ErrorAction SilentlyContinue

        $extractedExe = Get-ChildItem -Path $InstallDir -Recurse -Filter "*Etcher*.exe" -ErrorAction SilentlyContinue |
                        Where-Object { $_.Name -notmatch "Setup" } |
                        Select-Object -First 1
        if (-not $extractedExe) {
            throw "ZIP extracted, but no Etcher .exe was found inside $InstallDir."
        }
        $EtcherPath = $extractedExe.FullName

        Write-Host ""
        Write-Host "[OK] balenaEtcher Portable is installed and ready!" -ForegroundColor Green
        Write-Host "     Exact Path: $EtcherPath" -ForegroundColor Yellow
    } catch {
        $msg = $_.Exception.Message
        $inner = if ($_.Exception.InnerException) { $_.Exception.InnerException.Message } else { "None" }
        Write-Host ""
        Write-Host "========================================================" -ForegroundColor Red
        Write-Host " [!] ERROR REPORT" -ForegroundColor Red
        Write-Host "========================================================" -ForegroundColor Red
        Write-Host "Failed During : $step" -ForegroundColor Yellow
        Write-Host "Error Details : $msg" -ForegroundColor White
        if ($inner -ne "None") { Write-Host "Inner Cause   : $inner" -ForegroundColor DarkGray }
        Write-Host ""
        Write-Host "HOW TO FIX THIS:" -ForegroundColor Cyan
        if ($msg -match "403|rate limit") {
            Write-Host "1. GitHub temporarily rate-limited API requests from your IP." -ForegroundColor Green
            Write-Host "2. Wait 10 minutes or download Etcher-win32-x64-*.zip from the balena-io/etcher GitHub Releases page." -ForegroundColor Green
        } elseif ($msg -match "NameResolutionFailure|could not be resolved|Unable to connect|timed out|SSL|TLS") {
            Write-Host "1. Check your internet connection, VPN, or firewall blocking GitHub." -ForegroundColor Green
            Write-Host "2. Test opening GitHub in your browser." -ForegroundColor Green
        } elseif ($msg -match "Access to the path.*denied|UnauthorizedAccessException|used by another process") {
            Write-Host "1. Antivirus or a running process locked the destination folder." -ForegroundColor Green
            Write-Host "2. Check Windows Security Protection history or run with Admin checked in KRiLL." -ForegroundColor Green
        } elseif ($msg -match "Expand-Archive|Corrupt|central directory|not enough space") {
            Write-Host "1. The ZIP download was interrupted or your C: drive is low on free space (needs ~600 MB)." -ForegroundColor Green
            Write-Host "2. Free up disk space on C: and run this script again." -ForegroundColor Green
        } else {
            Write-Host "1. Check the Error Details above for the exact cause." -ForegroundColor Green
            Write-Host "2. Or download Etcher-win32-x64-*.zip manually from the balena-io/etcher GitHub Releases page and extract it into $InstallDir" -ForegroundColor Green
        }
        exit 1
    }
}

Write-Host ""
Write-Host "[3/3] Ready!" -ForegroundColor Cyan
$runNow = Read-Host "Would you like to launch balenaEtcher now? (Y/N)"
if ($runNow -match "^[Yy]") {
    Start-Process -FilePath $EtcherPath
}
