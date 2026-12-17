#!/usr/bin/env bash
# DESC: Classic 1990s terminal dungeon crawler built in pure Linux Bash!
# DESC: Explore 4 dangerous rooms, fight monsters, collect gold and potions, and defeat the Dragon Boss to escape.

GREEN='\033[1;32m'
RED='\033[1;31m'
YELLOW='\033[1;33m'
CYAN='\033[1;36m'
RESET='\033[0m'

title_screen() {
    while true; do
        clear
        echo -e "${GREEN}===================================================================="
        echo '   ____  _   _ _   _  ____ _____ ___  _   _    ___  ____  '
        echo '  |  _ \| | | | \ | |/ ___| ____/ _ \| \ | |  / _ \| ___| '
        echo '  | | | | | | |  \| | |  _|  _|| | | |  \| | | (_) |___ \ '
        echo '  | |_| | |_| | |\  | |_| | |__| |_| | |\  |  \__, |___) |'
        echo '  |____/ \___/|_| \_|\____|_____\___/|_| \_|    /_/|____/ '
        echo ""
        echo "               *** LINUX TERMINAL EDITION v1.0 ***"
        echo -e "====================================================================${RESET}"
        echo ""
        echo "  You awaken in a damp torch-lit dungeon with a rusty shortsword."
        echo "  Defeat Ignis the Dungeon Dragon in Room 4 to claim the exit key!"
        echo ""
        echo "  [1] Start New Quest"
        echo "  [2] Quit to KRiLL"
        echo ""
        read -rsn1 -p "  Select option (1-2): " opt
        echo ""
        case "$opt" in
            1) init_game ;;
            2) exit 0 ;;
        esac
    done
}

init_game() {
    HP=100
    MAX_HP=100
    ATK=14
    POTIONS=2
    GOLD=0
    ROOM=1
    WEAPON="Rusty Shortsword"
    main_hud
}

main_hud() {
    while true; do
        [ "$HP" -le 0 ] && game_over

        case "$ROOM" in
            1) RNAME="THE CRUMBLING CELLAR"; RDESC="Moss covers the stone walls. A faint draft blows from the North." ;;
            2) RNAME="THE GOBLIN ARMORY"; RDESC="Broken shields litter the floor. Weapon racks line the walls." ;;
            3) RNAME="THE SUNKEN CRYPT"; RDESC="Ancient stone coffins sit half-submerged in freezing water." ;;
            4) RNAME="THE DRAGON'S SANCTUM"; RDESC="Mountains of gold glisten beneath a massive iron exit gate!" ;;
        esac

        clear
        echo -e "${CYAN}===================================================================="
        echo "  LOCATION: $RNAME  [Room $ROOM of 4]"
        echo "===================================================================="
        echo -e "  HP: ${GREEN}$HP/$MAX_HP${CYAN}  |  WEAPON: $WEAPON (ATK $ATK)  |  POTIONS: $POTIONS  |  GOLD: ${YELLOW}$GOLD${CYAN}"
        echo -e "====================================================================${RESET}"
        echo ""
        echo "  $RDESC"
        echo ""
        echo "  What will you do?"
        echo "   [1] Search the room for loot or monsters"
        echo "   [2] Drink a Healing Potion (+35 HP)"
        if [ "$ROOM" -lt 4 ]; then
            echo "   [3] Advance North to Room $((ROOM + 1))"
        else
            echo -e "   [3] ${RED}Challenge the Dungeon Dragon!${RESET}"
        fi
        if [ "$ROOM" -gt 1 ]; then
            echo "   [4] Retreat South to previous room"
        else
            echo "   [4] Rest by the torches (+10 HP)"
        fi
        echo "   [5] Quit to Title"
        echo ""
        read -rsn1 -p "  Choose action (1-5): " act
        echo ""

        case "$act" in
            1) search_room ;;
            2)
                if [ "$POTIONS" -le 0 ]; then
                    echo -e "\n  ${RED}[!] Your potion pouch is empty!${RESET}"
                else
                    POTIONS=$((POTIONS - 1))
                    HP=$((HP + 35))
                    [ "$HP" -gt "$MAX_HP" ] && HP=$MAX_HP
                    echo -e "\n  ${GREEN}[+] You drink a crimson potion. Restored to $HP HP!${RESET}"
                fi
                sleep 1.5
                ;;
            3)
                if [ "$ROOM" -lt 4 ]; then
                    ROOM=$((ROOM + 1))
                    echo -e "\n  You push open the heavy iron door and step forward..."
                    sleep 1
                else
                    boss_fight
                fi
                ;;
            4)
                if [ "$ROOM" -gt 1 ]; then
                    ROOM=$((ROOM - 1))
                    echo -e "\n  You slip back into the previous chamber..."
                    sleep 1
                else
                    HP=$((HP + 10))
                    [ "$HP" -gt "$MAX_HP" ] && HP=$MAX_HP
                    echo -e "\n  ${GREEN}You rest briefly by the warm torches (+10 HP).${RESET}"
                    sleep 1.5
                fi
                ;;
            5) return ;;
        esac
    done
}

