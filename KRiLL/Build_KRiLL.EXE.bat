<# :
:: DESC: Compiles and installs KRiLL .bat v0.2.0 with a built-in GitHub App Store for downloading .bat scripts.
@echo off
setlocal
set "APP_NAME=KRiLL .bat"
set "APP_VERSION=0.2.0"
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
"%CSC_PATH%" /nologo /target:winexe /optimize+ /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.Web.Extensions.dll /out:"%OUT_EXE%" "%CS_FILE%"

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
using System.Net;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using System.Windows.Forms;

namespace KRiLLLauncher
{
    public class StoreItem
    {
        public string Name { get; set; }
        public string DownloadUrl { get; set; }
        public string CachedDesc { get; set; }
    }

    public class MainForm : Form
    {
        private const string AppName = "__APP_NAME__";
        private const string AppVersion = "__APP_VERSION__";
        private const string RepoOwner = "kittywantswing";
        private const string RepoName = "KRiLL-.BAT-runner";
        private const string RepoFolder = "toolz";

        private string ToolsFolder;
        private ListBox listBox;
        private TextBox txtDesc;
        private Button btnRefresh;
        private Button btnOpenFolder;
        private Button btnStore;
        private CheckBox chkAdmin;
        private Button btnRun;
        private List<FileInfo> batFiles = new List<FileInfo>();

        public MainForm()
        {
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
            ToolsFolder = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "toolz");

            this.Text = AppName + " " + AppVersion;
            this.Size = new Size(670, 480);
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

            btnStore = new Button();
            btnStore.Text = "Toolz Store (GitHub)";
            btnStore.Location = new Point(465, 16);
            btnStore.Size = new Size(170, 34);
            btnStore.FlatStyle = FlatStyle.Flat;
            btnStore.FlatAppearance.BorderSize = 1;
            btnStore.FlatAppearance.BorderColor = Color.FromArgb(0, 200, 150);
            btnStore.BackColor = Color.FromArgb(35, 45, 45);
            btnStore.ForeColor = Color.FromArgb(0, 220, 165);
            btnStore.Font = new Font("Segoe UI", 9.5f, FontStyle.Bold);
            btnStore.Click += BtnStore_Click;
            this.Controls.Add(btnStore);

            Label lblSub = new Label();
            lblSub.Text = "Select a local script from 'toolz' or open the Toolz Store to download more.";
            lblSub.Font = new Font("Segoe UI", 9.5f);
            lblSub.ForeColor = Color.FromArgb(180, 180, 190);
            lblSub.Location = new Point(22, 50);
            lblSub.AutoSize = true;
            this.Controls.Add(lblSub);

            listBox = new ListBox();
            listBox.Location = new Point(20, 82);
            listBox.Size = new Size(265, 280);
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
            lblDescHeader.Location = new Point(305, 82);
            lblDescHeader.AutoSize = true;
            this.Controls.Add(lblDescHeader);

            txtDesc = new TextBox();
            txtDesc.Location = new Point(305, 104);
            txtDesc.Size = new Size(330, 258);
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
            btnRefresh.Location = new Point(20, 378);
            btnRefresh.Size = new Size(128, 38);
            btnRefresh.FlatStyle = FlatStyle.Flat;
            btnRefresh.FlatAppearance.BorderSize = 0;
            btnRefresh.BackColor = Color.FromArgb(50, 50, 60);
            btnRefresh.ForeColor = Color.White;
            btnRefresh.Font = new Font("Segoe UI", 9.5f);
            btnRefresh.Click += (s, e) => LoadScripts();
            this.Controls.Add(btnRefresh);

            btnOpenFolder = new Button();
            btnOpenFolder.Text = "Open 'toolz'";
            btnOpenFolder.Location = new Point(157, 378);
            btnOpenFolder.Size = new Size(128, 38);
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
            chkAdmin.Location = new Point(305, 386);
            chkAdmin.AutoSize = true;
            chkAdmin.Font = new Font("Segoe UI", 9.5f);
            this.Controls.Add(chkAdmin);

