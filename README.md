# 🦐 KRiLL v0.4.0 — Cross-Platform Script Launcher & `.krz` File Shrinker

**KRiLL** (`kittywantswing/KRiLL-.BAT-runner`) is a lightweight, standalone GUI script launcher and tool manager for **Windows** and **Linux** (including SteamOS / Steam Deck). It organizes your `.bat` and `.sh` utilities, syncs tools directly from GitHub, and includes a built-in cross-platform file compressor (`.krz`).

---

## ✨ What's New in v0.4.0

* **🔄 Animated Krill Emblem:** Smooth, slowly rotating vector Krill badge in the header that dynamically matches your chosen accent color.
* **🗜️ Built-In `.krz` Adaptive Shrinker & Unshrinker:**
  * Compress any file into a `.krz` archive or restore `.krz` files back to their original form using a native File Explorer picker and live progress bar.
  * **5-Pipeline Adaptive Engine (`KRZ1`):** Analyzes every 64 KB block across **Raw Store**, **Optimal Deflate**, **PackBits RLE + Deflate**, **Byte-Delta + Deflate**, and **Burrows-Wheeler Transform (BWT) + Move-To-Front (MTF) + Deflate**, automatically keeping whichever produces the smallest byte size.
  * **100% Cross-Platform Compatible:** Files shrunk on Windows can be unshrunk on Linux and vice versa.
* **📜 MIT License Integration:** Licensed under the MIT License with a built-in **View MIT License** reader inside Settings.

---

## 🚀 Core Features

* **Dual-Platform Support:**
  * **Windows (`KRiLL .bat 0.4.0.exe`):** Zero-dependency `.NET` WinForms executable compiled directly via `Build_KRiLL_EXE.bat`. Runs both `.bat` and `.sh` scripts (via Git Bash or WSL) with a one-click **Run as Admin** toggle.
  * **Linux (`KRiLL.sh`):** Native Bash + Python `tkinter` GUI with automatic `\r\n` line-ending sanitization, `sudo` execution support, and `.desktop` launcher creation.
* **🛒 GitHub Toolz Store & Auto-Sync:** Browse, preview, and install `.bat` (`toolz/`) and `.sh` (`linux-toolz/`) scripts straight from GitHub with `[Installed]` and `[New]` status tags.
* **📝 Automatic Script Explanations:** Reads `:: DESC:` (in `.bat`) and `# DESC:` (in `.sh`) header comments so you know exactly what a script does before running it.
* **🎨 Calm Themes & Accent Presets:** Switch between **Dark Mode** and **Light Mode** with 5 built-in presets (**Seafoam Mint**, **Soft Coral**, **Glow Blue**, **Lavender Mist**, **Warm Amber**) or any custom color.
* **🔍 OS & Environment Detection:** Automatically detects Windows 10/11 build numbers, Linux distributions, SteamOS immutable root, and Wine/Proton environments.
---

## 🛠️ Installation & Usage

### Windows
1. Download `Build_KRiLL_EXE.bat` (or the precompiled `KRiLL .bat 0.4.0.exe` from **Releases**).
2. If using the builder, double-click `Build_KRiLL_EXE.bat`—it automatically generates your vector `krill_icon.ico` inside `utility/` and compiles `KRiLL .bat 0.4.0.exe` using Windows' built-in C# compiler (`csc.exe`).
3. Launch **`KRiLL .bat 0.4.0.exe`**, pick your theme on first startup, and open **Toolz Store** or **Shrinker (.krz)**.

### Linux / SteamOS
1. Make sure Python 3 and Tkinter are installed:
   ```bash
   sudo apt install python3 python3-tk   # Debian / Ubuntu / Mint
   ```
2. Make `KRiLL.sh` executable and run it:
   ```bash
   chmod +x KRiLL.sh
   ./KRiLL.sh
   ```
3. *(Optional)* Open **Settings → Create Desktop Shortcut** to add KRiLL with its vector SVG icon to your Desktop and Application Menu.

---

## ✍️ Adding Custom Scripts to `toolz`

Drop any `.bat` or `.sh` script into your local `toolz` folder and click **Refresh**. Add `:: DESC:` or `# DESC:` lines near the top of your script to display a custom summary in the launcher:

**Batch (`.bat`) Example:**
```bat
:: DESC: Cleans temporary system files and flushes DNS cache.
:: DESC: Safe to run anytime with Administrator privileges.
@echo off
ipconfig /flushdns
```

**Bash (`.sh`) Example:**
```bash
#!/usr/bin/env bash
# DESC: Repairs corrupted file systems and verifies system packages.
# DESC: Includes a live progress spinner and floating Abort button.
```
---

## 📁 Folder Structure

```text
KRiLL/
├── KRiLL .bat 0.4.0.exe     # Windows standalone executable
├── Build_KRiLL_EXE.bat      # Windows single-file .EXE compiler
├── KRiLL.sh                 # Native Linux GUI launcher
├── toolz/                   # Local .bat & .sh scripts folder
└── utility/                 # Auto-generated settings & Krill icons (.ico / .svg)
```

---

## 📄 License

This project is licensed under the **MIT License** — see the built-in **Settings → View MIT License** dialog or the `LICENSE` file for full details.
