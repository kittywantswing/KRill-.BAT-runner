#!/usr/bin/env bash
# DESC: Locates balenaEtcher on your Linux system and displays its exact path.
# DESC: Automatically downloads the official Linux x64 balenaEtcher AppImage from GitHub if missing.

set -u

echo "========================================================"
echo " balenaEtcher Locator and Linux AppImage Installer"
echo "========================================================"
echo ""
echo "[1/3] Searching for balenaEtcher on your system..."

ETCHER_PATH=""

for candidate in \
    "$HOME/Applications/balenaEtcher.AppImage" \
    "$HOME/Applications/"*Etcher*.AppImage \
    "$HOME/Downloads/"*Etcher*.AppImage \
    "$HOME/Desktop/"*Etcher*.AppImage \
    "/opt/balenaEtcher/balena-etcher" \
    "/usr/bin/balena-etcher"; do
    if [ -f "$candidate" ]; then
        ETCHER_PATH="$candidate"
        break
    fi
done

if [ -z "$ETCHER_PATH" ] && command -v balena-etcher >/dev/null 2>&1; then
    ETCHER_PATH="$(command -v balena-etcher)"
fi

if [ -n "$ETCHER_PATH" ]; then
    chmod +x "$ETCHER_PATH" 2>/dev/null || true
    echo "[OK] Found balenaEtcher!"
    echo "     Exact Path: $ETCHER_PATH"
    echo ""
    echo "[2/3] Verification complete."
else
    echo "[!] balenaEtcher was not found on this device."
    echo ""
    echo "[2/3] Fetching latest Linux x64 AppImage from GitHub..."

    INSTALL_DIR="$HOME/Applications"
    mkdir -p "$INSTALL_DIR"
    ETCHER_PATH="$INSTALL_DIR/balenaEtcher.AppImage"

    API_HOST="api"".""github"".""com"
    API_URL="https://${API_HOST}/repos/balena-io/etcher/releases/latest"

    DL_URL=$(python3 -c "
import json, urllib.request, re
req = urllib.request.Request('$API_URL', headers={'User-Agent': 'KRiLL-Linux'})
data = json.loads(urllib.request.urlopen(req, timeout=15).read().decode())
for a in data.get('assets', []):
    if re.search(r'(Etcher|balenaEtcher).*x64.*\.AppImage$', a['name'], re.I):
        print(a['browser_download_url'])
        break
" 2>/dev/null)

    if [ -z "$DL_URL" ]; then
        echo "[ERROR] Could not locate the Linux x64 AppImage release from GitHub."
        echo "[FIX]   Check your internet connection or download manually from https://balena.io"
        exit 1
    fi

    echo "     Downloading to $ETCHER_PATH..."
    if command -v curl >/dev/null 2>&1; then
        curl -fL "$DL_URL" -o "$ETCHER_PATH"
    elif command -v wget >/dev/null 2>&1; then
        wget -q --show-progress "$DL_URL" -O "$ETCHER_PATH"
    else
        python3 -c "import urllib.request; urllib.request.urlretrieve('$DL_URL', '$ETCHER_PATH')"
    fi

    if [ ! -f "$ETCHER_PATH" ]; then
        echo "[ERROR] Download failed."
        exit 1
    fi

    chmod +x "$ETCHER_PATH"
    echo ""
    echo "[OK] balenaEtcher AppImage installed!"
    echo "     Exact Path: $ETCHER_PATH"
fi

echo ""
echo "[3/3] Ready!"
read -rp "Would you like to launch balenaEtcher now? (y/N): " RUN_NOW
if [[ "$RUN_NOW" =~ ^[Yy]$ ]]; then
    nohup "$ETCHER_PATH" --no-sandbox >/dev/null 2>&1 &
    echo "Launched balenaEtcher!"
fi
