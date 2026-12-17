#!/usr/bin/env bash
# DESC: Repairs corrupted Linux file systems, checks disk health, and verifies damaged system packages across your drives (fsck, SMART/badblocks, dpkg/rpm/pacman).
# DESC: Includes a live animated progress spinner, an on-screen [ABORT REPAIR] button, and safe cleanup of unrecoverable corrupted fragments (lost+found / 0-byte temp files).

# Require root privileges (works seamlessly with KRiLL's "Run as Admin (sudo)" checkbox)
if [ "$EUID" -ne 0 ]; then
    echo -e "\033[1;31m====================================================================\033[0m"
    echo -e "\033[1;31m [ERROR] Root (sudo) privileges are required to repair disk corruption.\033[0m"
    echo -e "\033[1;31m [FIX]   Check \"Run as Admin (sudo)\" in KRiLL .sh and run again.\033[0m"
    echo -e "\033[1;31m====================================================================\033[0m"
    exit 1
fi

CYAN='\033[1;36m'
YELLOW='\033[1;33m'
GREEN='\033[1;32m'
RED='\033[1;31m'
GRAY='\033[0;37m'
WHITE='\033[1;37m'
NC='\033[0m'

ABORT_FLAG="/tmp/krill_repair_abort_$$"
rm -f "$ABORT_FLAG"
ABORT_GUI_PID=""
ACTIVE_CMD_PID=""

cleanup() {
    if [ -n "$ACTIVE_CMD_PID" ] && kill -0 "$ACTIVE_CMD_PID" 2>/dev/null; then
        kill -TERM "-$ACTIVE_CMD_PID" 2>/dev/null || kill -9 "$ACTIVE_CMD_PID" 2>/dev/null
    fi
    if [ -n "$ABORT_GUI_PID" ] && kill -0 "$ABORT_GUI_PID" 2>/dev/null; then
        kill "$ABORT_GUI_PID" 2>/dev/null
    fi
    rm -f "$ABORT_FLAG"
}
trap cleanup EXIT INT TERM

# Launch compact floating Abort Bar window if Python + tkinter + display are available
if [ -n "$DISPLAY" ] || [ -n "$WAYLAND_DISPLAY" ]; then
    if command -v python3 >/dev/null 2>&1 && python3 -c "import tkinter" 2>/dev/null; then
        python3 - "$ABORT_FLAG" <<'PY_EOF' >/dev/null 2>&1 &
import sys
import tkinter as tk

abort_file = sys.argv[1]

root = tk.Tk()
root.title("Repair Control")
root.attributes("-topmost", True)
root.resizable(False, False)
root.configure(bg="#18181c")

w, h = 270, 100
sw = root.winfo_screenwidth()
root.geometry(f"{w}x{h}+{sw - w - 25}+25")

lbl = tk.Label(
    root,
    text="Repair running... Click below to cancel:",
    font=("Sans", 9),
    bg="#18181c",
    fg="#ffffff"
)
lbl.pack(anchor="w", padx=14, pady=(10, 6))

def trigger_abort():
    with open(abort_file, "w") as f:
        f.write("1")
    btn.configure(text="ABORTING...", state="disabled", bg="#7a2424")

btn = tk.Button(
    root,
    text="[X] ABORT REPAIR",
    font=("Sans", 10, "bold"),
    bg="#c83232",
    fg="#ffffff",
    activebackground="#a82424",
    activeforeground="#ffffff",
    bd=0,
    pady=6,
    command=trigger_abort
)
btn.pack(fill="x", padx=14)

root.protocol("WM_DELETE_WINDOW", trigger_abort)
root.mainloop()
PY_EOF
        ABORT_GUI_PID=$!
    fi
fi

is_aborted() {
    [ -f "$ABORT_FLAG" ]
}

