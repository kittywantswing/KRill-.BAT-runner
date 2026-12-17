<# :
:: DESC: Repairs corrupted file systems, bad disk sectors, and damaged Windows system files across your drives (CHKDSK, DISM, SFC).
:: DESC: Includes a live animated progress spinner, an on-screen [ABORT REPAIR] button, and safe cleanup of unrecoverable corrupted fragments.
@echo off
setlocal
title Disk & File Corruption Repair Tool
color 0B

:: Require Administrator privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    color 0C
    echo ====================================================================
    echo  [ERROR] Administrator privileges are required to repair disk corruption.
    echo  [FIX]   Check "Run as Admin" in KRiLL .bat and run this script again.
    echo ====================================================================
    echo.
    pause
    exit /b 1
)

set "BAT_SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression ([System.IO.File]::ReadAllText($env:BAT_SELF))"
echo.
pause
exit /b
#>

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$Host.UI.RawUI.WindowTitle = "Disk & File Corruption Repair Tool (Press Q or Click ABORT to Cancel)"
$global:Aborted = $false
$global:ActiveProc = $null

# Create compact floating Abort Bar window
$abortForm = New-Object System.Windows.Forms.Form
$abortForm.Text = "Repair Control"
$abortForm.Size = New-Object System.Drawing.Size(270, 105)
$abortForm.StartPosition = "Manual"
$screen = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$abortForm.Location = New-Object System.Drawing.Point(($screen.Right - 290), ($screen.Top + 25))
$abortForm.TopMost = $true
$abortForm.FormBorderStyle = "FixedToolWindow"
$abortForm.BackColor = [System.Drawing.Color]::FromArgb(24, 24, 28)
$abortForm.ForeColor = [System.Drawing.Color]::White

$lblCtrl = New-Object System.Windows.Forms.Label
$lblCtrl.Text = "Repair running... Click below to cancel:"
$lblCtrl.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
$lblCtrl.Location = New-Object System.Drawing.Point(14, 10)
$lblCtrl.AutoSize = $true
$abortForm.Controls.Add($lblCtrl)

$btnAbort = New-Object System.Windows.Forms.Button
$btnAbort.Text = "[X] ABORT REPAIR"
$btnAbort.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)
$btnAbort.BackColor = [System.Drawing.Color]::FromArgb(200, 50, 50)
$btnAbort.ForeColor = [System.Drawing.Color]::White
$btnAbort.FlatStyle = "Flat"
$btnAbort.FlatAppearance.BorderSize = 0
$btnAbort.Location = New-Object System.Drawing.Point(14, 34)
$btnAbort.Size = New-Object System.Drawing.Size(226, 32)
$btnAbort.Add_Click({
    $global:Aborted = $true
    $btnAbort.Text = "ABORTING..."
    $btnAbort.Enabled = $false
    if ($global:ActiveProc -and -not $global:ActiveProc.HasExited) {
        try { taskkill /F /T /PID $global:ActiveProc.Id 2>$null | Out-Null } catch {}
    }
})
$abortForm.Controls.Add($btnAbort)
$abortForm.Show()
[System.Windows.Forms.Application]::DoEvents()

