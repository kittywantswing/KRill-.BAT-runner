:: DESC: Wipes and formats Disk 0-3 as exFAT, removing any saved OSes even if readonly.
:: DESC: WARNING: Completely erases the selected disk (0-3) and formats it as exFAT.
@echo off
setlocal EnableDelayedExpansion
title Wipe Bootable USB (Disk 0-3)
color 0C

:: Check for Administrator privileges
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: Please right-click this file and select "Run as administrator".
    pause
    exit /b 1
)

echo ========================================================
echo  Wipe Bootable / OS USB Drive (Disk 0 - 3)
echo ========================================================
echo.

:: Show current disks so you can verify which disk is your USB
echo list disk > "%temp%\check_disks_wipe.txt"
diskpart /s "%temp%\check_disks_wipe.txt"
del "%temp%\check_disks_wipe.txt" >nul 2>&1

echo.
set "DISK_NUM="
set /p "DISK_NUM=Select Disk number to wipe (0, 1, 2, or 3) or Q to cancel: "
if /i "!DISK_NUM!"=="Q" goto :cancelled
if "!DISK_NUM!"=="0" goto :valid_disk
if "!DISK_NUM!"=="1" goto :valid_disk
if "!DISK_NUM!"=="2" goto :valid_disk
if "!DISK_NUM!"=="3" goto :valid_disk

echo.
echo [ERROR] Invalid selection. Please enter 0, 1, 2, or 3.
pause
exit /b 1

:valid_disk
echo.
echo ========================================================
echo  WARNING: This script will completely erase DISK !DISK_NUM!!
if "!DISK_NUM!"=="0" echo  CAUTION: Disk 0 is usually your main Windows OS drive!
echo ========================================================
echo.
set "confirm="
set /p "confirm=Verify Disk !DISK_NUM! above is your USB. Type YES to wipe it: "
if /i not "!confirm!"=="YES" goto :cancelled

:: Build the diskpart wipe script
set "DP_SCRIPT=%temp%\wipe_usb_!DISK_NUM!.txt"
(
    echo select disk !DISK_NUM!
    echo attributes disk clear readonly
    echo clean
    echo create partition primary
    echo format fs=exfat quick
    echo assign
    echo exit
) > "!DP_SCRIPT!"

echo.
echo Wiping and formatting Disk !DISK_NUM!...
diskpart /s "!DP_SCRIPT!"
set "DP_ERR=%errorlevel%"
del "!DP_SCRIPT!" >nul 2>&1

echo.
if !DP_ERR! neq 0 (
    echo [ERROR] Diskpart reported an error ^(code !DP_ERR!^).
) else (
    echo Done!
)
pause
exit /b !DP_ERR!

:cancelled
echo.
echo Operation cancelled.
pause
exit /b 0
