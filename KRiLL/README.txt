# KRiLL (v0.2.5) — Windows & Linux Edition

A lightweight, cross-platform graphical script launcher and built-in GitHub App Store for organizing, describing, downloading, and running your `.bat` (Windows) and `.sh` (Linux) utility scripts from one clean interface—with zero third-party dependencies.

---

## Features
* **Cross-Platform Native Apps:**
  * **Windows (`KRiLL .bat 0.2.5.exe`):** Compiled directly on your PC using Windows' built-in .NET C# compiler (`csc.exe`) with a custom vector Krill fish icon baked into the executable—no background Command Prompt window.
  * **Linux (`KRiLL.sh`):** Native Bash + Python `tkinter` GUI that runs out-of-the-box on Linux distros (including Crostini on Chromebooks, Linux Mint, Ubuntu, etc.) with automatic terminal detection (`xfce4-terminal`, `gnome-terminal`, `konsole`, `xterm`, etc.).
* **First-Time Setup Wizard:** Greets new users on first launch to choose their theme, accent color, auto-sync settings, and create a Desktop shortcut right away.
* **Dark & Light Themes + Custom Accent Colors:** Switch between **Dark Mode** (default) and **Light Mode**, and choose from preset accent colors (**Mint Green**, **Krill Coral**, **Cyber Blue**, **Electric Purple**, **Solar Amber**) or any **Custom Color** via the system color picker.
* **Built-In Toolz Store & Auto Install/Update:** Browse, preview descriptions, and download utilities directly from the official [`kittywantswing/KRiLL-.BAT-runner`](https://github.com) repository—or leave **Auto Install / Update** enabled (default) to automatically sync the latest tools whenever KRiLL starts.
* **Built-In Descriptions (`:: DESC:` & `# DESC:`):** Reads custom explanation comments from the top of your scripts (both locally and directly from GitHub before downloading) so you always know what a script does before running it.
* **One-Click Elevation & Shortcut Tools:** Includes a **Run as Admin** / **Run as Admin (`sudo`)** toggle, an **Open 'toolz'** button, and a one-click **Create Desktop Shortcut** button in Settings.

---

## Windows Installation & Setup
1. Download `Build_KRiLL_EXE.bat` and place it in the folder where you want KRiLL installed.
2. Double-click `Build_KRiLL_EXE.bat`.
   * It will automatically generate `krill_icon.ico`, compile **`KRiLL .bat 0.2.5.exe`**, and create a **`toolz`** folder in the same directory.
3. Launch **`KRiLL .bat 0.2.5.exe`** and complete the **First-Time Setup** window.

*(Requires Windows 10 or Windows 11 with .NET Framework 4.x enabled—included by default on Windows).*

---

## Linux Installation & Setup
1. Download `KRiLL.sh` and place it in the folder where you want KRiLL installed.
2. Make sure Python 3 and `tkinter` are installed (included on most distros, or install via `sudo apt install python3 python3-tk`).
3. Open a terminal in that folder, mark it executable, and launch it:
   ```bash
   chmod +x KRiLL.sh && ./KRiLL.sh
   ```
4. Complete the **First-Time Setup** window (you can also click **Create Desktop Shortcut** in Settings to generate a `KRiLL.desktop` launcher with the vector Krill SVG icon).

---

## Settings & Customization
Click **Settings** in the top-right corner of KRiLL anytime to adjust:
* **Appearance Theme:** Toggle between **Dark Mode** and **Light Mode**.
* **Accent Color:** Pick a preset color or open the system color palette to set your own custom highlight color.
* **Auto Install / Update:** When checked (on by default), KRiLL automatically downloads new scripts and updates existing ones from GitHub on startup (`.bat` files on Windows, `.sh` files on Linux).
* **Create Desktop Shortcut:** Generates a Desktop shortcut (`.lnk` on Windows or `.desktop` on Linux) complete with your custom Krill fish icon.

---

## Adding Your Own Scripts & Explanations
1. Click **Open 'toolz'** inside KRiLL (or open the local `toolz` folder in your file manager).
2. Drop any `.bat` file (on Windows) or `.sh` file (on Linux) into the `toolz` folder and click **Refresh**.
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

*(You can add multiple `DESC:` lines—each line appears as its own paragraph in KRiLL).*

---

## Folder Structure
```text
Your-Folder/
├── KRiLL .bat 0.2.5.exe   # Windows standalone GUI launcher (or KRiLL.sh on Linux)
├── krill_icon.ico         # Generated vector Krill icon (krill_icon.svg on Linux)
├── krill_settings.ini     # Saved theme, accent & sync settings (krill_settings.json on Linux)
└── toolz/                 # Local library of .bat (Windows) or .sh (Linux) scripts
    ├── Dungeon_Escape_95.bat / .sh
    ├── Safe_Junk_Cleaner.bat / .sh
    └── balenaEtcher_Setup.bat / .sh