search_room() {
    ROLL=$((RANDOM % 100 + 1))
    echo ""
    if [ "$ROLL" -le 45 ]; then
        case "$ROOM" in
            1) MNAME="Giant Sewer Rat"; MHP=28; MATK=7; MGP=15 ;;
            2) MNAME="Goblin Scavenger"; MHP=42; MATK=11; MGP=30 ;;
            3) MNAME="Crypt Skeleton"; MHP=55; MATK=15; MGP=45 ;;
            4) MNAME="Drake Hatchling"; MHP=65; MATK=18; MGP=60 ;;
        esac
        echo -e "  ${RED}[!] AMBUSH! A $MNAME leaps out from the shadows!${RESET}"
        sleep 1.5
        combat_loop
    elif [ "$ROLL" -le 75 ]; then
        FOUND_GOLD=$((RANDOM % 25 + 10))
        GOLD=$((GOLD + FOUND_GOLD))
        echo -e "  ${YELLOW}[$] You pry open an old chest and find $FOUND_GOLD Gold!${RESET}"
        if [ "$ROLL" -gt 62 ]; then
            POTIONS=$((POTIONS + 1))
            echo -e "  ${GREEN}[+] You also found a Healing Potion inside!${RESET}"
        fi
        sleep 2
    elif [ "$ROLL" -le 90 ]; then
        if [ "$ROOM" -eq 2 ] && [ "$ATK" -lt 20 ]; then
            WEAPON="Steel Broadsword"
            ATK=20
            echo -e "  ${CYAN}[*] JACKPOT! You pull a gleaming Steel Broadsword from a rack! (ATK 20)${RESET}"
        elif [ "$ROOM" -ge 3 ] && [ "$ATK" -lt 28 ]; then
            WEAPON="Runed Dragonblade"
            ATK=28
            echo -e "  ${CYAN}[*] LEGENDARY FIND! You claim the Runed Dragonblade! (ATK 28)${RESET}"
        else
            POTIONS=$((POTIONS + 1))
            echo -e "  ${GREEN}[+] You find a hidden alcove containing a Healing Potion!${RESET}"
        fi
        sleep 2
    else
        echo "  You search every corner, but find only dust and cobwebs."
        sleep 1.5
    fi
}
combat_loop() {
    while true; do
        clear
        echo -e "${RED}===================================================================="
        echo "  COMBAT: YOU vs. $MNAME"
        echo "===================================================================="
        echo -e "  YOUR HP: ${GREEN}$HP/$MAX_HP${RED}   |   $MNAME HP: $MHP   |   POTIONS: $POTIONS"
        echo -e "====================================================================${RESET}"
        echo ""
        echo "   [1] Slash with $WEAPON"
        echo "   [2] Heavy Strike (High damage, 35% chance to miss)"
        echo "   [3] Drink Healing Potion (+35 HP)"
        echo "   [4] Attempt to Flee"
        echo ""
        read -rsn1 -p "  Battle command (1-4): " cmd
        echo ""

        case "$cmd" in
            1)
                DMG=$((RANDOM % 6 + ATK - 2))
                MHP=$((MHP - DMG))
                echo -e "\n  ${GREEN}> You slash the $MNAME for $DMG damage!${RESET}"
                ;;
            2)
                HIT=$((RANDOM % 100 + 1))
                if [ "$HIT" -le 35 ]; then
                    echo -e "\n  ${YELLOW}> You swing wildly and MISS!${RESET}"
                else
                    DMG=$((ATK + RANDOM % 10 + 6))
                    MHP=$((MHP - DMG))
                    echo -e "\n  ${CYAN}> CRITICAL CLEAVE! You smash the $MNAME for $DMG damage!${RESET}"
                fi
                ;;
            3)
                if [ "$POTIONS" -le 0 ]; then
                    echo -e "\n  ${RED}[!] No potions left! You waste a turn fumbling in your bag!${RESET}"
                else
                    POTIONS=$((POTIONS - 1))
                    HP=$((HP + 35))
                    [ "$HP" -gt "$MAX_HP" ] && HP=$MAX_HP
                    echo -e "\n  ${GREEN}[+] You gulp a potion and recover to $HP HP!${RESET}"
                fi
                ;;
            4)
                FLEE=$((RANDOM % 100 + 1))
                if [ "$FLEE" -le 60 ]; then
                    echo -e "\n  You successfully dodge past the $MNAME and escape!"
                    sleep 1.5
                    return
                else
                    echo -e "\n  ${RED}[!] The $MNAME blocks your escape!${RESET}"
                fi
                ;;
            *) continue ;;
        esac

        if [ "$MHP" -le 0 ]; then
            GOLD=$((GOLD + MGP))
            echo -e "\n  ${YELLOW}*** VICTORY! The $MNAME collapses! (+$MGP Gold) ***${RESET}"
            sleep 2
            if [ "$MNAME" = "IGNIS THE DUNGEON DRAGON" ]; then
                victory_screen
            fi
            return
        fi

        MDMG=$((RANDOM % 5 + MATK - 2))
        [ "$MDMG" -lt 2 ] && MDMG=2
        HP=$((HP - MDMG))
        echo -e "  ${RED}< The $MNAME strikes back for $MDMG damage!${RESET}"
        sleep 1.5
        [ "$HP" -le 0 ] && game_over
    done
}

