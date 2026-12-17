:: DESC: Safely cleans unused temporary files, Windows update caches, crash dumps, and 0-byte corrupted temp files on C:.
:: DESC: Also prompts to safely clean leftover temp/corrupted junk on a secondary drive (like D:) without touching media or games.
@echo off
setlocal EnableDelayedExpansion
title Safe Junk & Corrupted Temp Cleaner (Multi-Drive)
color 0B

echo ====================================================================
echo  SAFE JUNK ^& CORRUPTED TEMP CLEANER
echo ====================================================================
echo  Targets : User Temp, Windows Temp, Crash Dumps, Delivery Cache,
echo            and 0-byte / abandoned temp files older than 2 hours.
echo  Protected: System32, Documents, Desktop, Downloads, MP4s, Games.
echo ====================================================================
echo.

:: Check for Administrator privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    color 0E
    echo [!] Running in Standard User mode ^(some Windows caches will be skipped^).
    echo     Tip: Check "Run as Admin" in KRiLL for a deeper system cache clean.
    echo.
)

:: Measure free space on C: before cleaning
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[math]::Round((Get-PSDrive C).Free / 1MB, 2)"`) do set "FREE_BEFORE=%%A"

echo [1/5] Cleaning User Temp folder (%TEMP%)...
echo      (Files currently in use by open apps are automatically skipped)
del /f /s /q "%TEMP%\*.*" >nul 2>&1
for /d %%D in ("%TEMP%\*") do rd /s /q "%%D" >nul 2>&1

echo [2/5] Cleaning Windows System Temp & Prefetch caches...
if exist "%WinDir%\Temp" (
    del /f /s /q "%WinDir%\Temp\*.*" >nul 2>&1
    for /d %%D in ("%WinDir%\Temp\*") do rd /s /q "%%D" >nul 2>&1
)

echo [3/5] Removing orphaned Crash Dumps & Windows Error Reports...
if exist "%LocalAppData%\CrashDumps" (
    del /f /s /q "%LocalAppData%\CrashDumps\*.*" >nul 2>&1
)
if exist "%ProgramData%\Microsoft\Windows\WER\ReportQueue" (
    del /f /s /q "%ProgramData%\Microsoft\Windows\WER\ReportQueue\*.*" >nul 2>&1
    for /d %%D in ("%ProgramData%\Microsoft\Windows\WER\ReportQueue\*") do rd /s /q "%%D" >nul 2>&1
)
if exist "%ProgramData%\Microsoft\Windows\WER\ReportArchive" (
    del /f /s /q "%ProgramData%\Microsoft\Windows\WER\ReportArchive\*.*" >nul 2>&1
    for /d %%D in ("%ProgramData%\Microsoft\Windows\WER\ReportArchive\*") do rd /s /q "%%D" >nul 2>&1
)

echo [4/5] Clearing Windows Update & Delivery Optimization download caches...
net stop wuauserv >nul 2>&1
net stop bits >nul 2>&1
if exist "%WinDir%\SoftwareDistribution\Download" (
    del /f /s /q "%WinDir%\SoftwareDistribution\Download\*.*" >nul 2>&1
    for /d %%D in ("%WinDir%\SoftwareDistribution\Download\*") do rd /s /q "%%D" >nul 2>&1
)
net start bits >nul 2>&1
net start wuauserv >nul 2>&1

