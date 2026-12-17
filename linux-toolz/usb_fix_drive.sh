#!/usr/bin/env bash
# DESC: Clears read-only flags, wipes corrupt ISO/partition tables, and formats a selected USB drive as exFAT.
# DESC: WARNING: Completely erases all data on the target USB drive you choose.

set -u

echo "========================================================"
echo " Linux USB Drive Repair & exFAT Formatter"
echo "========================================================"
echo ""

if [ "$EUID" -ne 0 ]; then
    echo "[!] Root privileges required. Re-running with sudo..."
    exec sudo "$0" "$@"
fi

echo "Connected storage devices:"
echo "--------------------------------------------------------"
lsblk -d -o NAME,SIZE,MODEL,TRAN,RM | grep -E "NAME|usb|1$" || lsblk -d -o NAME,SIZE,MODEL,TRAN
echo "--------------------------------------------------------"
echo ""
read -rp "Enter the USB device name to wipe & format (e.g. sdb): " DEV_NAME

DEV_PATH="/dev/${DEV_NAME#/dev/}"

if [ -z "$DEV_NAME" ] || [ ! -b "$DEV_PATH" ]; then
    echo "[ERROR] Device '$DEV_PATH' does not exist."
    exit 1
fi

# Safety check: refuse to wipe the primary boot/root drive
ROOT_DEV=$(lsblk -no PKNAME "$(findmnt -n -o SOURCE /)" 2>/dev/null)
if [ "$DEV_NAME" = "$ROOT_DEV" ] || [ "$DEV_NAME" = "sda" ] && [ "$ROOT_DEV" = "sda" ]; then
    echo "[BLOCKED] '$DEV_PATH' is your main Linux system drive! Aborting for safety."
    exit 1
fi

echo ""
echo "WARNING: ALL DATA ON $DEV_PATH WILL BE PERMANENTLY ERASED!"
read -rp "Type YES in all caps to continue: " CONFIRM
if [ "$CONFIRM" != "YES" ]; then
    echo "Canceled."
    exit 0
fi

echo ""
echo "[1/4] Unmounting any active partitions on $DEV_PATH..."
for part in "${DEV_PATH}"*; do
    umount "$part" 2>/dev/null || true
done

echo "[2/4] Clearing read-only flags and wiping old partition signatures..."
blockdev --setrw "$DEV_PATH" 2>/dev/null || true
wipefs --all --force "$DEV_PATH" 2>/dev/null || true

echo "[3/4] Creating fresh MBR partition table and primary partition..."
parted -s "$DEV_PATH" mklabel msdos
parted -s "$DEV_PATH" mkpart primary 1MiB 100%
partprobe "$DEV_PATH" 2>/dev/null || true
sleep 1

# Handle both /dev/sdb1 and /dev/mmcblk0p1 naming
PART_PATH="${DEV_PATH}1"
[ ! -b "$PART_PATH" ] && PART_PATH="${DEV_PATH}p1"

echo "[4/4] Formatting $PART_PATH as exFAT (Label: USB_DRIVE)..."
if command -v mkfs.exfat >/dev/null 2>&1; then
    mkfs.exfat -n "USB_DRIVE" "$PART_PATH"
elif command -v mkfs.vfat >/dev/null 2>&1; then
    echo "[!] mkfs.exfat not found (install 'exfatprogs' for exFAT). Formatting as FAT32 instead..."
    mkfs.vfat -F 32 -n "USB_DRIVE" "$PART_PATH"
else
    echo "[ERROR] Neither mkfs.exfat nor mkfs.vfat is installed. Run: sudo apt install exfatprogs dosfstools"
    exit 1
fi

echo ""
echo "========================================================"
echo " [OK] $DEV_PATH has been repaired and formatted!"
echo "========================================================"