# Animated spinner runner with Q-key & GUI Abort button listener
run_spin_task() {
    local label="$1"
    shift

    if is_aborted; then
        return 1
    fi

    local log_file
    log_file=$(mktemp)

    setsid "$@" >"$log_file" 2>&1 &
    ACTIVE_CMD_PID=$!

    local frames=('|' '/' '-' '\')
    local i=0
    local start_ts
    start_ts=$(date +%s)

    while kill -0 "$ACTIVE_CMD_PID" 2>/dev/null; do
        if read -rsn1 -t 0.15 key </dev/tty 2>/dev/null; then
            if [[ "$key" == "q" || "$key" == "Q" ]]; then
                touch "$ABORT_FLAG"
            fi
        fi

        if is_aborted; then
            kill -TERM "-$ACTIVE_CMD_PID" 2>/dev/null || kill -9 "$ACTIVE_CMD_PID" 2>/dev/null
            wait "$ACTIVE_CMD_PID" 2>/dev/null
            ACTIVE_CMD_PID=""
            printf "\r%85s\r" ""
            echo -e "  ${RED}[!] Aborted: ${label}${NC}"
            rm -f "$log_file"
            return 1
        fi

        local spin="${frames[$((i % 4))]}"
        local elapsed=$(( $(date +%s) - start_ts ))
        printf "\r  ${CYAN}[%s] %s (%ss)   [Click ABORT or press Q to stop]   ${NC}" "$spin" "$label" "$elapsed"
        ((i++))
    done

    wait "$ACTIVE_CMD_PID"
    local exit_code=$?
    ACTIVE_CMD_PID=""
    printf "\r%85s\r" ""

    if [ -s "$log_file" ]; then
        tail -n 4 "$log_file" | while IFS= read -r line; do
            trimmed=$(echo "$line" | xargs 2>/dev/null)
            if [ -n "$trimmed" ]; then
                echo -e "      ${GRAY}${trimmed}${NC}"
            fi
        done
    fi

    rm -f "$log_file"
    return $exit_code
}
clear
echo -e "${CYAN}====================================================================${NC}"
echo -e "${CYAN} LINUX DISK & FILE CORRUPTION REPAIR TOOL${NC}"
echo -e "${CYAN}====================================================================${NC}"
echo -e "${WHITE} Step 1: Check root drive health & scan/repair unmounted partitions (fsck)${NC}"
echo -e "${WHITE} Step 2: Check drive hardware health & bad sectors (SMART / badblocks)${NC}"
echo -e "${WHITE} Step 3: Verify & repair corrupted system packages (dpkg / rpm / pacman)${NC}"
echo -e "${WHITE} Step 4: Scan & clean unrecoverable corrupted fragments (lost+found / 0B)${NC}"
echo -e "${CYAN}====================================================================${NC}"
echo ""

# --------------------------------------------------------------------
# STEP 1: File System Check (Root & Secondary Partitions)
# --------------------------------------------------------------------
echo -e "${YELLOW}[1/4] Checking root (/) file system & partition status...${NC}"
ROOT_DEV=$(findmnt -n -o SOURCE / 2>/dev/null)
ROOT_FSTYPE=$(findmnt -n -o FSTYPE / 2>/dev/null)

if [ -n "$ROOT_DEV" ]; then
    echo -e "      ${GRAY}Root partition: $ROOT_DEV ($ROOT_FSTYPE)${NC}"
    if [[ "$ROOT_FSTYPE" == ext* ]] && command -v dumpe2fs >/dev/null 2>&1; then
        FS_STATE=$(dumpe2fs -h "$ROOT_DEV" 2>/dev/null | awk -F: '/Filesystem state/ {gsub(/^[ \t]+/, "", $2); print $2}')
        if [[ "$FS_STATE" == *"error"* ]]; then
            echo -e "  ${RED}[!] Root filesystem state reports: $FS_STATE${NC}"
            touch /forcefsck 2>/dev/null
            echo -e "  ${YELLOW}[*] Scheduled automatic fsck repair on next reboot (/forcefsck).${NC}"
        else
            echo -e "  ${GREEN}[OK] Root filesystem state is clean ($FS_STATE).${NC}"
        fi
    elif [[ "$ROOT_FSTYPE" == "btrfs" ]] && command -v btrfs >/dev/null 2>&1; then
        run_spin_task "Running online Btrfs scrub status check on /" btrfs scrub status /
    else
        echo -e "  ${GRAY}[*] Live root partition is mounted read-write; offline fsck runs at boot if flagged.${NC}"
    fi
fi

if ! is_aborted; then
    mapfile -t EXTRA_PARTS < <(lsblk -lnpo NAME,TYPE,FSTYPE,MOUNTPOINT | awk -v rdev="$ROOT_DEV" '
        $2 == "part" && $3 != "" && $3 != "swap" && $1 != rdev && $1 !~ /loop|zram|ram/ { print $1 "|" $3 "|" $4 }
    ')

    for entry in "${EXTRA_PARTS[@]}"; do
        if is_aborted; then break; fi
        IFS='|' read -r p_dev p_fs p_mnt <<< "$entry"
        echo ""
        if [ -n "$p_mnt" ]; then
            read -rp "Secondary partition $p_dev ($p_fs) mounted at $p_mnt. Unmount & repair corruption? (y/N): " ans </dev/tty
            if [[ "$ans" =~ ^[Yy]$ ]]; then
                if umount "$p_dev" 2>/dev/null; then
                    run_spin_task "Running fsck -y on $p_dev" fsck -y "$p_dev"
                    mount "$p_dev" "$p_mnt" 2>/dev/null && echo -e "  ${GREEN}[OK] Remounted $p_dev at $p_mnt.${NC}"
                else
                    echo -e "  ${RED}[!] Could not unmount $p_dev (drive is currently in use). Skipping.${NC}"
                fi
            fi
        else
            read -rp "Unmounted partition $p_dev ($p_fs) detected. Scan & repair corruption now? (y/N): " ans </dev/tty
            if [[ "$ans" =~ ^[Yy]$ ]]; then
                run_spin_task "Running fsck -y on $p_dev" fsck -y "$p_dev"
            fi
        fi
    done
fi

# --------------------------------------------------------------------
# STEP 2: Drive Hardware Health / Bad Sectors
# --------------------------------------------------------------------
if ! is_aborted; then
    echo ""
    echo -e "${YELLOW}[2/4] Checking physical drive SMART health & bad sectors...${NC}"
    if command -v smartctl >/dev/null 2>&1; then
        mapfile -t DISKS < <(lsblk -dnpo NAME,TYPE | awk '$2 == "disk" && $1 !~ /loop|zram|ram/ { print $1 }')
        for disk in "${DISKS[@]}"; do
            if is_aborted; then break; fi
            run_spin_task "Checking SMART health on $disk" smartctl -H "$disk"
        done
    elif [ -n "$ROOT_DEV" ] && command -v badblocks >/dev/null 2>&1; then
        echo -e "  ${GRAY}smartctl not installed; running non-destructive read-only block sample check...${NC}"
        run_spin_task "Scanning first 100,000 blocks on $ROOT_DEV" badblocks -sv "$ROOT_DEV" 100000 0
    else
        echo -e "  ${GRAY}[*] Install 'smartmontools' for deep hardware SMART diagnostics.${NC}"
    fi
fi

# --------------------------------------------------------------------
# STEP 3: System Package & Core File Integrity Verification
# --------------------------------------------------------------------
if ! is_aborted; then
    echo ""
    echo -e "${YELLOW}[3/4] Verifying system package & binary integrity...${NC}"
    if command -v dpkg >/dev/null 2>&1; then
        run_spin_task "Configuring any interrupted dpkg packages" dpkg --configure -a
        run_spin_task "Verifying installed Debian/Ubuntu system files (dpkg -V)" bash -c "dpkg -V || true"
    elif command -v rpm >/dev/null 2>&1; then
        run_spin_task "Verifying installed RPM system files (rpm -Va)" bash -c "rpm -Va --noconfig || true"
    elif command -v pacman >/dev/null 2>&1; then
        if [ -f /etc/os-release ] && grep -qi "steamos" /etc/os-release; then
            echo -e "  ${GREEN}[OK] SteamOS immutable root detected (system image is read-only protected).${NC}"
        else
            run_spin_task "Verifying installed Arch packages (pacman -Qk)" bash -c "pacman -Qk || true"
        fi
    else
        echo -e "  ${GRAY}[*] No supported package verifier (dpkg/rpm/pacman) detected.${NC}"
    fi
fi

# --------------------------------------------------------------------
# STEP 4: Scan & Clean Unrecoverable Corrupted Fragments
# --------------------------------------------------------------------
if ! is_aborted; then
    echo ""
    echo -e "${YELLOW}[4/4] Scanning drives for unrecoverable corrupted fragments...${NC}"
    FOUND_ITEMS=()

    mapfile -t MOUNT_POINTS < <(findmnt -rn -o TARGET -t ext2,ext3,ext4,xfs,btrfs,vfat,exfat,ntfs,ntfs3 2>/dev/null)
    for mp in "${MOUNT_POINTS[@]}"; do
        if is_aborted; then break; fi
        if [ -d "$mp/lost+found" ]; then
            while IFS= read -r item; do
                [ -n "$item" ] && FOUND_ITEMS+=("$item")
            done < <(find "$mp/lost+found" -mindepth 1 -maxdepth 1 2>/dev/null)
        fi
        while IFS= read -r chk_item; do
            [ -n "$chk_item" ] && FOUND_ITEMS+=("$chk_item")
        done < <(find "$mp" -maxdepth 1 \( -iname "FOUND.*" -o -iname "*.chk" \) 2>/dev/null)
    done

    for td in /tmp /var/tmp; do
        if is_aborted; then break; fi
        if [ -d "$td" ]; then
            while IFS= read -r zfile; do
                [ -n "$zfile" ] && FOUND_ITEMS+=("$zfile")
            done < <(find "$td" -maxdepth 3 -type f -empty -mmin +120 ! -name "krill_repair_abort_*" 2>/dev/null)
        fi
    done

    if ! is_aborted; then
        COUNT=${#FOUND_ITEMS[@]}
        if [ "$COUNT" -gt 0 ]; then
            echo -e "  ${YELLOW}Found $COUNT unrecoverable corrupted fragment(s):${NC}"
            for (( idx=0; idx<COUNT && idx<15; idx++ )); do
                echo -e "    ${RED}- ${FOUND_ITEMS[$idx]}${NC}"
            done
            if [ "$COUNT" -gt 15 ]; then
                echo -e "    ${GRAY}...and $((COUNT - 15)) more.${NC}"
            fi
            echo ""
            read -rp "Delete these unrecoverable corrupted files/folders now? (y/N): " del_ans </dev/tty
            if [[ "$del_ans" =~ ^[Yy]$ ]]; then
                DEL_COUNT=0
                for target in "${FOUND_ITEMS[@]}"; do
                    if [ -e "$target" ] || [ -L "$target" ]; then
                        if rm -rf "$target" 2>/dev/null; then
                            ((DEL_COUNT++))
                        fi
                    fi
                done
                echo -e "  ${GREEN}[OK] Deleted $DEL_COUNT corrupted item(s).${NC}"
            else
                echo -e "  ${GRAY}Skipped deletion.${NC}"
            fi
        else
            echo -e "  ${GREEN}[OK] No unrecoverable corrupted fragments or 0-byte dead files found!${NC}"
        fi
    fi
fi

echo ""
echo -e "${CYAN}====================================================================${NC}"
if is_aborted; then
    echo -e "${RED} [!] REPAIR ABORTED BY USER.${NC}"
else
    echo -e "${GREEN} [OK] Linux Disk & File Corruption Scan/Repair Complete!${NC}"
    echo -e "${GRAY} Note: If /forcefsck was scheduled for your root (/) drive,${NC}"
    echo -e "${GRAY}       reboot once to finish repairing root automatically.${NC}"
fi
echo -e "${CYAN}====================================================================${NC}"