echo [5/5] Scanning AppData Local for 0-byte corrupted/abandoned temp files...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$targets = @(\"$env:TEMP\", \"$env:LOCALAPPDATA\Temp\", \"$env:LOCALAPPDATA\CrashDumps\"); " ^
    "$removed = 0; " ^
    "foreach ($dir in $targets) { " ^
    "    if (Test-Path $dir) { " ^
    "        Get-ChildItem -Path $dir -Recurse -File -ErrorAction SilentlyContinue | Where-Object { " ^
    "            ($_.Length -eq 0 -or $_.Extension -match '^\.(tmp|temp|dmp|bak|old|chk|log)$') -and " ^
    "            ($_.LastWriteTime -lt (Get-Date).AddHours(-2)) " ^
    "        } | ForEach-Object { " ^
    "            try { Remove-Item $_.FullName -Force -ErrorAction Stop; $removed++ } catch {} " ^
    "        } " ^
    "    } " ^
    "} " ^
    "Write-Host ('      Removed ' + $removed + ' abandoned/corrupted temp items.') -ForegroundColor Gray"

:: Measure free space on C: after cleaning and calculate recovered MB
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[math]::Round((Get-PSDrive C).Free / 1MB, 2)"`) do set "FREE_AFTER=%%A"
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "$diff = [math]::Round(%FREE_AFTER% - %FREE_BEFORE%, 2); if ($diff -lt 0) { $diff = 0 }; $diff"`) do set "RECOVERED=%%A"

echo.
echo ====================================================================
echo  [OK] C: Drive Cleanup Complete! (~%RECOVERED% MB recovered)
echo ====================================================================
echo.

:: Detect secondary fixed drives (D:, E:, F:, etc.)
set "NEXT_DRIVE="
for %%D in (D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
    if not defined NEXT_DRIVE if exist "%%D:\" (
        set "NEXT_DRIVE=%%D"
    )
)

if not defined NEXT_DRIVE (
    echo [i] No secondary drives detected on this PC.
    goto :ALL_DONE
)

set /p "CLEAN_NEXT=Would you like to clean junk/corrupted temp files on your next drive (%NEXT_DRIVE%:\)? (Y/N): "
if /i not "%CLEAN_NEXT%"=="Y" goto :ALL_DONE

echo.
set /p "CUSTOM_DRV=Press Enter to clean %NEXT_DRIVE%: or type another drive letter (e.g. E): "
if defined CUSTOM_DRV set "NEXT_DRIVE=%CUSTOM_DRV:~0,1%"

if not exist "%NEXT_DRIVE%:\" (
    color 0C
    echo [!] Drive %NEXT_DRIVE%:\ was not found. Skipping secondary cleanup.
    goto :ALL_DONE
)

echo.
echo ====================================================================
echo  Cleaning Temp ^& Corrupted Junk on %NEXT_DRIVE%:\
echo  (Only cleans Temp folders, .tmp/.chk/.dmp, and 0-byte temp files)
echo ====================================================================

for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[math]::Round((Get-PSDrive %NEXT_DRIVE%).Free / 1MB, 2)"`) do set "D_BEFORE=%%A"

:: 1. Clean dedicated Temp folders on the secondary drive
for %%T in ("%NEXT_DRIVE%:\Temp" "%NEXT_DRIVE%:\tmp" "%NEXT_DRIVE%:\Windows\Temp") do (
    if exist %%T (
        echo [1/2] Cleaning %%~T...
        del /f /s /q "%%~T\*.*" >nul 2>&1
        for /d %%D in ("%%~T\*") do rd /s /q "%%~D" >nul 2>&1
    )
)

:: 2. Scan for abandoned temp/corrupted files (.tmp, .chk, .dmp, 0-byte) safely
echo [2/2] Scanning %NEXT_DRIVE%:\ for abandoned .tmp, .chk, .dmp, and 0-byte junk...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$drv = '%NEXT_DRIVE%:\'; " ^
    "$removed = 0; " ^
    "Get-ChildItem -Path $drv -Recurse -File -ErrorAction SilentlyContinue | Where-Object { " ^
    "    $_.FullName -notmatch '\\(Windows|Program Files|Program Files \(x86\)|SteamLibrary|SteamApps|Users)\\' -and " ^
    "    ($_.Extension -match '^\.(tmp|temp|chk|dmp)$' -or ($_.Length -eq 0 -and $_.Name -match '^(~|\.|temp|tmp)')) -and " ^
    "    ($_.LastWriteTime -lt (Get-Date).AddHours(-2)) " ^
    "} | ForEach-Object { " ^
    "    try { Remove-Item $_.FullName -Force -ErrorAction Stop; $removed++ } catch {} " ^
    "}; " ^
    "Write-Host ('      Removed ' + $removed + ' abandoned/corrupted junk files on ' + $drv) -ForegroundColor Gray"

for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[math]::Round((Get-PSDrive %NEXT_DRIVE%).Free / 1MB, 2)"`) do set "D_AFTER=%%A"
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "$diff = [math]::Round(%D_AFTER% - %D_BEFORE%, 2); if ($diff -lt 0) { $diff = 0 }; $diff"`) do set "D_RECOVERED=%%A"

echo.
echo [OK] %NEXT_DRIVE%:\ Cleanup Complete! (~%D_RECOVERED% MB recovered)

:ALL_DONE
echo.
echo ====================================================================
echo  All done! Personal files, MP4s, Downloads, and games are safe.
echo ====================================================================
echo.
pause
