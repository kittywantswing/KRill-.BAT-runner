:: DESC: Classic 1990s MS-DOS style dungeon crawler built in pure Windows Batch!
:: DESC: Explore 4 dangerous rooms, fight monsters, collect gold and potions, and defeat the Dragon Boss to escape.
@echo off
setlocal EnableDelayedExpansion
title DUNGEON ESCAPE '95 (MS-DOS Edition)
mode con: cols=68 lines=30
color 0A

:TITLE_SCREEN
cls
echo ====================================================================
echo   ____  _   _ _   _  ____ _____ ___  _   _    ___  ____  
echo  ^|  _ \^| ^| ^| ^| \ ^| ^|/ ___^| ____/ _ \^| \ ^| ^|  / _ \^| ___^| 
echo  ^| ^| ^| ^| ^| ^| ^|  \^| ^| ^|  _^|  _^|^| ^| ^| ^|  \^| ^| ^| (_) ^|___ \ 
echo  ^| ^|_^| ^| ^|_^| ^| ^|\  ^| ^|_^| ^| ^|__^| ^|_^| ^| ^|\  ^|  \__, ^|___) ^|
echo  ^|____/ \___/^|_^| \_^|\____^|_____\___/^|_^| \_^|    /_/^|____/ 
echo.
echo                 *** MS-DOS TEXT ADVENTURE v1.0 ***
echo ====================================================================
echo.
echo  You awaken in a damp torch-lit dungeon with a rusty shortsword.
echo  Defeat the Dungeon Dragon in Room 4 to claim the exit key!
echo.
echo  [1] Start New Quest
echo  [2] Quit to KRiLL
echo.
choice /c 12 /n /m "Select option (1-2): "
if errorlevel 2 exit /b
if errorlevel 1 goto :INIT_GAME

:INIT_GAME
set /a HP=100
set /a MAX_HP=100
set /a ATK=14
set /a POTIONS=2
set /a GOLD=0
set /a ROOM=1
set "WEAPON=Rusty Shortsword"
set "BOSS_ALIVE=1"

:ROOM_ENTER
cls
if %HP% leq 0 goto :GAME_OVER
if %ROOM%==1 (
    set "RNAME=THE CRUMBLING CELLAR"
    set "RDESC=Moss covers the stone walls. A faint draft blows from the North."
)
if %ROOM%==2 (
    set "RNAME=THE GOBLIN ARMORY"
    set "RDESC=Broken shields litter the floor. Weapon racks line the walls."
)
if %ROOM%==3 (
    set "RNAME=THE SUNKEN CRYPT"
    set "RDESC=Ancient stone coffins sit half-submerged in freezing water."
)
if %ROOM%==4 (
    set "RNAME=THE DRAGON'S SANCTUM"
    set "RDESC=Mountains of gold glisten beneath a massive iron exit gate!"
)

:MAIN_HUD
cls
echo ====================================================================
echo  LOCATION: %RNAME%  [Room %ROOM% of 4]
echo ====================================================================
echo  HP: %HP%/%MAX_HP%  ^|  WEAPON: %WEAPON% (ATK %ATK%)  ^|  POTIONS: %POTIONS%  ^|  GOLD: %GOLD%
echo ====================================================================
echo.
echo  %RDESC%
echo.
echo  What will you do?
echo   [1] Search the room for loot or monsters
echo   [2] Drink a Healing Potion (+35 HP)
if %ROOM% lss 4 (
    echo   [3] Advance North to Room %ROOM%+1
) else (
    echo   [3] Challenge the Dungeon Dragon!
)
if %ROOM% gtr 1 (
    echo   [4] Retreat South to previous room
) else (
    echo   [4] Rest by the torches (+10 HP)
)
echo   [5] Quit Game
echo.
choice /c 12345 /n /m "Choose action (1-5): "

if errorlevel 5 goto :TITLE_SCREEN
if errorlevel 4 goto :ACTION_FOUR
if errorlevel 3 goto :ACTION_THREE
if errorlevel 2 goto :DRINK_POTION
if errorlevel 1 goto :SEARCH_ROOM

:DRINK_POTION
echo.
if %POTIONS% leq 0 (
    echo  [!] Your potion pouch is empty!
    timeout /t 2 >nul
    goto :MAIN_HUD
)
set /a POTIONS-=1
set /a HP+=35
if %HP% gtr %MAX_HP% set /a HP=%MAX_HP%
echo  [+] You drink a crimson potion. Restored to %HP% HP!
timeout /t 2 >nul
goto :MAIN_HUD

