<# :
:: DESC: Compiles and installs KRiLL .bat as a native standalone Windows .exe application using Windows' built-in C# compiler.
@echo off
setlocal
set "APP_NAME=KRiLL .bat"
set "APP_VERSION=0.1.0"
title Installing %APP_NAME% %APP_VERSION% (.exe Builder)
color 0B

echo ========================================================
echo  %APP_NAME% v%APP_VERSION% - Standalone .EXE Builder
echo ========================================================
echo.

cd /d "%~dp0"

set "CSC_PATH="
if exist "%WinDir%\Microsoft.NET\Framework64\v4.0.30319\csc.exe" (
    set "CSC_PATH=%WinDir%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
) else if exist "%WinDir%\Microsoft.NET\Framework\v4.0.30319\csc.exe" (
    set "CSC_PATH=%WinDir%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
)

if not defined CSC_PATH (
    color 0C
    echo [ERROR] Could not find Windows .NET C# compiler ^(csc.exe^).
    pause
    exit /b 1
)

echo [1/3] Extracting C# source code...
set "CS_FILE=%temp%\KRiLL_Source.cs"
set "OUT_EXE=%~dp0%APP_NAME% %APP_VERSION%.exe"

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$raw = [System.IO.File]::ReadAllText('%~f0'); " ^
    "$marker = [char]35 + [char]62; " ^
    "$idx = $raw.IndexOf($marker); " ^
    "$code = $raw.Substring($idx + 2); " ^
    "$code = $code.Replace('__APP_NAME__', '%APP_NAME%').Replace('__APP_VERSION__', '%APP_VERSION%'); " ^
    "[System.IO.File]::WriteAllText('%CS_FILE%', $code)"

echo [2/3] Compiling "%APP_NAME% %APP_VERSION%.exe"...
"%CSC_PATH%" /nologo /target:winexe /optimize+ /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /out:"%OUT_EXE%" "%CS_FILE%"

set "BUILD_ERR=%errorlevel%"
if exist "%CS_FILE%" del "%CS_FILE%" >nul 2>&1

if %BUILD_ERR% neq 0 (
    color 0C
    echo.
    echo [ERROR] Compilation failed!
    pause
    exit /b 1
)

echo [3/3] Setting up 'toolz' folder...
if not exist "%~dp0toolz" mkdir "%~dp0toolz"

echo.
echo ========================================================
echo  [OK] Successfully built "%APP_NAME% %APP_VERSION%.exe"!
echo ========================================================
echo.
set /p "RUN_NOW=Launch %APP_NAME% now? (Y/N): "
if /i "%RUN_NOW%"=="Y" start "" "%OUT_EXE%"
exit /b
#>
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Text.RegularExpressions;
using System.Windows.Forms;

namespace KRiLLLauncher
{
    public class MainForm : Form
    {
        private const string AppName = "__APP_NAME__";
        private const string AppVersion = "__APP_VERSION__";
        private string ToolsFolder;

        private ListBox listBox;
        private TextBox txtDesc;
        private Button btnRefresh;
        private Button btnOpenFolder;
        private CheckBox chkAdmin;
        private Button btnRun;
        private List<FileInfo> batFiles = new List<FileInfo>();

        public MainForm()
        {
            ToolsFolder = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "toolz");

            this.Text = AppName + " " + AppVersion;
            this.Size = new Size(650, 470);
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = Color.FromArgb(24, 24, 28);
            this.ForeColor = Color.White;
            this.FormBorderStyle = FormBorderStyle.FixedSingle;
            this.MaximizeBox = false;
            this.Icon = SystemIcons.Application;

            Label lblTitle = new Label();
            lblTitle.Text = AppName + "  v" + AppVersion;
            lblTitle.Font = new Font("Segoe UI", 16f, FontStyle.Bold);
            lblTitle.ForeColor = Color.FromArgb(0, 200, 150);
            lblTitle.Location = new Point(20, 15);
            lblTitle.AutoSize = true;
            this.Controls.Add(lblTitle);

            Label lblSub = new Label();
            lblSub.Text = "Select a script from the 'toolz' folder to view its explanation or run it.";
            lblSub.Font = new Font("Segoe UI", 9.5f);
            lblSub.ForeColor = Color.FromArgb(180, 180, 190);
            lblSub.Location = new Point(22, 48);
            lblSub.AutoSize = true;
            this.Controls.Add(lblSub);

            listBox = new ListBox();
            listBox.Location = new Point(20, 80);
            listBox.Size = new Size(260, 275);
            listBox.BackColor = Color.FromArgb(35, 35, 42);
            listBox.ForeColor = Color.White;
            listBox.BorderStyle = BorderStyle.FixedSingle;
            listBox.Font = new Font("Segoe UI", 10.5f);
            listBox.SelectedIndexChanged += ListBox_SelectedIndexChanged;
            listBox.DoubleClick += (s, e) => btnRun.PerformClick();
            this.Controls.Add(listBox);

            Label lblDescHeader = new Label();
            lblDescHeader.Text = "EXPLANATION / DETAILS";
            lblDescHeader.Font = new Font("Segoe UI", 9f, FontStyle.Bold);
            lblDescHeader.ForeColor = Color.FromArgb(0, 200, 150);
            lblDescHeader.Location = new Point(300, 80);
            lblDescHeader.AutoSize = true;
            this.Controls.Add(lblDescHeader);

