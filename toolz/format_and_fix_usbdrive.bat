:: DESC: Fixes "Windows does not recognize this drive" and format errors on Disk 0-3.
:: DESC: WARNING: Completely erases the selected disk (0-3) and formats it as exFAT.
@echo off
setlocal EnableDelayedExpansion
title Fix Unrecognized ^& Unformattable USB (Disk 0-3)
color 0E

:: Check for Administrator privileges
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: Please run as Administrator to use Diskpart.
    pause
    exit /b 1
)

echo ========================================================
echo  Fix Unrecognized ^& Unformattable USB (Disk 0 - 3)
echo ========================================================
echo.

echo list disk > "%temp%\check_disks_fix.txt"
diskpart /s "%temp%\check_disks_fix.txt"
del "%temp%\check_disks_fix.txt" >nul 2>&1

echo.
set "DISK_NUM="
set /p "DISK_NUM=Select Disk number to fix and format (0, 1, 2, or 3) or Q to cancel: "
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
echo  WARNING: THIS WILL COMPLETELY ERASE DISK !DISK_NUM!!
if "!DISK_NUM!"=="0" echo  CAUTION: Disk 0 is usually your main Windows OS drive!
echo  Make sure Disk !DISK_NUM! is your USB drive before continuing.
echo ========================================================
echo.
set "confirm="
set /p "confirm=Type YES to erase and format Disk !DISK_NUM!: "
if /i not "!confirm!"=="YES" goto :cancelled

echo.
echo Generating Diskpart repair script for Disk !DISK_NUM!...
set "DP_SCRIPT=%temp%\fix_disk_!DISK_NUM!.txt"
(
echo select disk !DISK_NUM!
echo attributes disk clear readonly
echo online disk noerr
echo clean
echo convert mbr
echo create partition primary
echo select partition 1
echo active
echo format fs=exfat quick label="USB_DRIVE"
echo assign
echo exit
) > "!DP_SCRIPT!"

echo Running Diskpart repair...
diskpart /s "!DP_SCRIPT!"
set "DP_ERR=%errorlevel%"
del "!DP_SCRIPT!" >nul 2>&1

echo.
if !DP_ERR! neq 0 (
    echo [ERROR] Diskpart reported an error ^(code !DP_ERR!^).
) else (
    echo ========================================================
    echo  Done! Unplug and replug your USB drive if it doesn't
    echo  appear in File Explorer right away.
    echo ========================================================
)
pause
exit /b !DP_ERR!

:cancelled
echo.
echo Operation cancelled.
pause
exit /b 0
