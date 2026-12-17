:: DESC: this will wipe and format Disk 1, removing any saved OSs will be wiped, even if readonly
:: DESC: WARNING: Completely erases Disk 1 and formats it as exFAT.
@echo off
title Wipe Bootable USB (Disk 1)

:: Check for Administrator privileges
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: Please right-click this file and select "Run as administrator".
    pause
    exit /b
)

echo ========================================================
echo WARNING: This script will completely erase DISK 1!
echo ========================================================
echo.

:: Show current disks so you can verify Disk 1 is actually your USB
echo list disk > "%temp%\check_disks.txt"
diskpart /s "%temp%\check_disks.txt"
del "%temp%\check_disks.txt"

echo.
set /p confirm="Verify Disk 1 above is your USB. Type YES to wipe it: "
if /i not "%confirm%"=="YES" (
    echo Operation cancelled.
    pause
    exit /b
)

:: Build the diskpart wipe script
(
    echo select disk 1
    echo attributes disk clear readonly
    echo clean
    echo create partition primary
    echo format fs=exfat quick
    echo assign
) > "%temp%\wipe_usb.txt"

echo.
echo Wiping and formatting Disk 1...
diskpart /s "%temp%\wipe_usb.txt"
del "%temp%\wipe_usb.txt"

echo.
echo Done!
pause