boss_fight() {
    MNAME="IGNIS THE DUNGEON DRAGON"
    MHP=130
    MATK=22
    MGP=500
    clear
    echo -e "${RED}===================================================================="
    echo "  WARNING: BOSS ENCOUNTER!"
    echo "===================================================================="
    echo ""
    echo "  The ground shakes as IGNIS THE DUNGEON DRAGON unfurls its wings,"
    echo "  blocking the iron exit gate with a roar of scorching fire!"
    echo -e "====================================================================${RESET}"
    echo ""
    read -rsn1 -p "  Press any key to draw your weapon..."
    combat_loop
}

game_over() {
    clear
    echo -e "${RED}===================================================================="
    echo '    ____    _    __  __ _____    _____     _______ ____  '
    echo '   / ___|  / \  |  \/  | ____|  / _ \ \   / / ____|  _ \ '
    echo '  | |  _  / _ \ | |\/| |  _|   | | | \ \ / /  _| | |_) |'
    echo '  | |_| |/ ___ \| |  | | |___  | |_| |\ V /| |___|  _ < '
    echo '   \____/_/   \_\_|  |_|_____|  \___/  \_/ |_____|_| \_\\'
    echo "===================================================================="
    echo ""
    echo "  You fell in $RNAME with $GOLD Gold."
    echo -e "====================================================================${RESET}"
    echo ""
    read -rsn1 -p "  Press any key to return to title..."
    title_screen
}

victory_screen() {
    clear
    echo -e "${YELLOW}===================================================================="
    echo '  __     _____ ____ _____ ___  ______   ___ '
    echo '  \ \   / /_ _/ ___|_   _/ _ \|  _ \ \ / / |'
    echo '   \ \ / / | | |     | || | | | |_) \ V /| |'
    echo '    \ V /  | | |___  | || |_| |  _ < | | |_|'
    echo '     \_/  |___\____| |_| \___/|_| \_\|_| (_)'
    echo "===================================================================="
    echo ""
    echo "  With a final blow from your $WEAPON, Ignis crashes down!"
    echo "  You unlock the iron gate and step into the sunlight!"
    echo ""
    echo "  FINAL SCORE: $GOLD Gold  |  Remaining HP: $HP/$MAX_HP"
    echo -e "====================================================================${RESET}"
    echo ""
    read -rsn1 -p "  Press any key to return to title..."
    title_screen
}

title_screen
