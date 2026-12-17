[README.txt](https://github.com/user-attachments/files/36473703/README.txt)
# KRill-.BAT-runner
A lightweight in developemt to run .bats in an orginized fassion.

KRiLL .bat (v0.1.0)

A lightweight, native Windows graphical launcher for organizing, describing, and running your .bat utility scripts from one clean interface—compiled directly on your PC with zero third-party dependencies.

Features

• Standalone Native .exe: Built using Windows' built-in .NET C# compiler (csc.exe), so it launches with no background Command Prompt window.
• Automatic Script Detection: Scans the toolz subfolder next to the executable and lists every .bat file automatically.
• Built-In Descriptions (:: DESC:): Reads custom explanation comments from the top of your .bat files so you always know what a script does before running it.
• One-Click Admin Toggle: Includes a Run as Admin checkbox for scripts that need elevated privileges (like diskpart or system repair tools).
• Quick Folder Access: Includes an Open 'toolz' button to quickly drop new scripts into your library and Refresh the list on the fly.

Installation & Setup

1. Download Build_KRiLL_EXE.bat and place it in the folder where you want KRiLL installed.
2. Double-click Build_KRiLL_EXE.bat.
	• It will automatically compile KRiLL .bat 0.1.0.exe and create an empty toolz folder in the same directory.
3. Launch KRiLL .bat 0.1.0.exe (you can delete or keep Build_KRiLL_EXE.bat afterward).
(Requires Windows 10 or Windows 11 with .NET Framework 4.x enabled—included by default on Windows).

How to Add Scripts & Explanations

1. Click Open 'toolz' inside KRiLL (or open the toolz folder manually in File Explorer).
2. Drop any .bat file into the toolz folder and click Refresh.
3. To display a description in the right-hand panel, add :: DESC: lines at the very top of your .bat script before @echo off:
batch
:: DESC: Repairs unrecognized USB drives and formats Disk 1 as exFAT.
:: DESC: WARNING: Completely erases all data on Disk 1.
@echo off
echo Running repair...
pause
(You can add multiple :: DESC: lines—each line appears as its own paragraph in KRiLL).
FOLDER STRUCTURE
Your-Folder/
├── KRiLL .bat 0.1.0.exe   # Standalone GUI launcher
└── toolz/                 # Drop all your .bat scripts here
    ├── disk_repair.bat
    └── setup_tool.bat
