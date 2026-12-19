# KRiLL v0.5.0

**A modular Windows & Linux launcher for `.bat` and `.sh` tools, with a cross-platform `.krz` file shrinker, Toolz Store, Linux BAT > SH converter, favorites, run arguments, recent-run tracking, system dashboard, and GitHub auto-updates.**

![Version](https://img.shields.io/badge/version-0.5.0-blue)
![License](https://img.shields.io/badge/license-MIT-green)
![Windows](https://img.shields.io/badge/Windows-.exe-0078D6)
![Linux](https://img.shields.io/badge/Linux-.sh-FCC624)

Repository: [kittywantswing/KRiLL-.BAT-runner](https://github.com/kittywantswing/KRiLL-.BAT-runner)

---

## Table of Contents

- [Overview](#overview)
- [What's New in 0.5.0](#whats-new-in-050)
- [Platform Support](#platform-support)
- [Requirements](#requirements)
- [Installation & Quick Start](#installation--quick-start)
- [Feature Guide](#feature-guide)
  - [Main Launcher](#main-launcher)
  - [Search, Favorites & Recent Runs](#search-favorites--recent-runs)
  - [Run Arguments & Admin / sudo](#run-arguments--admin--sudo)
  - [File Shrinker (.krz)](#file-shrinker-krz)
  - [Toolz Store](#toolz-store)
  - [System Dashboard](#system-dashboard)
  - [Settings & First-Time Setup](#settings--first-time-setup)
  - [GitHub Sync & Self-Updates](#github-sync--self-updates)
  - [Bundled Toolz](#bundled-toolz)
- [Keyboard Shortcuts](#keyboard-shortcuts)
- [The `.krz` Format](#the-krz-format)
- [Configuration & Data Files](#configuration--data-files)
- [Repository Layout](#repository-layout)
- [Building from Source](#building-from-source)
- [Troubleshooting & FAQ](#troubleshooting--faq)
- [Safety Notes](#safety-notes)
- [License](#license)

---

## Overview

KRiLL turns a folder of scripts into a clean, searchable launcher with a modern dark/light themed GUI. It ships in two native flavors that share the same feature set and file formats:

| Edition | Launcher | Scripts | Runtime |
|---|---|---|---|
| **Windows** | `KRiLL .bat 0.5.0.exe` | `.bat` (native), `.sh` (via Git Bash or WSL) | .NET Framework 4.x WinForms |
| **Linux** | `linuxkrill/KRiLL.sh` | `.sh` | Bash + Python 3 + Tkinter |

Both editions support:

- Searchable and favoritable tool list with a Favorites-only filter
- Per-run arguments and recent-run timestamps
- Animated spinning Krill logo and themeable accent color
- Cross-platform **`.krz` Shrinker / Unshrinker** with SHA-256 and verification
- Searchable **Toolz Store** backed by GitHub
- **BAT > SH Converter** on Linux (convert local or GitHub Windows `.bat` tools to best-effort `.sh`)
- **System Dashboard** and About dialog
- Desktop shortcut creation
- Optional **linux-toolz** connection on Windows (default off); Linux reads the `linux-toolz` GitHub catalog by default
- Auto install/update from GitHub with a built-in self-updater
- MIT License

---

## What's New in 0.5.0

- **Redesigned main launcher**: live search, favorites and Favorites-only filter, run arguments, recent-run tracking, and a refreshed bottom action bar.
- **Shrinker upgrades**: live SHA-256 display, **Batch Shrink Folder**, **Verify `.krz` File** (decodes in a temp folder and prints size + SHA-256), drag-and-drop on Windows, and compression statistics.
- **Toolz Store upgrades**: search box, **Refresh** button, **Open GitHub** button, and multi-folder catalog support (`.bat` and `.sh` on Windows; `.sh` on Linux).
- **BAT > SH Converter (Linux)**: convert `.bat` files (local files, a folder, or the GitHub `toolz` list) into `.sh` scripts with best-effort Batch-to-Bash translation, warnings, `# TODO` markers for unsupported Windows-only commands, and manual-port stubs for hybrid PowerShell/.NET batch tools.
- **linux-toolz catalog support**: Windows can optionally connect to `linux-toolz` (checkbox default off) to list and sync Linux `.sh` tools. On Linux, `linux-toolz` is the default catalog and sync source; **Also include the 'toolz' folder (.sh files only)** optionally adds `.sh` files from `toolz`.
- **System Dashboard**: OS, hardware, memory, drives, KRiLL paths, tool count, and available terminal/runner detection with a **Copy Report** button.
- **About dialog** with repository, license, and shortcut reference.
- **Keyboard shortcuts**: F5 Refresh, Ctrl+F Search, Ctrl+D Favorite, Ctrl+R Run, F1 About.
- **Settings additions**: accent color presets/custom picker preview, **Open 'utility' Folder** button, **Check for KRiLL App Update Now**, **View MIT License**, and **Create Desktop Shortcut (with Krill Icon)**.
- **New Linux KRiLL.sh**: full Python/Tkinter port with 0.5.0 feature parity, including the Shrinker, Toolz Store, System Dashboard, Settings, favorites, recent runs, theme/SVG icon, desktop shortcut (`.desktop`), and GitHub auto-updates.
- Preserves the 0.4.0 experience: spinning Krill logo, `.krz` codec, GitHub auto-sync, Toolz Store, and all bundled tools.

---

## Platform Support

| Feature | Windows (`KRiLL .bat 0.5.0.exe`) | Linux (`KRiLL.sh`) |
|---|---|---|
| Native script type | `.bat` / `.cmd` | `.sh` |
| Cross-platform script support | `.sh` via Git Bash / WSL | — |
| GUI toolkit | WinForms (.NET Framework 4.x) | Tkinter (Python 3) |
| Local tool folder | `toolz\` next to the `.exe` | `toolz/` next to `KRiLL.sh` (or `linuxkrill/toolz/`) |
| Settings storage | `utility\krill_settings.ini` | `utility/krill_settings.json` |
| Favorites / Recent | `utility\krill_favorites.ini`, `utility\krill_recent.ini` | `utility/krill_favorites.json`, `utility/krill_recent.json` |
| Icon file | `utility\krill_icon.ico` | `utility/krill_icon.svg` |
| Shrinker drag-and-drop | Yes | Not supported by native Tkinter (use Browse buttons) |
| Desktop shortcut | Windows `.lnk` on Desktop | `.desktop` entries in `~/Desktop` and `~/.local/share/applications` |
| Primary GitHub folder | `toolz` | `linux-toolz` |
| Optional GitHub folder | `linux-toolz` (checkbox, default off) | `toolz` `.sh` files only (checkbox, default off) |
| BAT > SH converter | Not included | Yes (BAT>SH button / `Ctrl+B`) |

---

## Requirements

### Windows

- Windows 10/11 (or Windows with .NET Framework 4.x)
- No installer or admin rights required for the launcher itself
- To run `.sh` tools: install **Git for Windows** (Git Bash) or **WSL**
- Some bundled tools need Administrator rights; check **Run as Admin** (checked by default) or right-click the `.exe` → *Run as administrator*
- To rebuild from source: `%WinDir%\Microsoft.NET\Framework64\v4.0.30319\csc.exe`

### Linux

- `bash`
- `python3`
- `python3-tk` (Tkinter)
- A supported terminal emulator for running scripts: `konsole`, `xfce4-terminal`, `gnome-terminal`, `mate-terminal`, `lxterminal`, `x-terminal-emulator`, or `xterm`
- `xdg-open` (optional) for opening folders
- `sudo` (optional) for the **Run as Admin (sudo)** option, which is checked by default
- `python3` version 3.6+ recommended

Install prerequisites on Debian/Ubuntu:

```bash
sudo apt update
sudo apt install bash python3 python3-tk xdg-utils xterm
```

On Fedora:

```bash
sudo dnf install bash python3 python3-tkinter xdg-utils xterm
```

On Arch:

```bash
sudo pacman -S bash python tk xdg-utils xterm
```

---

## Installation & Quick Start

### Windows (prebuilt)

1. Download or copy the distribution folder containing:
   - `KRiLL .bat 0.5.0.exe`
   - `toolz\` (bundled `.bat` tools)
   - `utility\` (optional; created automatically if missing)
   - `linuxkrill\` (optional; contains the Linux port and bundled `.sh` tools)
2. Double-click **`KRiLL .bat 0.5.0.exe`**.
3. On first launch, the **First-Time Setup** dialog appears:
   - Choose Dark or Light mode and an accent color.
   - Optionally toggle **Auto Install / Update KRiLL & all tools from GitHub**.
   - Optionally toggle **Also connect to linux-toolz (Linux .sh tools)** (default off).
   - Click **START USING KRiLL**.
4. Select any tool in the list and click **RUN SCRIPT** (or double-click it).

> Keep the `.exe` in the same folder as `toolz` so it can find and launch your scripts.

### Linux (from this repository)

```bash
cd linuxkrill
chmod +x KRiLL.sh
./KRiLL.sh
```

Or from any directory:

```bash
bash /path/to/linuxkrill/KRiLL.sh
```

On first launch, the same First-Time Setup flow runs. The launcher creates its `utility/` folder next to `KRiLL.sh` for JSON settings, favorites, recent runs, and the generated SVG icon. When launching from `linuxkrill/`, the bundled `.sh` tools in `linuxkrill/toolz/` are used, and auto-sync downloads the `linux-toolz` GitHub folder. Enable **Also include the 'toolz' folder (.sh files only)** only if you also want `.sh` files from the `toolz` GitHub folder.

---

## Feature Guide

### Main Launcher

- **Tool list**: Shows scripts from your local `toolz` folder. On Windows, `toolz` can contain both `.bat` and `.sh` files; when **Also connect to linux-toolz** is enabled, `.sh` and `.bat` files from the resolved Linux tool folder (for example `linux-toolz/` or the bundled `linuxkrill/toolz/`) are included as well. On Linux, KRiLL lists `.sh` files from the resolved Linux tool folder by default; enable **Also include the 'toolz' folder (.sh files only)** to also list `.sh` files from the local `toolz/` folder.
- **Details pane**: Reads `# DESC:` / `:: DESC:` header lines from the selected script. If none exist, shows a helpful tip and the file name.
- **Bottom bar** (layout differs slightly per platform):
  - **Refresh** reloads the tool list from disk.
  - **Open 'toolz'** opens the local scripts folder in your file manager.
  - **BAT>SH** (Linux) opens the BAT > SH Converter.
  - **☆ Favorite / ★ Favorited** toggles the selected tool.
  - **System** opens the System Dashboard.
  - **About** shows version, description, repository, license, and shortcuts.
  - **Run as Admin** (Windows) / **Run as Admin (sudo)** (Linux), enabled by default.
- **Top bar**: Settings, **Shrinker (.krz)**, and **Toolz Store**.
- **RUN SCRIPT**: Launches the selected tool in a terminal. On Linux, the command runs in the detected terminal and pauses with *Press Enter to close...*; on Windows, `.bat` tools run in `cmd` and `.sh` tools run through Git Bash or WSL.
- **Animated Krill**: The Krill logo rotates continuously using the current accent color; the accent ring also updates when the theme changes.

### Search, Favorites & Recent Runs

- Type in the **Search** box to filter by filename (case-insensitive).
- Toggle **Favorites** to show only starred tools.
- Click **☆ Favorite** (or press `Ctrl+D`) to add/remove a favorite.
- Favorites are stored in `utility` and reloaded on startup.
- Every launched tool records its last run time; the details pane shows **Last run: YYYY-MM-DD HH:MM**.

### Run Arguments & Admin / sudo

- Enter optional arguments in the **Arguments** field before running a script. They are passed to the script.
- On Windows, **Run as Admin** is checked by default and launches the script with elevation.
- On Linux, **Run as Admin (sudo)** is checked by default and prefixes the launch command with `sudo`. Uncheck it for tools that should run as your normal user.
- On Windows, `.sh` tools require Git Bash or WSL; if neither is detected, KRiLL shows instructions.

### File Shrinker (.krz)

Open **Shrinker (.krz)** from the top bar.

- **Two modes**:
  - **Shrink / Encode File -> .krz**: compress any file into a `.krz` archive.
  - **Unshrink / Decode .krz -> Original File**: restore a `.krz` archive back to the original file (the original filename is stored in the archive; collisions get a `_restored` suffix).
- **Selected File** and **Output Destination** fields with **Browse...** / **Save As...** buttons.
- **Live SHA-256** of the selected input file (Windows), or SHA-256 display after selection.
- **Progress bar** and status text while encoding/decoding.
- **START SHRINKING** button (label changes with the mode).
- **BATCH SHRINK FOLDER...**: recursively shrinks every file in a chosen folder and reports files shrunk, failures, and total bytes saved.
- **VERIFY .KRZ FILE**: decodes the archive to a temporary directory, reports the restored filename, size, and SHA-256, then removes the temp copy.
- **Drag and drop** (Windows only): drop a file onto the Shrinker window to select it.
- Works on both Windows and Linux, and `.krz` files created on one platform can be decoded on the other.
- Linux note: native Tkinter does not support OS drag-and-drop without extra packages, so use the Browse buttons.

### Toolz Store

Open **Toolz Store** from the top bar. The store reads tool metadata directly from GitHub using the repository API.

- **Search** box filters the downloadable tools by name.
- **Refresh** re-fetches the catalog from GitHub.
- **Open GitHub** opens `https://github.com/kittywantswing/KRiLL-.BAT-runner`.
- **Install All Tools** downloads every listed tool.
- **INSTALL / UPDATE** downloads the selected tool (or overwrites an existing copy).
- **Installed / New tags**: items already present locally are marked `[Installed]`; others are marked `[New]`.
- **Preview pane**: fetches the script's description from GitHub on selection and shows `# DESC:` / `:: DESC:` text.
- **Catalog sources**:
  - Windows: `toolz` is the primary folder (`.bat` and `.sh` entries); `linux-toolz` (`.sh` entries) is optional and listed when **Also connect to linux-toolz (Linux .sh tools)** is enabled.
  - Linux: `linux-toolz` is the default primary folder (`.sh` entries); `.sh` entries from `toolz` are also listed when **Also include the 'toolz' folder (.sh files only)** is enabled.
- Installed files go into the local `toolz` folder for `toolz` items. On Windows, `linux-toolz` items go into the resolved Linux tool folder. On Linux, `linux-toolz` items go into the resolved Linux tool folder (which defaults to `toolz` unless `linux-toolz/` or the bundled `linuxkrill/toolz/` exists), and optional `toolz` items go into the local `toolz` folder. The Linux downloader normalizes line endings to LF and marks scripts executable; the Windows downloader saves the files as-is.

### BAT > SH Converter (Linux)

Click **BAT>SH** in the bottom bar (or press `Ctrl+B`) to convert Windows `.bat` tools into Linux `.sh` scripts.

- **Sources**: **Add .bat File(s)**, **Add Folder** (all `.bat` files in a folder), or **Load GitHub .bat** (lists `.bat` files from the repository `toolz` folder).
- **Output folder**: defaults to the resolved Linux tool folder (`linux-toolz/`, bundled `linuxkrill/toolz/`, or `toolz/`). Use **Change...** to pick another folder. Generated scripts are written with LF line endings and `chmod 755`.
- **Preview**: selecting a file shows the generated `.sh` and a warning summary before conversion.
- **Convert Selected** / **Convert All**: writes `<name>.sh`, reloads the main tool list, and prints a summary of warnings and manual-port stubs.
- **Best-effort translation**: handles common Batch constructs such as `::`/`rem` comments (including `:: DESC:` headers), `echo`, `set`, `set /p` (→ `read`), `set /a`, `if`/`else` blocks, `set` variable expansion (`%VAR%`/`!VAR!`), `net session` (→ `id -u` admin check), `del`/`rd`/`mkdir`/`copy`/`move`/`type`/`findstr` (→ `rm`/`mkdir -p`/`cp`/`mv`/`cat`/`grep`), `pause`, `cls`, `exit /b`, `timeout`, redirections, and okay-ish `for /d` delete loops.
- **Manual-port warnings**: commands with no direct Bash equivalent are left as `# TODO (manual port)` comments with a warning — including `goto` labels, `for /f` loops, PowerShell, Diskpart, `wmic`, `reg`, `net stop/start`, `choice`, `start`, and `mode con`.
- **Hybrid tools**: `.bat` files that embed PowerShell/.NET/C# (for example `balenaEtcher_Setup_or_locate.bat`, `fix_or_delete_corrupted_files.bat`, and `cindercrest_springs.bat`) are detected and converted into a clearly marked manual-port stub instead of a misleading partial translation.
- Always review `# TODO` comments and test converted scripts on your own machine before running destructive tools.

### System Dashboard

Open **System** from the bottom bar. The read-only report includes:

- KRiLL version and timestamp
- Operating system name and version
- Python/.NET runtime details and architecture (64-bit detection)
- Machine name, current user, CPU core count
- RAM totals and usage (Linux reads `/proc/meminfo`; Windows uses system APIs)
- Drives/mount points with free and total space (Linux reads `/proc/mounts`)
- KRiLL paths: `utility`, `toolz`, Linux tool folder, tool count
- Runner availability: terminal emulators, `bash`, `xdg-open` (Linux)

Buttons: **Copy Report**, **Open 'utility' Folder**, **Close**.

### Settings & First-Time Setup

The first time KRiLL runs (no settings file exists), a **Quick Setup / First-Time Setup** dialog opens. The same options are available later from **Settings**.

- **Appearance Theme**: Dark Mode (default) or Light Mode.
- **Accent Color**: Seafoam Mint (default), Soft Coral, Glow Blue, Lavender Mist, Warm Amber, or **Custom Color...** with live swatch preview.
- **Auto Install / Update KRiLL & all tools from GitHub** (default on): syncs tools at startup and checks for app updates.
- **Also connect to linux-toolz (Linux .sh tools)** (Windows, default off): includes the `linux-toolz` GitHub folder in sync/store and local Linux tools in the launcher list.
- **Also include the 'toolz' folder (.sh files only)** (Linux, default off): adds `.sh` entries from the `toolz` GitHub folder to the Linux store, sync, and local tool list.
- **Check for KRiLL App Update Now**.
- **Create Desktop Shortcut (with Krill Icon)**:
  - Windows: creates a `.lnk` on the Desktop.
  - Linux: creates `KRiLL.desktop` on the Desktop and in `~/.local/share/applications`, using the generated `utility/krill_icon.svg`.
- **View MIT License**.
- **Open 'utility' Folder** (Windows label also mentions settings/icon/favorites).
- **START USING KRiLL** on first run / **SAVE & APPLY** afterward.

Settings live in the `utility` folder; the icon is generated/kept there as well.

### GitHub Sync & Self-Updates

- **Auto-sync** (when **Auto Install / Update** is enabled):
  - Windows: downloads the `toolz` folder into the local `toolz` folder, and additionally `linux-toolz` when the Linux checkbox is enabled.
  - Linux: downloads `linux-toolz` `.sh` entries into the resolved Linux tool folder; when **Also include the 'toolz' folder (.sh files only)** is enabled, also downloads `toolz` `.sh` entries.
  - Status text at the bottom shows progress and the number of synced tools, or notes that syncing was skipped when offline.
- **App update check**:
  - Windows checks GitHub releases; Linux checks GitHub releases and the `KRiLL.sh` asset (falling back to the raw `KRiLL/KRiLL.sh` path in the repository).
  - If a newer version is available, KRiLL asks for confirmation, downloads the update, and restarts the launcher.
- All network calls use timeouts and include a custom User-Agent.

### Bundled Toolz

#### Windows tools (`toolz/`)

| Tool | Description |
|---|---|
| `adventure_dungoungame_95.bat` | Classic 1990s MS-DOS style dungeon crawler built in pure Windows Batch. Explore 4 rooms, fight monsters, collect gold/potions, and defeat the Dragon Boss. |
| `balenaEtcher_Setup_or_locate.bat` | Locates `balenaEtcher.exe` on the PC and downloads/extracts the official Windows Portable ZIP from GitHub, with diagnostics. |
| `fix_or_delete_corrupted_files.bat` | Repairs corrupted file systems, bad sectors, and damaged Windows system files (CHKDSK, DISM, SFC). Includes a live spinner, an on-screen ABORT button, and cleanup of unrecoverable fragments. |
| `format_and_fix_usbdrive.bat` | Fixes "Windows does not recognize this drive" and format errors on Disk 0–3. **Erases the selected disk and formats it as exFAT.** |
| `junk_remove.bat` | Safely cleans temp files, Windows Update/Delivery Optimization caches, crash dumps, and 0-byte temp files, with an optional prompt to clean a secondary drive. |
| `cindercrest_springs.bat` | **Cindercrest Springs** — Graphical 2D theme park sim (renamed from Roller Coaster Tycoon): animated rides, walking guests, 13 flat rides, 13 Coaster Studio track pieces (standard hills/drops, cutback turns, launch tracks), gravity/momentum test runs, 4 original scenarios, R&D, staff, and save/load. Self-compiling .NET WinForms engine in one `.bat`. |
| `wipe_OS_usb.bat` | Wipes and formats Disk 0–3 as exFAT, removing saved OSes even if read-only. **Erases the selected disk.** |

#### Linux tools (`linuxkrill/toolz/`, mirrored in the repo's `linux-toolz` folder)

| Tool | Description |
|---|---|
| `beleneethcher_locate.sh` | Locates balenaEtcher on Linux, shows its path, and downloads the official Linux x64 AppImage from GitHub if missing. |
| `disk_corruption_repair_or_delete.sh` | Repairs corrupted Linux file systems, checks disk health (fsck, SMART/badblocks), and verifies damaged packages (dpkg/rpm/pacman). Includes an animated spinner, an on-screen ABORT button, and safe fragment cleanup. |
| `dungeon_escape_95.sh` | Classic 1990s terminal dungeon crawler in pure Linux Bash (4 rooms, monsters, gold, potions, Dragon Boss). |
| `cindercrest_springs.sh` | Native Linux Python/Tkinter 2D edition of Cindercrest Springs with full feature and save-file parity with the Windows version (13 flat rides, launch/cutback track pieces, gravity/momentum test runs). |
| `safe_junk_cleaner.sh` | Cleans Linux temp files, thumbnail caches, old logs, apt cache, and 0-byte broken temp files, with an optional secondary-drive clean prompt. |
| `usb_fix_drive.sh` | Clears read-only flags, wipes corrupt ISO/partition tables, and formats a selected USB drive as exFAT. **Erases all data on the chosen drive.** |

---

## Keyboard Shortcuts

| Shortcut | Action |
|---|---|
| `F5` | Refresh tool list |
| `Ctrl+F` | Focus Search box (selects existing text) |
| `Ctrl+D` | Toggle favorite for the selected tool |
| `Ctrl+R` | Run the selected script |
| `Ctrl+B` | Open the BAT > SH Converter (Linux) |
| `F1` | Open About dialog |

Double-clicking a tool in the list also runs it.

---

## The `.krz` Format

KRiLL `.krz` is a custom, cross-platform single-file archive format implemented identically in C# (Windows) and Python (Linux):

- **Magic header**: `KRZ1`
- **Metadata**: original filename, original byte length, block count
- **Block size**: 64 KiB blocks
- **Per-block adaptive compression**: each block uses whichever pipeline is smallest:
  1. Stored raw (method 0)
  2. Deflate (method 1)
  3. RLE + Deflate (method 2)
  4. Delta + Deflate (method 3)
  5. BWT + MTF + Deflate (method 4, with stored BWT index)
- **Block header**: method, raw length, compressed length, optional BWT index
- **Decoding**: restores original filename into the chosen output directory; if a file with the same name exists, appends `_restored` to the filename
- **Verification**: decode into a temporary folder, confirm the restored file, and report its SHA-256

Because the format is identical on both platforms, `.krz` files can be freely moved between Windows and Linux and unshrunk on either side.

---

## Configuration & Data Files

All persistent data lives in the `utility` folder next to the launcher (or next to `KRiLL.sh` on Linux).

### Windows: `utility\krill_settings.ini`

```ini
DarkMode=True
AccentName=Seafoam Mint
AccentR=72
AccentG=185
AccentB=155
AutoInstallUpdate=True
ConnectLinuxToolz=False
```

Values:

| Key | Default | Meaning |
|---|---|---|
| `DarkMode` | `True` | Dark theme when true, light theme when false |
| `AccentName` | `Seafoam Mint` | Preset name or `Custom Color...` |
| `AccentR` / `AccentG` / `AccentB` | `72` / `185` / `155` | Accent RGB values |
| `AutoInstallUpdate` | `True` | Auto-sync tools and check for app updates at startup |
| `ConnectLinuxToolz` | `False` | Also sync/list Linux `.sh` tools from `linux-toolz` |

Also stored in `utility\`: `krill_icon.ico`, `krill_favorites.ini` (one tool filename per line), and `krill_recent.ini` (`filename=ticks` lines).

### Linux: `utility/krill_settings.json`

```json
{
  "DarkMode": true,
  "AccentName": "Seafoam Mint",
  "AccentHex": "#48b99b",
  "AutoInstallUpdate": true,
  "IncludeToolzFolder": false
}
```

Also stored in `utility/`: `krill_icon.svg`, `krill_favorites.json` (JSON array of tool filenames), and `krill_recent.json` (JSON object mapping tool filename to Unix timestamp).

Linux settings keys: `DarkMode` (`true`), `AccentName` (`Seafoam Mint`), `AccentHex` (`#48b99b`), `AutoInstallUpdate` (`true`), and `IncludeToolzFolder` (`false`; also include `.sh` entries from the `toolz` GitHub folder alongside the default `linux-toolz` catalog). Legacy `ConnectLinuxToolz` keys are ignored and removed on the next save.

To reset KRiLL to its first-run state, close it and delete the settings file in the `utility` folder (or the whole `utility` folder).

---

## Repository Layout

Distribution / working folder:

```text
KRiLL/
├─ Build_KRiLL_0.5.0.EXE.bat      # Windows 0.5.0 self-compiling builder
├─ KRiLL .bat 0.5.0.exe           # Built Windows 0.5.0 launcher
├─ toolz/                         # Windows .bat tools (also store download target)
│  ├─ adventure_dungoungame_95.bat
│  ├─ balenaEtcher_Setup_or_locate.bat
│  ├─ fix_or_delete_corrupted_files.bat
│  ├─ format_and_fix_usbdrive.bat
│  ├─ junk_remove.bat
│  ├─ cindercrest_springs.bat
│  └─ wipe_OS_usb.bat
├─ utility/                       # Windows runtime config/icon/favorites/recent
│  ├─ krill_settings.ini
│  └─ krill_icon.ico
└─ linuxkrill/
   ├─ KRiLL.sh                    # Linux 0.5.0 launcher (Bash + embedded Python/Tkinter)
   └─ toolz/                      # Bundled Linux .sh tools
      ├─ beleneethcher_locate.sh
      ├─ disk_corruption_repair_or_delete.sh
      ├─ dungeon_escape_95.sh
      ├─ cindercrest_springs.sh
      ├─ safe_junk_cleaner.sh
      └─ usb_fix_drive.sh
```

GitHub repository (`kittywantswing/KRiLL-.BAT-runner`, `main` branch):

- `toolz/` — Windows `.bat` tools served to the Windows launcher/Store; its `.sh` entries are optional on Linux via **Also include the 'toolz' folder (.sh files only)**
- `linux-toolz/` — Linux `.sh` tools served as the default catalog/sync source to the Linux launcher/Store, and optionally to Windows when **Also connect to linux-toolz** is enabled
- `KRiLL/KRiLL.sh` — Linux launcher path referenced by the updater
- Release assets include the Windows `.exe` and the Linux `KRiLL.sh`

Legacy files such as `KRiLL .bat 0.4.0.exe` and the original 0.4.0 builder are kept for reference/rollback.

---

## Building from Source

### Windows

1. Ensure .NET Framework 4.x is installed (`csc.exe` is included with Windows).
2. Place `Build_KRiLL_0.5.0.EXE.bat` in the project folder (with `toolz` and `utility` alongside it if you want a full distribution).
3. Run the builder (double-click or from a command prompt):

   ```bat
   Build_KRiLL_0.5.0.EXE.bat
   ```

   The builder extracts its embedded C# source, compiles it with:

   ```text
   %WinDir%\Microsoft.NET\Framework64\v4.0.30319\csc.exe
   ```

   (falling back to the 32-bit framework path), and writes:

   ```text
   KRiLL .bat 0.5.0.exe
   ```

   in the same folder.
4. The builder creates/preserves the `toolz` folder and stores settings/icon under `utility`.

### Linux

`KRiLL.sh` is a single-file script; there is no separate build step.

```bash
chmod +x linuxkrill/KRiLL.sh
./linuxkrill/KRiLL.sh
```

Optional sanity check of the embedded Python code (if you extract the heredoc between `<<'PYTHON_EOF'` and `PYTHON_EOF`):

```bash
python3 -m py_compile /path/to/extracted.py
```

---

## Troubleshooting & FAQ

**KRiLL shows "No .sh files found" on Linux.**
- KRiLL reads `.sh` scripts from the resolved Linux tool folder (`linux-toolz/` if present, otherwise `linuxkrill/toolz/` when launched from `linuxkrill/`, otherwise local `toolz/`). Put your scripts there.
- Click **Refresh** or reopen the Toolz Store to sync the `linux-toolz` GitHub folder. Enable **Also include the 'toolz' folder (.sh files only)** in Settings to also include `.sh` files from the `toolz` GitHub folder.

**The Toolz Store is empty or fails to load.**
- Check your internet connection. The store uses the GitHub API (`api.github.com`); rate limits or offline networks will show a load error.
- Click **Refresh**. On Windows, enable **Also connect to linux-toolz (Linux .sh tools)** if you need Linux `.sh` entries. On Linux, the store reads `linux-toolz` by default; enable **Also include the 'toolz' folder (.sh files only)** to add `.sh` entries from `toolz`.

**A downloaded tool doesn't run.**
- On Linux, make sure the file has execute permission (`chmod +x toolz/script.sh`) and starts with `#!/usr/bin/env bash`. KRiLL normally marks synced/downloaded scripts executable automatically.
- Many tools require `sudo`; leave **Run as Admin (sudo)** checked or run KRiLL from a terminal with your password available.
- Some tools use external programs (for example `smartmontools`, `fsck`, `dpkg`/`rpm`/`pacman`, `curl`/`wget`, `python3-tk`); install the ones the tool mentions.

**Linux: "python3-tk is missing" or the window fails to start.**
- Install Tkinter (`sudo apt install python3-tk`, `sudo dnf install python3-tkinter`, or `sudo pacman -S tk`).
- Check `python3 -c "import tkinter"` succeeds.

**Linux: "No terminal emulator found".**
- Install one of: `konsole`, `xfce4-terminal`, `gnome-terminal`, `mate-terminal`, `lxterminal`, `x-terminal-emulator`, or `xterm`.

**Linux: Drag and drop doesn't work in the Shrinker.**
- Native Tkinter has no built-in OS drag-and-drop support, so use the **Browse...** / **Save As...** buttons. Drag-and-drop works on the Windows edition.

**Windows: `.sh` tools won't run.**
- Install Git for Windows (Git Bash) or enable WSL. KRiLL detects `bash` and uses it; otherwise it shows an instruction dialog.

**Auto Install/Update is skipped.**
- KRiLL is offline or GitHub is unreachable; the status bar reports the skip. To prevent startup network calls entirely, turn off **Auto Install / Update KRiLL & all tools from GitHub** in Settings.

**Where is my settings/icon/favorites data?**
- In the `utility` folder next to the launcher (see [Configuration & Data Files](#configuration--data-files)).

**How do I reset KRiLL?**
- Close KRiLL and delete `utility/krill_settings.ini` (Windows) or `utility/krill_settings.json` (Linux); the next start shows First-Time Setup again. Delete the favorites/recent files too for a full reset.

---

## Safety Notes

- Several bundled tools are **destructive by design** — especially `format_and_fix_usbdrive.bat`, `wipe_OS_usb.bat`, and `usb_fix_drive.sh` (and disk repair/cleanup tools can change system files or partitions). Read each tool's description and warning prompts carefully, double-check the selected disk or drive, and keep backups.
- **Run as Admin / Run as Admin (sudo)** is enabled by default so tools can perform system maintenance. Uncheck it when running tools that should not have elevated privileges.
- Only download tools you trust. The Toolz Store pulls scripts from the configured GitHub repository and runs them locally with your user (or admin/sudo) privileges.
- The `.krz` Shrinker preserves your original file; deleting the `.krz` after verifying is safe, but always test-restore important archives before deleting originals.
- Windows `.sh` execution relies on Git Bash or WSL being installed and trusted on your machine.

---

## License

MIT License

Copyright (c) 2026 kittywantswing (KRiLL Project)

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