            btnRun = new Button();
            btnRun.Text = "RUN SCRIPT";
            btnRun.Location = new Point(465, 378);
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
        public void LoadScripts()
        {
            listBox.Items.Clear();
            batFiles.Clear();

            if (!Directory.Exists(ToolsFolder)) Directory.CreateDirectory(ToolsFolder);

            DirectoryInfo dir = new DirectoryInfo(ToolsFolder);
            foreach (FileInfo file in dir.GetFiles("*.bat"))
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
                txtDesc.Text = "No .bat files found in your local 'toolz' folder." + Environment.NewLine + Environment.NewLine +
                               "Click 'Toolz Store (GitHub)' at the top right to browse and download scripts!";
            }
        }

        public static string ParseDescriptions(string[] lines)
        {
            List<string> descLines = new List<string>();
            int limit = Math.Min(lines.Length, 15);
            for (int i = 0; i < limit; i++)
            {
                Match m = Regex.Match(lines[i], @"^(?:::|REM)\s*DESC:\s*(.+)", RegexOptions.IgnoreCase);
                if (m.Success) descLines.Add(m.Groups[1].Value.Trim());
            }
            return descLines.Count > 0 ? string.Join(Environment.NewLine + Environment.NewLine, descLines) : null;
        }

        private void ListBox_SelectedIndexChanged(object sender, EventArgs e)
        {
            int idx = listBox.SelectedIndex;
            if (idx >= 0 && idx < batFiles.Count)
            {
                FileInfo selected = batFiles[idx];
                string parsed = null;
                try { parsed = ParseDescriptions(File.ReadAllLines(selected.FullName)); } catch { }

                txtDesc.Text = parsed ?? ("File: " + selected.Name + Environment.NewLine + Environment.NewLine +
                               "No custom explanation found." + Environment.NewLine + Environment.NewLine +
                               "Tip: Add ':: DESC: Your explanation here' at the top of this .bat file.");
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
                if (chkAdmin.Checked) psi.Verb = "runas";

                try { Process.Start(psi); }
                catch (Exception ex)
                {
                    MessageBox.Show("Could not launch script:" + Environment.NewLine + ex.Message, AppName, MessageBoxButtons.OK, MessageBoxIcon.Warning);
                }
            }
        }

        private void BtnStore_Click(object sender, EventArgs e)
        {
            StoreForm store = new StoreForm(ToolsFolder, RepoOwner, RepoName, RepoFolder);
            store.ShowDialog(this);
            LoadScripts();
        }

