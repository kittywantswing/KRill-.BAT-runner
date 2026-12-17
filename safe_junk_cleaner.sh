#!/usr/bin/env bash
# DESC: Safely cleans unused Linux temp files, thumbnail caches, old logs, apt cache, and 0-byte broken temp files.
# DESC: Also prompts to safely clean leftover temp/corrupted files on a secondary drive without touching media or personal files.

set -u

echo "===================================================================="
echo " SAFE JUNK & CORRUPTED TEMP CLEANER (LINUX EDITION)"
echo "===================================================================="
echo " Targets  : /tmp, /var/tmp, Thumbnail Caches, Old Logs, APT Cache,"
echo "            and 0-byte / abandoned .tmp/.bak/.swp files (>2 hrs old)."
echo " Protected: ~/Documents, ~/Videos, ~/Downloads, MP4s, System binaries."
echo "===================================================================="
echo ""

FREE_BEFORE=$(df -Pm / | awk 'NR==2 {print $4}')

echo "[1/4] Cleaning user thumbnail & crash caches (~/.cache)..."
rm -rf "$HOME/.cache/thumbnails/"* 2>/dev/null || true
rm -rf "$HOME/.local/share/Trash/files/"* 2>/dev/null || true
rm -rf "$HOME/.local/share/Trash/info/"* 2>/dev/null || true

echo "[2/4] Removing abandoned & 0-byte temp files in /tmp and /var/tmp..."
find /tmp /var/tmp -maxdepth 3 -type f \( -size 0 -o -name "*.tmp" -o -name "*.bak" -o -name "*.swp" \) -mmin +120 -delete 2>/dev/null || true

echo "[3/4] Vacuuming old system journal logs & APT package cache..."
if [ "$EUID" -eq 0 ]; then
    journalctl --vacuum-time=7d >/dev/null 2>&1 || true
    command -v apt-get >/dev/null 2>&1 && apt-get clean >/dev/null 2>&1 || true
else
    echo "      (Skipped system journal/apt clean — check 'Run as Admin (sudo)' in KRiLL for full clean)"
fi

echo "[4/4] Scanning user cache for 0-byte corrupted temp files..."
REMOVED=$(find "$HOME/.cache" -type f \( -size 0 -o -name "*.tmp" -o -name "*.temp" \) -mmin +120 -print -delete 2>/dev/null | wc -l)
echo "      Removed $REMOVED abandoned/corrupted cache file(s)."

FREE_AFTER=$(df -Pm / | awk 'NR==2 {print $4}')
RECOVERED=$((FREE_AFTER - FREE_BEFORE))
[ "$RECOVERED" -lt 0 ] && RECOVERED=0

echo ""
echo "===================================================================="
echo " [OK] Main Drive Cleanup Complete! (~${RECOVERED} MB recovered)"
echo "===================================================================="
echo ""

# Detect secondary mounted drives in /media, /mnt, or /run/media
NEXT_MOUNT=$(find /media /mnt /run/media -mindepth 1 -maxdepth 3 -type d 2>/dev/null | while read -r d; do
    mountpoint -q "$d" && echo "$d" && break
done)

if [ -z "$NEXT_MOUNT" ]; then
    echo "[i] No secondary mounted drives detected."
    exit 0
fi

read -rp "Would you like to clean junk/corrupted temp files on your next drive ($NEXT_MOUNT)? (y/N): " CLEAN_NEXT
if [[ ! "$CLEAN_NEXT" =~ ^[Yy]$ ]]; then
    echo "All done! Personal files and MP4s are safe."
    exit 0
fi

read -rp "Press Enter to clean '$NEXT_MOUNT' or type another mount path: " CUSTOM_MNT
[ -n "$CUSTOM_MNT" ] && NEXT_MOUNT="$CUSTOM_MNT"

if [ ! -d "$NEXT_MOUNT" ]; then
    echo "[!] Path '$NEXT_MOUNT' not found. Skipping."
    exit 1
fi

D_BEFORE=$(df -Pm "$NEXT_MOUNT" | awk 'NR==2 {print $4}')
echo ""
echo "Scanning $NEXT_MOUNT for abandoned .tmp, .bak, .chk, and 0-byte temp files..."

D_REMOVED=$(find "$NEXT_MOUNT" -type f \
    ! -path "*/SteamLibrary/*" ! -path "*/steamapps/*" \
    \( -name "*.tmp" -o -name "*.temp" -o -name "*.chk" -o \( -size 0 -a \( -name ".*" -o -name "~*" -o -name "*tmp*" \) \) \) \
    -mmin +120 -print -delete 2>/dev/null | wc -l)

D_AFTER=$(df -Pm "$NEXT_MOUNT" | awk 'NR==2 {print $4}')
D_REC=$((D_AFTER - D_BEFORE))
[ "$D_REC" -lt 0 ] && D_REC=0

echo "[OK] Removed $D_REMOVED junk file(s) on $NEXT_MOUNT (~${D_REC} MB recovered)."
echo "All done! Personal files, MP4s, and games are safe."