:ACTION_FOUR
echo.
if %ROOM% gtr 1 (
    set /a ROOM-=1
    echo  You slip back into the previous chamber...
    timeout /t 1 >nul
    goto :ROOM_ENTER
) else (
    set /a HP+=10
    if %HP% gtr %MAX_HP% set /a HP=%MAX_HP%
    echo  You rest briefly by the warm torches (+10 HP).
    timeout /t 2 >nul
    goto :MAIN_HUD
)

:ACTION_THREE
echo.
if %ROOM% lss 4 (
    set /a ROOM+=1
    echo  You push open the heavy iron door and step forward...
    timeout /t 1 >nul
    goto :ROOM_ENTER
) else (
    goto :BOSS_FIGHT
)

:SEARCH_ROOM
echo.
set /a ROLL=%random% %% 100 + 1

if %ROLL% leq 45 (
    :: Encounter a random monster
    if %ROOM%==1 (
        set "MNAME=Giant Sewer Rat"
        set /a MHP=28
        set /a MATK=7
        set /a MGP=15
    )
    if %ROOM%==2 (
        set "MNAME=Goblin Scavenger"
        set /a MHP=42
        set /a MATK=11
        set /a MGP=30
    )
    if %ROOM%==3 (
        set "MNAME=Crypt Skeleton"
        set /a MHP=55
        set /a MATK=15
        set /a MGP=45
    )
    if %ROOM%==4 (
        set "MNAME=Drake Hatchling"
        set /a MHP=65
        set /a MATK=18
        set /a MGP=60
    )
    echo  [!] AMBUSH! A %MNAME% leaps out from the shadows!
    timeout /t 2 >nul
    goto :COMBAT_LOOP
)

if %ROLL% leq 75 (
    :: Find Gold or Potion
    set /a FOUND_GOLD=%random% %% 25 + 10
    set /a GOLD+=%FOUND_GOLD%
    echo  [$] You pry open an old chest and find %FOUND_GOLD% Gold!
    if %ROLL% gtr 62 (
        set /a POTIONS+=1
        echo  [+] You also found a Healing Potion inside!
    )
    timeout /t 2 >nul
    goto :MAIN_HUD
)

if %ROLL% leq 90 (
    :: Weapon Upgrade
    if %ROOM%==2 if %ATK% lss 20 (
        set "WEAPON=Steel Broadsword"
        set /a ATK=20
        echo  [*] JACKPOT! You pull a gleaming Steel Broadsword from a rack! (ATK 20)
        timeout /t 2 >nul
        goto :MAIN_HUD
    )
    if %ROOM% geq 3 if %ATK% lss 28 (
        set "WEAPON=Runed Dragonblade"
        set /a ATK=28
        echo  [*] LEGENDARY FIND! You claim the Runed Dragonblade! (ATK 28)
        timeout /t 2 >nul
        goto :MAIN_HUD
    )
    set /a POTIONS+=1
    echo  [+] You find a hidden alcove containing a Healing Potion!
    timeout /t 2 >nul
    goto :MAIN_HUD
)

echo  You search every corner, but find only dust and cobwebs.
timeout /t 2 >nul
goto :MAIN_HUD

:COMBAT_LOOP
cls
echo ====================================================================
echo  COMBAT: YOU vs. %MNAME%
echo ====================================================================
echo  YOUR HP: %HP%/%MAX_HP%   ^|   %MNAME% HP: %MHP%   ^|   POTIONS: %POTIONS%
echo ====================================================================
echo.
echo   [1] Slash with %WEAPON%
echo   [2] Heavy Strike (High damage, 35%% chance to miss)
echo   [3] Drink Healing Potion (+35 HP)
echo   [4] Attempt to Flee
echo.
choice /c 1234 /n /m "Battle command (1-4): "

if errorlevel 4 goto :FLEE_CHECK
if errorlevel 3 goto :COMBAT_POTION
if errorlevel 2 goto :HEAVY_ATTACK
if errorlevel 1 goto :NORMAL_ATTACK

:NORMAL_ATTACK
set /a DMG=%random% %% 6 + %ATK% - 2
set /a MHP-=%DMG%
echo.
echo  ^> You slash the %MNAME% for %DMG% damage!
goto :CHECK_MONSTER

