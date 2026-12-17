:: DESC: Fixes "Windows does not recognize this drive" and format errors on Disk 2.
:: DESC: WARNING: Completely erases Disk 2 and formats it as exFAT.
@echo off
title Fix Unrecognized & Unformattable USB (Disk 2)
color 0E

echo ========================================================
echo  WARNING: THIS WILL COMPLETELY ERASE DISK 2!
echo  Make sure Disk 2 is your USB drive before continuing.
echo ========================================================
echo.
pause

echo Generating Diskpart repair script...
(
echo select disk 2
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
) > "%temp%\fix_disk2.txt"

echo Running Diskpart repair...
diskpart /s "%temp%\fix_disk2.txt"

del "%temp%\fix_disk2.txt"
echo.
echo ========================================================
echo  Done! Unplug and replug your USB drive if it doesn't
echo  appear in File Explorer right away.
echo ========================================================
pause
