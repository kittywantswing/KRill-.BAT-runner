# KRiLL (v0.3.0) — Windows & Linux Edition

A lightweight, cross-platform graphical script launcher, self-updating GitHub App Store, and utility manager for organizing, describing, downloading, and running `.bat` and `.sh` scripts from one clean interface—with zero third-party dependencies.

---

## What's New in v0.3.0
* **GitHub Self-Auto-Updater:** Automatically checks [`kittywantswing/KRiLL-.BAT-runner`](https://github.com) for newer releases (including pre-releases) on startup or on demand in Settings, downloads the newest build for your OS, and updates automatically.
* **Live System & OS Version Detection:** Displays your exact operating system and version right in the header (e.g., `Windows 11 - 24H2 (Build 26100)` or `SteamOS 3.9.5`).
* **On-Window Vector Krill Emblem:** Features a procedurally drawn Krill fish badge rendered directly inside the main window that updates its ring color live with your chosen theme.
* **Clean `utility/` Folder:** Stores your saved configuration (`krill_settings.ini` / `krill_settings.json`) and custom Krill icon (`krill_icon.ico` / `krill_icon.svg`) inside a dedicated `utility` folder so your root directory stays clutter-free.
* **Dual `.bat` & `.sh` Support on Windows:** The Windows edition can list, read descriptions for, and execute both `.bat` scripts and Linux `.sh` scripts (via Git Bash or WSL if installed).
* **Calmer Accent Color Palette:** Updated preset themes to **Seafoam Mint** (default), **Soft Coral**, **Glow Blue**, **Lavender Mist**, and **Warm Amber**, plus a full **Custom Color** picker.

---

## Features
* **Cross-Platform Native Apps:**
  * **Windows (`KRiLL .bat 0.3.0.exe`):** Compiled directly on your PC using Windows' built-in .NET C# compiler (`csc.exe`) with the custom Krill fish icon baked into the executable—no background Command Prompt window.
  * **Linux (`KRiLL.sh`):** Native Bash + Python `tkinter` GUI that runs out-of-the-box on Linux distros (including SteamOS, Crostini on Chromebooks, Linux Mint, Ubuntu, etc.) with automatic terminal detection.
* **First-Time Setup Wizard:** Greets new users on first launch to choose their theme, accent color, auto-update preferences, and create a Desktop shortcut right away.
* **Built-In Toolz Store & Auto Sync:** Browse, preview descriptions, and download utilities directly from GitHub—or leave **Auto Install / Update** enabled (default) to automatically sync the latest tools whenever KRiLL starts.
* **Built-In Descriptions (`:: DESC:` & `# DESC:`):** Reads custom explanation comments from the top of your scripts (both locally and directly from GitHub before downloading) so you always know what a script does before running it.

---

## Windows Installation & Setup
1. Download `Build_KRiLL_EXE.bat` (or grab the pre-built `KRiLL .bat 0.3.0.exe` from the [Releases](https://github.com) page) and place it in the folder where you want KRiLL installed.
2. If using the builder, double-click `Build_KRiLL_EXE.bat`:
   * It will automatically create the `utility` and `toolz` folders, generate `utility\krill_icon.ico`, and compile **`KRiLL .bat 0.3.0.exe`**.
3. Launch **`KRiLL .bat 0.3.0.exe`** and complete the **First-Time Setup** window.

*(Requires Windows 10 or Windows 11 with .NET Framework 4.x enabled—included by default on Windows).*

---

## Linux Installation & Setup
1. Download `KRiLL.sh` and place it in the folder where you want KRiLL installed.
2. Ensure Python 3 and `tkinter` are installed (included on most distros, or install via `sudo apt install python3 python3-tk`).
3. Open a terminal in that folder, mark it executable, and launch it:
   ```bash
   chmod +x KRiLL.sh && ./KRiLL.sh
   ```
4. Complete the **First-Time Setup** window (you can also click **Create Desktop Shortcut** in Settings to generate a `KRiLL.desktop` launcher with the vector Krill SVG icon).

---

## Included Official Toolz
Available directly inside the **Toolz Store**:
* **`Safe_Junk_Cleaner` (`.bat` / `.sh`):** Safely clears unused temporary files, crash dumps, caches, and 0-byte abandoned temp files, with a prompt to scan secondary drives without touching media or system files.
* **`balenaEtcher_Setup` (`.bat` / `.sh`):** Locates an existing balenaEtcher installation or automatically downloads the portable/AppImage release directly from GitHub.
* **`fix_usb_drive` (`.bat` / `.sh`):** Wipes corrupt partition tables, clears read-only flags, and formats unrecognized USB drives as exFAT.
* **`Dungeon_Escape_95` (`.bat` / `.sh`):** A retro 1990s MS-DOS / terminal dungeon crawler playable right inside your command line.

---

## Adding Your Own Scripts & Explanations
1. Click **Open 'toolz'** inside KRiLL (or open the local `toolz` folder—created automatically if missing).
2. Drop any `.bat` or `.sh` file into `toolz` and click **Refresh**.
3. To display an explanation in both the main launcher and the Toolz Store, add `DESC:` comment lines at the very top of your script:

**Windows (`.bat`) Example:**
```batch
:: DESC: Safely cleans unused temporary files, crash dumps, and 0-byte temp files.
:: DESC: Never touches personal folders, MP4s, or active system files.
@echo off
echo Running cleanup...
pause
```

**Linux (`.sh`) Example:**
```bash
#!/usr/bin/env bash
# DESC: Safely cleans unused Linux temp files, thumbnail caches, and 0-byte temp files.
# DESC: Never touches personal folders, MP4s, or active system files.
echo "Running cleanup..."
```

---

## Folder Structure
```text
Your-Folder/
├── KRiLL .bat 0.3.0.exe       # Windows standalone launcher (or KRiLL.sh on Linux)
├── utility/                   # Auto-generated settings & icon storage
│   ├── krill_icon.ico         # Generated vector Krill icon (krill_icon.svg on Linux)
│   └── krill_settings.ini     # Saved theme, accent & sync settings (krill_settings.json on Linux)
└── toolz/                     # Auto-generated local library of .bat & .sh scripts
    ├── Dungeon_Escape_95.bat / .sh
    ├── Safe_Junk_Cleaner.bat / .sh
    └── balenaEtcher_Setup.bat / .sh
```

---

## License
Released under the **MIT License**—free to use, modify, and distribute.