function Invoke-SpinTask {
    param(
        [string]$Label,
        [string]$Exe,
        [string]$Args
    )

    if ($global:Aborted) { return -1 }

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = $Args
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    $proc.Start() | Out-Null
    $global:ActiveProc = $proc

    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()

    $frames = @("|", "/", "-", "\")
    $i = 0
    $sw = [System.Diagnostics.Stopwatch]::StartNew()

    while (-not $proc.HasExited) {
        [System.Windows.Forms.Application]::DoEvents()

        if ([Console]::KeyAvailable) {
            $key = [Console]::ReadKey($true)
            if ($key.Key -eq [ConsoleKey]::Q) {
                $global:Aborted = $true
            }
        }

        if ($global:Aborted) {
            try { taskkill /F /T /PID $proc.Id 2>$null | Out-Null } catch {}
            break
        }

        $spin = $frames[$i % 4]
        $sec = [int]$sw.Elapsed.TotalSeconds
        Write-Host "`r  [$spin] $Label (${sec}s)   [Click ABORT or press Q to stop]   " -NoNewline -ForegroundColor Cyan
        $i++
        Start-Sleep -Milliseconds 150
    }

    $sw.Stop()
    Write-Host "`r                                                                                `r" -NoNewline

    if ($global:Aborted) {
        Write-Host "  [!] Aborted: $Label" -ForegroundColor Red
        return -1
    }

    $proc.WaitForExit()
    $output = $outTask.Result
    if ($output) {
        $lines = $output -split "`r?`n" | Where-Object { $_.Trim() -ne "" }
        $summary = $lines | Select-Object -Last 4
        foreach ($line in $summary) {
            Write-Host "      $($line.Trim())" -ForegroundColor Gray
        }
    }
    return $proc.ExitCode
}
try {
    Clear-Host
    Write-Host "====================================================================" -ForegroundColor Cyan
    Write-Host " DISK & FILE CORRUPTION REPAIR TOOL" -ForegroundColor Cyan
    Write-Host "====================================================================" -ForegroundColor Cyan
    Write-Host " Step 1: Repair corrupted file system entries on drives (CHKDSK)" -ForegroundColor White
    Write-Host " Step 2: Restore corrupted Windows system files (DISM + SFC)" -ForegroundColor White
    Write-Host " Step 3: Scan & clean unrecoverable corrupted fragments (.chk/0-byte)" -ForegroundColor White
    Write-Host "====================================================================" -ForegroundColor Cyan
    Write-Host ""

    Write-Host "[1/4] Scanning C: drive file system for corrupted entries..." -ForegroundColor Yellow
    Invoke-SpinTask -Label "Running CHKDSK /scan on C:" -Exe "chkdsk.exe" -Args "C: /scan" | Out-Null

    if (-not $global:Aborted) {
        $extraDrives = Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Name -ne "C" -and $_.Free -ne $null }
        foreach ($d in $extraDrives) {
            if ($global:Aborted) { break }
            Write-Host ""
            $ans = Read-Host "Secondary drive $($d.Name):\ detected. Scan & repair corruption on $($d.Name):\? (Y/N)"
            if ($ans -match "^[Yy]") {
                $code = Invoke-SpinTask -Label "Running CHKDSK /scan on $($d.Name):" -Exe "chkdsk.exe" -Args "$($d.Name): /scan"
                if ($code -ne 0 -and -not $global:Aborted) {
                    Write-Host "  [!] Offline repair needed for $($d.Name):\. Running CHKDSK /f..." -ForegroundColor Yellow
                    Invoke-SpinTask -Label "Running CHKDSK /f on $($d.Name):" -Exe "chkdsk.exe" -Args "$($d.Name): /f" | Out-Null
                }
            }
        }
    }

    if (-not $global:Aborted) {
        Write-Host ""
        Write-Host "[2/4] Repairing Windows component store image (DISM)..." -ForegroundColor Yellow
        Invoke-SpinTask -Label "Running DISM RestoreHealth" -Exe "DISM.exe" -Args "/Online /Cleanup-Image /RestoreHealth" | Out-Null
    }

    if (-not $global:Aborted) {
        Write-Host ""
        Write-Host "[3/4] Scanning & un-corrupting protected Windows files (SFC)..." -ForegroundColor Yellow
        Invoke-SpinTask -Label "Running SFC /scannow" -Exe "sfc.exe" -Args "/scannow" | Out-Null
    }

    if (-not $global:Aborted) {
        Write-Host ""
        Write-Host "[4/4] Scanning drives for unrecoverable corrupted fragments..." -ForegroundColor Yellow
        $drives = Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free -ne $null }
        $found = @()

        foreach ($d in $drives) {
            [System.Windows.Forms.Application]::DoEvents()
            if ($global:Aborted) { break }
            $root = $d.Root
            Get-ChildItem -Path $root -Directory -Filter "FOUND.*" -Force -ErrorAction SilentlyContinue | ForEach-Object { $found += $_.FullName }
            Get-ChildItem -Path $root -Filter "*.chk" -File -Force -ErrorAction SilentlyContinue | ForEach-Object { $found += $_.FullName }
        }

        $tempDirs = @($env:TEMP, "$env:WinDir\Temp", "$env:LOCALAPPDATA\Temp")
        foreach ($td in $tempDirs) {
            [System.Windows.Forms.Application]::DoEvents()
            if ($global:Aborted) { break }
            if (Test-Path $td) {
                Get-ChildItem -Path $td -Recurse -File -ErrorAction SilentlyContinue | Where-Object {
                    $_.Length -eq 0 -and $_.LastWriteTime -lt (Get-Date).AddHours(-2)
                } | ForEach-Object { $found += $_.FullName }
            }
        }

        if (-not $global:Aborted) {
            if ($found.Count -gt 0) {
                Write-Host "  Found $($found.Count) unrecoverable corrupted fragment(s):" -ForegroundColor Yellow
                $found | Select-Object -First 15 | ForEach-Object { Write-Host "    - $_" -ForegroundColor Red }
                if ($found.Count -gt 15) { Write-Host "    ...and $($found.Count - 15) more." -ForegroundColor Gray }
                Write-Host ""
                $delAns = Read-Host "Delete these unrecoverable corrupted files/folders now? (Y/N)"
                if ($delAns -match "^[Yy]") {
                    $delCount = 0
                    foreach ($p in $found) {
                        if (Test-Path $p) {
                            try { Remove-Item -Path $p -Recurse -Force -ErrorAction Stop; $delCount++ } catch {}
                        }
                    }
                    Write-Host "  [OK] Deleted $delCount corrupted item(s)." -ForegroundColor Green
                } else {
                    Write-Host "  Skipped deletion." -ForegroundColor Gray
                }
            } else {
                Write-Host "  [OK] No unrecoverable corrupted fragments or 0-byte dead files found!" -ForegroundColor Green
            }
        }
    }

    Write-Host ""
    Write-Host "====================================================================" -ForegroundColor Cyan
    if ($global:Aborted) {
        Write-Host " [!] REPAIR ABORTED BY USER." -ForegroundColor Red
    } else {
        Write-Host " [OK] Disk & File Corruption Scan/Repair Complete!" -ForegroundColor Green
        Write-Host " Note: If CHKDSK reported errors on C: requiring a reboot," -ForegroundColor Gray
        Write-Host "       restart your PC once to finish repairing C: automatically." -ForegroundColor Gray
    }
    Write-Host "====================================================================" -ForegroundColor Cyan
}
finally {
    if ($abortForm -and -not $abortForm.IsDisposed) {
        $abortForm.Close()
        $abortForm.Dispose()
    }
}