:HEAVY_ATTACK
set /a HIT_ROLL=%random% %% 100 + 1
echo.
if %HIT_ROLL% leq 35 (
    echo  ^> You swing wildly and MISS!
) else (
    set /a DMG=%ATK% + %random% %% 10 + 6
    set /a MHP-=%DMG%
    echo  ^> CRITICAL CLEAVE! You smash the %MNAME% for %DMG% damage!
)
goto :CHECK_MONSTER

:COMBAT_POTION
echo.
if %POTIONS% leq 0 (
    echo  [!] No potions left! You waste a turn fumbling in your bag!
) else (
    set /a POTIONS-=1
    set /a HP+=35
    if %HP% gtr %MAX_HP% set /a HP=%MAX_HP%
    echo  [+] You gulp a potion and recover to %HP% HP!
)
goto :MONSTER_TURN

:FLEE_CHECK
set /a FLEE=%random% %% 100 + 1
echo.
if %FLEE% leq 60 (
    echo  You successfully dodge past the %MNAME% and escape!
    timeout /t 2 >nul
    goto :MAIN_HUD
) else (
    echo  [!] The %MNAME% blocks your escape!
    goto :MONSTER_TURN
)

:CHECK_MONSTER
if %MHP% leq 0 (
    set /a GOLD+=%MGP%
    echo.
    echo  *** VICTORY! The %MNAME% collapses! (+%MGP% Gold) ***
    if "%MNAME%"=="IGNIS THE DUNGEON DRAGON" (
        timeout /t 2 >nul
        goto :VICTORY_SCREEN
    )
    timeout /t 2 >nul
    goto :MAIN_HUD
)

:MONSTER_TURN
set /a MDMG=%random% %% 5 + %MATK% - 2
if %MDMG% lss 2 set /a MDMG=2
set /a HP-=%MDMG%
echo  ^< The %MNAME% strikes back for %MDMG% damage!
timeout /t 2 >nul
if %HP% leq 0 goto :GAME_OVER
goto :COMBAT_LOOP

:BOSS_FIGHT
set "MNAME=IGNIS THE DUNGEON DRAGON"
set /a MHP=130
set /a MATK=22
set /a MGP=500
cls
color 0C
echo ====================================================================
echo  WARNING: BOSS ENCOUNTER!
echo ====================================================================
echo.
echo  The ground shakes as IGNIS THE DUNGEON DRAGON unfurls its wings,
echo  blocking the iron exit gate with a roar of scorching fire!
echo.
pause
color 0A
goto :COMBAT_LOOP

:GAME_OVER
cls
color 0C
echo ====================================================================
echo    ____    _    __  __ _____    _____     _______ ____  
echo   / ___^|  / \  ^|  \/  ^| ____^|  / _ \ \   / / ____^|  _ \ 
echo  ^| ^|  _  / _ \ ^| ^|\/^| ^|  _^|   ^| ^| ^| \ \ / /  _^| ^| ^|_) ^|
echo  ^| ^|_^| ^|/ ___ \^| ^|  ^| ^| ^|___  ^| ^|_^| ^|\ V / ^|___^|  _ ^< 
echo   \____/_/   \_\_^|  ^|_^|_____^|  \___/  \_/  ^|_____^|_^| \_\
echo ====================================================================
echo.
echo  You fell in %RNAME% with %GOLD% Gold.
echo.
pause
color 0A
goto :TITLE_SCREEN

:VICTORY_SCREEN
cls
color 0E
echo ====================================================================
echo  __     _____ ____ _____ ___  ______   ___ 
echo  \ \   / /_ _/ ___^|_   _/ _ \^|  _ \ \ / / ^|
echo   \ \ / / ^| ^| ^|     ^| ^|^| ^| ^| ^| ^|_) \ V /^| ^|
echo    \ V /  ^| ^| ^|___  ^| ^|^| ^|_^| ^|  _ ^< ^| ^| ^|^_^|
echo     \_/  ^|___\____^| ^|_^| \___/^|_^| \_\|^_^| (_)
echo ====================================================================
echo.
echo  With a final blow from your %WEAPON%, Ignis crashes down!
echo  You unlock the iron gate and step into the sunlight!
echo.
echo  FINAL SCORE: %GOLD% Gold  ^|  Remaining HP: %HP%/%MAX_HP%
echo.
pause
color 0A
goto :TITLE_SCREEN
