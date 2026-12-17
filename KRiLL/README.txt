KRiLL .bat (v0.2.0)

A lightweight, native Windows graphical launcher and built-in GitHub App Store for organizing, describing, downloading, and running your .bat utility scripts from one clean interface—compiled directly on your PC with zero third-party dependencies.

Features

• Standalone Native .exe: Built using Windows' built-in .NET C# compiler (csc.exe), so it launches cleanly with no background Command Prompt window.
• Built-In Toolz Store (GitHub): Browse, preview descriptions, and download new .bat utilities directly from the official kittywantswing/KRiLL-.BAT-runner repository—individually or all at once.
• Automatic Local Detection: Scans the local toolz subfolder next to the executable and lists every .bat file automatically.
• Built-In Descriptions (:: DESC:): Reads custom explanation comments from the top of your .bat files (both locally and directly from GitHub before downloading) so you always know what a script does before running it.
• One-Click Admin Toggle: Includes a Run as Admin checkbox for scripts that need elevated privileges (such as diskpart or system repair tools).
• Quick Folder Access: Includes an Open 'toolz' button to quickly drop custom scripts into your library and Refresh the list on the fly.

Installation & Setup

1. Download Build_KRiLL_EXE.bat and place it in the folder where you want KRiLL installed.
2. Double-click Build_KRiLL_EXE.bat.
	• It will automatically compile KRiLL .bat 0.2.0.exe and create a toolz folder in the same directory.
3. Launch KRiLL .bat 0.2.0.exe (you can keep or delete Build_KRiLL_EXE.bat afterward).
(Requires Windows 10 or Windows 11 with .NET Framework 4.x enabled—included by default on Windows).

Using the Toolz Store

1. Open KRiLL .bat 0.2.0.exe and click Toolz Store (GitHub) in the top-right corner.
2. Click any [New] or [Installed] script on the left to fetch and preview its description directly from GitHub.
3. Click INSTALL / UPDATE to download the selected script into your local toolz folder, or click Install All Tools to grab the entire collection at once.
4. Close the Store window—your newly downloaded tools will immediately appear in the main launcher.

Adding Your Own Scripts & Explanations

1. Click Open 'toolz' inside KRiLL (or open the toolz folder manually in File Explorer).
2. Drop any .bat file into the toolz folder and click Refresh.
3. To display an explanation in both the main launcher and the Toolz Store, add :: DESC: lines at the very top of your .bat script before @echo off:
batch
:: DESC: Repairs unrecognized USB drives and formats Disk 1 as exFAT.
:: DESC: WARNING: Completely erases all data on Disk 1.
@echo off
echo Running repair...
pause
(You can add multiple :: DESC: lines—each line appears as its own paragraph in KRiLL).
Folder Structure
Your-Folder/
├── KRiLL .bat 0.2.0.exe   # Standalone GUI launcher & Toolz Store
└── toolz/                 # Local library of .bat scripts
    ├── balenaEtcher_Setup_or_locate.bat
    ├── format_and_fix_usbdrive_1.bat
    └── wipe_OS_usb_no1.bat