            txtDesc = new TextBox();
            txtDesc.Location = new Point(300, 102);
            txtDesc.Size = new Size(315, 253);
            txtDesc.Multiline = true;
            txtDesc.ReadOnly = true;
            txtDesc.BackColor = Color.FromArgb(35, 35, 42);
            txtDesc.ForeColor = Color.FromArgb(230, 230, 235);
            txtDesc.BorderStyle = BorderStyle.FixedSingle;
            txtDesc.Font = new Font("Segoe UI", 10f);
            txtDesc.Text = "Click any .bat file on the left to read its explanation.";
            this.Controls.Add(txtDesc);

            btnRefresh = new Button();
            btnRefresh.Text = "Refresh";
            btnRefresh.Location = new Point(20, 370);
            btnRefresh.Size = new Size(125, 38);
            btnRefresh.FlatStyle = FlatStyle.Flat;
            btnRefresh.FlatAppearance.BorderSize = 0;
            btnRefresh.BackColor = Color.FromArgb(50, 50, 60);
            btnRefresh.ForeColor = Color.White;
            btnRefresh.Font = new Font("Segoe UI", 9.5f);
            btnRefresh.Click += (s, e) => LoadScripts();
            this.Controls.Add(btnRefresh);

            btnOpenFolder = new Button();
            btnOpenFolder.Text = "Open 'toolz'";
            btnOpenFolder.Location = new Point(155, 370);
            btnOpenFolder.Size = new Size(125, 38);
            btnOpenFolder.FlatStyle = FlatStyle.Flat;
            btnOpenFolder.FlatAppearance.BorderSize = 0;
            btnOpenFolder.BackColor = Color.FromArgb(50, 50, 60);
            btnOpenFolder.ForeColor = Color.White;
            btnOpenFolder.Font = new Font("Segoe UI", 9.5f);
            btnOpenFolder.Click += (s, e) =>
            {
                if (!Directory.Exists(ToolsFolder)) Directory.CreateDirectory(ToolsFolder);
                Process.Start("explorer.exe", ToolsFolder);
            };
            this.Controls.Add(btnOpenFolder);

            chkAdmin = new CheckBox();
            chkAdmin.Text = "Run as Admin";
            chkAdmin.Checked = true;
            chkAdmin.Location = new Point(300, 378);
            chkAdmin.AutoSize = true;
            chkAdmin.Font = new Font("Segoe UI", 9.5f);
            this.Controls.Add(chkAdmin);

            btnRun = new Button();
            btnRun.Text = "RUN SCRIPT";
            btnRun.Location = new Point(445, 370);
            btnRun.Size = new Size(170, 38);
            btnRun.FlatStyle = FlatStyle.Flat;
            btnRun.FlatAppearance.BorderSize = 0;
            btnRun.BackColor = Color.FromArgb(0, 170, 125);
            btnRun.ForeColor = Color.White;
            btnRun.Font = new Font("Segoe UI", 10f, FontStyle.Bold);
            btnRun.Click += BtnRun_Click;
            this.Controls.Add(btnRun);

            LoadScripts();
        }

        private void LoadScripts()
        {
            listBox.Items.Clear();
            batFiles.Clear();

            if (!Directory.Exists(ToolsFolder))
            {
                Directory.CreateDirectory(ToolsFolder);
            }

            DirectoryInfo dir = new DirectoryInfo(ToolsFolder);
            FileInfo[] files = dir.GetFiles("*.bat");

            foreach (FileInfo file in files)
            {
                batFiles.Add(file);
                listBox.Items.Add(Path.GetFileNameWithoutExtension(file.Name));
            }

            if (listBox.Items.Count > 0)
            {
                listBox.SelectedIndex = 0;
            }
            else
            {
                txtDesc.Text = "No .bat files found in the 'toolz' folder." + Environment.NewLine + Environment.NewLine +
                               "Click Open 'toolz' below, drop any .bat file inside, and click Refresh.";
            }
        }

        private void ListBox_SelectedIndexChanged(object sender, EventArgs e)
        {
            int idx = listBox.SelectedIndex;
            if (idx >= 0 && idx < batFiles.Count)
            {
                FileInfo selected = batFiles[idx];
                List<string> descLines = new List<string>();

                try
                {
                    string[] lines = File.ReadAllLines(selected.FullName);
                    int limit = Math.Min(lines.Length, 15);
                    for (int i = 0; i < limit; i++)
                    {
                        Match m = Regex.Match(lines[i], @"^(?:::|REM)\s*DESC:\s*(.+)", RegexOptions.IgnoreCase);
                        if (m.Success)
                        {
                            descLines.Add(m.Groups[1].Value.Trim());
                        }
                    }
                }
                catch { }

                if (descLines.Count > 0)
                {
                    txtDesc.Text = string.Join(Environment.NewLine + Environment.NewLine, descLines);
                }
                else
                {
                    txtDesc.Text = "File: " + selected.Name + Environment.NewLine + Environment.NewLine +
                                   "No custom explanation found." + Environment.NewLine + Environment.NewLine +
                                   "Tip: Add ':: DESC: Your explanation here' at the top of this .bat file to show a description here.";
                }
            }
        }

        private void BtnRun_Click(object sender, EventArgs e)
        {
            int idx = listBox.SelectedIndex;
            if (idx >= 0 && idx < batFiles.Count)
            {
                string target = batFiles[idx].FullName;
                char q = (char)34;
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = "cmd.exe";
                psi.Arguments = "/c " + q + target + q;
                psi.WorkingDirectory = ToolsFolder;

                if (chkAdmin.Checked)
                {
                    psi.Verb = "runas";
                }

                try
                {
                    Process.Start(psi);
                }
                catch (Exception ex)
                {
                    MessageBox.Show("Could not launch script:" + Environment.NewLine + ex.Message, AppName, MessageBoxButtons.OK, MessageBoxIcon.Warning);
                }
            }
        }

        [STAThread]
        public static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }
}