        [STAThread]
        public static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }

    public class StoreForm : Form
    {
        private string toolsFolder;
        private string repoOwner;
        private string repoName;
        private string apiUrl;
        private ListBox storeList;
        private TextBox storeDesc;
        private Button btnDownload;
        private Button btnDownloadAll;
        private Label lblStatus;
        private List<StoreItem> items = new List<StoreItem>();

        public StoreForm(string localFolder, string owner, string repo, string folder)
        {
            toolsFolder = localFolder;
            repoOwner = owner;
            repoName = repo;
            string host = "api" + "." + "github" + "." + "com";
            apiUrl = "https://" + host + "/repos/" + owner + "/" + repo + "/contents/" + folder;

            this.Text = "KRiLL Toolz Store - " + owner + "/" + repo;
            this.Size = new Size(640, 450);
            this.StartPosition = FormStartPosition.CenterParent;
            this.BackColor = Color.FromArgb(20, 22, 26);
            this.ForeColor = Color.White;
            this.FormBorderStyle = FormBorderStyle.FixedDialog;
            this.MaximizeBox = false;
            this.MinimizeBox = false;
            Label lblHeader = new Label();
            lblHeader.Text = "KRiLL Toolz Store";
            lblHeader.Font = new Font("Segoe UI", 14f, FontStyle.Bold);
            lblHeader.ForeColor = Color.FromArgb(0, 200, 150);
            lblHeader.Location = new Point(20, 14);
            lblHeader.AutoSize = true;
            this.Controls.Add(lblHeader);

            lblStatus = new Label();
            lblStatus.Text = "Fetching available tools from GitHub...";
            lblStatus.Font = new Font("Segoe UI", 9f);
            lblStatus.ForeColor = Color.FromArgb(180, 180, 190);
            lblStatus.Location = new Point(22, 44);
            lblStatus.AutoSize = true;
            this.Controls.Add(lblStatus);

            storeList = new ListBox();
            storeList.Location = new Point(20, 72);
            storeList.Size = new Size(265, 275);
            storeList.BackColor = Color.FromArgb(32, 34, 40);
            storeList.ForeColor = Color.White;
            storeList.BorderStyle = BorderStyle.FixedSingle;
            storeList.Font = new Font("Segoe UI", 10f);
            storeList.SelectedIndexChanged += StoreList_SelectedIndexChanged;
            this.Controls.Add(storeList);

            storeDesc = new TextBox();
            storeDesc.Location = new Point(300, 72);
            storeDesc.Size = new Size(305, 275);
            storeDesc.Multiline = true;
            storeDesc.ReadOnly = true;
            storeDesc.BackColor = Color.FromArgb(32, 34, 40);
            storeDesc.ForeColor = Color.FromArgb(230, 230, 235);
            storeDesc.BorderStyle = BorderStyle.FixedSingle;
            storeDesc.Font = new Font("Segoe UI", 10f);
            storeDesc.Text = "Loading store catalog...";
            this.Controls.Add(storeDesc);

            btnDownloadAll = new Button();
            btnDownloadAll.Text = "Install All Tools";
            btnDownloadAll.Location = new Point(20, 360);
            btnDownloadAll.Size = new Size(150, 36);
            btnDownloadAll.FlatStyle = FlatStyle.Flat;
            btnDownloadAll.FlatAppearance.BorderSize = 0;
            btnDownloadAll.BackColor = Color.FromArgb(50, 55, 65);
            btnDownloadAll.ForeColor = Color.White;
            btnDownloadAll.Font = new Font("Segoe UI", 9.5f);
            btnDownloadAll.Click += BtnDownloadAll_Click;
            this.Controls.Add(btnDownloadAll);

            btnDownload = new Button();
            btnDownload.Text = "INSTALL / UPDATE";
            btnDownload.Location = new Point(425, 360);
            btnDownload.Size = new Size(180, 36);
            btnDownload.FlatStyle = FlatStyle.Flat;
            btnDownload.FlatAppearance.BorderSize = 0;
            btnDownload.BackColor = Color.FromArgb(0, 170, 125);
            btnDownload.ForeColor = Color.White;
            btnDownload.Font = new Font("Segoe UI", 9.5f, FontStyle.Bold);
            btnDownload.Click += BtnDownload_Click;
            this.Controls.Add(btnDownload);

            this.Shown += (s, e) => FetchCatalog();
        }

        private void FetchCatalog()
        {
            storeList.Items.Clear();
            items.Clear();

            try
            {
                using (WebClient wc = new WebClient())
                {
                    wc.Headers.Add("User-Agent", "KRiLL-Toolz-Store");
                    string json = wc.DownloadString(apiUrl);
                    JavaScriptSerializer js = new JavaScriptSerializer();
                    object[] entries = js.Deserialize<object[]>(json);

                    foreach (object entry in entries)
                    {
                        Dictionary<string, object> dict = entry as Dictionary<string, object>;
                        if (dict != null && dict.ContainsKey("name") && dict.ContainsKey("download_url"))
                        {
                            string name = dict["name"] as string;
                            string dl = dict["download_url"] as string;
                            if (!string.IsNullOrEmpty(name) && !string.IsNullOrEmpty(dl) && name.EndsWith(".bat", StringComparison.OrdinalIgnoreCase))
                            {
                                StoreItem item = new StoreItem { Name = name, DownloadUrl = dl };
                                items.Add(item);
                            }
                        }
                    }
                }

                RefreshListLabels();
                lblStatus.Text = "Found " + items.Count + " tool(s) in " + repoOwner + "/" + repoName + "/toolz";
                if (storeList.Items.Count > 0) storeList.SelectedIndex = 0;
            }
            catch (Exception ex)
            {
                lblStatus.Text = "Failed to load store.";
                storeDesc.Text = "ERROR LOADING STORE:" + Environment.NewLine + ex.Message + Environment.NewLine + Environment.NewLine +
                                 "Check your internet connection or make sure the repository is Public.";
            }
        }

        private void RefreshListLabels()
        {
            int prev = storeList.SelectedIndex;
            storeList.Items.Clear();
            foreach (StoreItem item in items)
            {
                bool installed = File.Exists(Path.Combine(toolsFolder, item.Name));
                string tag = installed ? "[Installed] " : "[New] ";
                storeList.Items.Add(tag + Path.GetFileNameWithoutExtension(item.Name));
            }
            if (prev >= 0 && prev < storeList.Items.Count) storeList.SelectedIndex = prev;
        }

        private void StoreList_SelectedIndexChanged(object sender, EventArgs e)
        {
            int idx = storeList.SelectedIndex;
            if (idx >= 0 && idx < items.Count)
            {
                StoreItem item = items[idx];
                if (item.CachedDesc == null)
                {
                    storeDesc.Text = "Fetching description from GitHub...";
                    Application.DoEvents();
                    try
                    {
                        using (WebClient wc = new WebClient())
                        {
                            wc.Headers.Add("User-Agent", "KRiLL-Toolz-Store");
                            string raw = wc.DownloadString(item.DownloadUrl);
                            string[] lines = raw.Split(new string[] { "\r\n", "\n" }, StringSplitOptions.None);
                            string parsed = MainForm.ParseDescriptions(lines);
                            item.CachedDesc = parsed ?? ("File: " + item.Name + Environment.NewLine + Environment.NewLine + "No :: DESC: summary provided in this script yet.");
                        }
                    }
                    catch (Exception ex)
                    {
                        item.CachedDesc = "Could not load preview: " + ex.Message;
                    }
                }
                storeDesc.Text = item.CachedDesc;
            }
        }

        private void BtnDownload_Click(object sender, EventArgs e)
        {
            int idx = storeList.SelectedIndex;
            if (idx >= 0 && idx < items.Count)
            {
                StoreItem item = items[idx];
                try
                {
                    if (!Directory.Exists(toolsFolder)) Directory.CreateDirectory(toolsFolder);
                    using (WebClient wc = new WebClient())
                    {
                        wc.Headers.Add("User-Agent", "KRiLL-Toolz-Store");
                        wc.DownloadFile(item.DownloadUrl, Path.Combine(toolsFolder, item.Name));
                    }
                    RefreshListLabels();
                    lblStatus.Text = "Installed " + item.Name + "!";
                }
                catch (Exception ex)
                {
                    MessageBox.Show("Download failed:" + Environment.NewLine + ex.Message, "Toolz Store", MessageBoxButtons.OK, MessageBoxIcon.Error);
                }
            }
        }

        private void BtnDownloadAll_Click(object sender, EventArgs e)
        {
            if (items.Count == 0) return;
            try
            {
                if (!Directory.Exists(toolsFolder)) Directory.CreateDirectory(toolsFolder);
                using (WebClient wc = new WebClient())
                {
                    wc.Headers.Add("User-Agent", "KRiLL-Toolz-Store");
                    foreach (StoreItem item in items)
                    {
                        wc.DownloadFile(item.DownloadUrl, Path.Combine(toolsFolder, item.Name));
                    }
                }
                RefreshListLabels();
                lblStatus.Text = "Installed all " + items.Count + " tools!";
            }
            catch (Exception ex)
            {
                MessageBox.Show("Batch download failed:" + Environment.NewLine + ex.Message, "Toolz Store", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }
    }
}
