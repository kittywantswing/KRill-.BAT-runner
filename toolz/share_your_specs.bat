<# :
:: DESC: Idle-gated HTTPS/TLS sharing of CPU/GPU/RAM specs and bounded CPU/RAM/GPU resource borrowing with friends. Friend codes, easy friend requests, usage-based borrow credit earned by sharing, optional lending to others when friends are absent, background/tray mode, read-only GitHub update check, longer view-anytime disclaimer, KRiLL theme/settings copied each start, safety audit, spinning KRiLL icon linking to GitHub. DPAPI-encrypted settings, cert pinning, token, peer allowlist, rate/concurrency limits, read-only Defender/firewall check. Cross-OS krill-share-v2-tls protocol.
@echo off
setlocal EnableExtensions
title KRiLL Share And Borrow Resources v1.4
cd /d "%~dp0"

set "APP_NAME=KRiLL_Share_And_Borrow_Resources_v1_4"
set "APP_EXE=%TEMP%\%APP_NAME%.exe"
set "CS_SRC=%TEMP%\%APP_NAME%_src.cs"
set "CSC="

if /I "%~1"=="--build-only" goto :build_only
if exist "%APP_EXE%" goto :run

:build_only
where /q csc.exe && set "CSC=csc.exe"
if not defined CSC if exist "%WinDir%\Microsoft.NET\Framework64\v4.0.30319\csc.exe" set "CSC=%WinDir%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not defined CSC if exist "%WinDir%\Microsoft.NET\Framework\v4.0.30319\csc.exe" set "CSC=%WinDir%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
if not defined CSC (
    echo [ERROR] C# compiler not found.
    echo Install .NET Framework 4.x or run on Windows with csc.exe available.
    if /I not "%~1"=="--build-only" pause
    exit /b 1
)

echo [INFO] Building %APP_NAME%...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$raw = [System.IO.File]::ReadAllText('%~f0'); " ^
    "$m = [char]35 + [char]62; " ^
    "$i = $raw.IndexOf($m); " ^
    "$code = $raw.Substring($i + 2); " ^
    "[System.IO.File]::WriteAllText('%CS_SRC%', $code)"
if errorlevel 1 (
    echo [ERROR] Failed to extract source.
    if /I not "%~1"=="--build-only" pause
    exit /b 1
)

"%CSC%" /nologo /target:winexe /platform:anycpu /optimize+ ^
    /r:System.dll /r:System.Core.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll /r:System.Management.dll /r:System.Security.dll ^
    /out:"%APP_EXE%" "%CS_SRC%"
if errorlevel 1 (
    echo [ERROR] Build failed.
    del "%CS_SRC%" >nul 2>&1
    if /I not "%~1"=="--build-only" pause
    exit /b 1
)
del "%CS_SRC%" >nul 2>&1
echo [INFO] Build complete: %APP_EXE%
if /I "%~1"=="--build-only" exit /b 0

:run
if /I "%~1"=="--selftest" goto :run_direct
if /I "%~1"=="--help" goto :run_direct
if /I "%~1"=="--version" goto :run_direct
start "" "%APP_EXE%" %*
exit /b 0

:run_direct
"%APP_EXE%" %*
exit /b %ERRORLEVEL%
#>using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Globalization;
using System.IO;
using System.Management;
using System.Net;
using System.Net.Security;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Security.Authentication;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;

namespace KrillShareSpecs {
    static class Program {
        [STAThread]
        static int Main(string[] args) {
            ServicePointManager.SecurityProtocol = (SecurityProtocolType)0x00000C30;
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            if (args != null && args.Length > 0) {
                string a = args[0].ToLowerInvariant();
                if (a == "--version") { Console.WriteLine("KRiLL Share And Borrow Resources v" + MainForm.VERSION); return 0; }
                if (a == "--help") {
                    Console.WriteLine("KRiLL Share And Borrow Resources v" + MainForm.VERSION);
                    Console.WriteLine("Usage: share_your_specs.bat [--build-only] [--version] [--help] [--selftest]");
                    Console.WriteLine("No arguments: launch the WinForms UI with startup safety disclaimer.");
                    Console.WriteLine("--selftest: headless core checks; writes %TEMP%\\krill_share_selftest.txt");
                    return 0;
                }
                if (a == "--selftest") return MainForm.SelfTest();
            }
            using (WarningForm wf = new WarningForm()) {
                if (wf.ShowDialog() != DialogResult.OK) return 0;
            }
            MainForm main = new MainForm();
            if (main.OpenSettingsOnStart) {
                using (SettingsForm sf = new SettingsForm(main)) {
                    if (sf.ShowDialog(main) != DialogResult.OK) { main.CleanupTray(); return 0; }
                }
            }
            Application.Run(main);
            main.CleanupTray();
            return 0;
        }
    }

    public class FriendEntry {
        public string Name = "";
        public string PeerId = "";
        public string Host = "";
        public int Port = 47831;
        public string CertFp = "";
        public string Token = "";
        public bool AutoShare = true;
        public bool GrantUnlimited = false;
        public bool Online = false;
        public bool Idle = false;
        public string ToConfig() {
            return Name + "|" + PeerId + "|" + Host + "|" + Port.ToString(CultureInfo.InvariantCulture)
                + "|" + CertFp + "|" + Token + "|" + (AutoShare ? "1" : "0") + "|" + (GrantUnlimited ? "1" : "0");
        }
        public static FriendEntry FromConfig(string line) {
            string[] p = line.Split('|');
            if (p.Length < 8) return null;
            FriendEntry f = new FriendEntry();
            f.Name = Clean(p[0], 48); f.PeerId = Clean(p[1], 64); f.Host = Clean(p[2], 128);
            int port; if (!int.TryParse(p[3], out port) || port < 1 || port > 65535) return null;
            f.Port = port;
            f.CertFp = Clean(p[4], 64).ToUpperInvariant(); f.Token = Clean(p[5], 128);
            f.AutoShare = p[6] != "0"; f.GrantUnlimited = p[7] == "1";
            if (f.PeerId.Length == 0 || f.Host.Length == 0 || f.CertFp.Length != 64 || f.Token.Length == 0) return null;
            return f;
        }
        public static string Clean(string s, int max) {
            if (s == null) return "";
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < s.Length && sb.Length < max; i++) {
                char c = s[i];
                if (c < 32 || c == '|' || c == '\r' || c == '\n') sb.Append(' ');
                else sb.Append(c);
            }
            return sb.ToString().Trim();
        }
    }

    public class SettingsSnapshot {
        public string Token = "";
        public string AllowPeer = "*";
        public int Port = 47831;
        public string PeerHost = "127.0.0.1";
        public string PeerPort = "47831";
        public string CertPin = "";
        public int IdleThreshold = 120;
        public int BenchSeconds = 3;
        public bool IdleOnly = true;
        public bool WorkerEnabled = true;
        public bool AutoRefresh = true;
        public bool LoopbackOnly = true;
        public bool LendWhenFriendsAway = true;
        public bool AutoFriend = true;
        public bool OpenSettingsOnStart = true;
        public bool RunInBackground = true;
        public bool CheckForUpdates = false;
        public bool FriendDualInactivityRandomization = false;
        public bool RandomizeSelect = true;
        public double CreditSeconds = 3600;
        public double LentSeconds = 0;
        public double BorrowedSeconds = 0;
        public string PeerId = "";
        public string DisplayName = "";
        public List<FriendEntry> Friends = new List<FriendEntry>();
        public bool FriendsAllAbsent = false;
        public int FriendsOnline = 0;
    }

    public class WarningForm : Form {
        public WarningForm() {
            this.Text = "KRiLL Share And Borrow Resources - IMPORTANT SAFETY WARNING";
            this.Size = new Size(780, 560);
            this.MinimizeBox = false; this.MaximizeBox = false;
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = Color.FromArgb(24, 18, 18);
            this.ForeColor = Color.FromArgb(240, 235, 230);
            this.Font = new Font("Segoe UI", 9.5f);
            try { this.Icon = SystemIcons.Warning; } catch {}

            Label head = new Label();
            head.Text = "WARNING - READ BEFORE CONTINUING";
            head.Font = new Font("Segoe UI", 16f, FontStyle.Bold);
            head.ForeColor = Color.FromArgb(255, 110, 90);
            head.AutoSize = true; head.Location = new Point(24, 18);
            this.Controls.Add(head);

            TextBox body = new TextBox();
            body.Multiline = true; body.ReadOnly = true; body.ScrollBars = ScrollBars.Vertical;
            body.Location = new Point(24, 60); body.Size = new Size(716, 385);
            body.BackColor = Color.FromArgb(16, 14, 14); body.ForeColor = Color.FromArgb(235, 225, 220);
            body.Font = new Font("Segoe UI", 10f);
            body.Text =
                "KRiLL SHARE AND BORROW RESOURCES - FULL SAFETY WARNING AND DISCLAIMER (v1.4)\r\n\r\n" +
                "1. WHAT THIS DOES: This tool shares your computer's CPU/GPU/RAM specs and can let trusted " +
                "peers run bounded CPU, RAM, or GPU-probe workloads on your idle hardware over an encrypted " +
                "TLS connection. It can also borrow the same bounded resources from friends when you earn " +
                "credit by lending. There is NO remote shell, file access, or arbitrary code execution.\r\n\r\n" +
                "2. REAL RISKS (WHILE UNLIKELY): By connecting to or sharing with other people, your computer " +
                "may be stolen, infected, or destroyed; your personal data, accounts, or network may be exposed; " +
                "heavy workloads can cause heat, wear, high power use, slowdowns, or crashes. Resource borrowing " +
                "is rate-limited, idle-gated, cert-pinned and token-protected, but no software can guarantee " +
                "absolute safety.\r\n\r\n" +
                "3. YOUR RESPONSIBILITIES: Only friend people you actually trust. Keep Windows Defender and your " +
                "firewall ON, keep offline backups of important files, review the Safety Audit, verify certificate " +
                "fingerprints before pinning, and click Stop Host whenever you are unsure. This tool never installs, " +
                "disables, or modifies antivirus/firewall software; any GitHub update check is read-only.\r\n\r\n" +
                "4. CREDIT: Borrowing is usage-based. You earn credit by lending your idle hardware to others. " +
                "There is no manual time grant. A friend may explicitly allow an override for their own connection.\r\n\r\n" +
                "5. LIMITATION OF LIABILITY / DISCLAIMER: I (the author / KRiLL project) am NOT responsible for " +
                "anything that happens to your computer, your data, your accounts, or any device that connects to " +
                "it, including loss, corruption, theft, infection, hardware damage, or downtime. This notice can " +
                "be viewed again anytime from the main window (View Disclaimer) or the tray menu. It is a plain-" +
                "language warning, not a guarantee of legal enforceability; you use this software entirely at " +
                "your own risk.\r\n\r\n" +
                "By clicking \"I Understand & Continue\" you accept these risks and take full responsibility.";
            this.Controls.Add(body);

            Button ok = new Button();
            ok.Text = "I Understand & Continue";
            ok.Location = new Point(340, 470); ok.Size = new Size(240, 40);
            ok.FlatStyle = FlatStyle.Flat; ok.BackColor = Color.FromArgb(140, 60, 50); ok.ForeColor = Color.White;
            ok.Click += delegate { this.DialogResult = DialogResult.OK; this.Close(); };
            this.Controls.Add(ok);

            Button cancel = new Button();
            cancel.Text = "Exit";
            cancel.Location = new Point(595, 470); cancel.Size = new Size(120, 40);
            cancel.FlatStyle = FlatStyle.Flat; cancel.BackColor = Color.FromArgb(55, 60, 68); cancel.ForeColor = Color.White;
            cancel.Click += delegate { this.DialogResult = DialogResult.Cancel; this.Close(); };
            this.Controls.Add(cancel);
            this.AcceptButton = ok; this.CancelButton = cancel;
        }
        public static void ShowDisclaimer(IWin32Window owner) {
            using (WarningForm wf = new WarningForm()) wf.ShowDialog(owner);
        }
    }

    public class SettingsForm : Form {
        MainForm host;
        CheckBox chkStart, chkDualIdle, chkRandomize, chkBg, chkUpd2;
        TextBox audit; Label lblUpdate;
        public SettingsForm(MainForm main) {
            host = main;
            this.Text = "KRiLL Share And Borrow Resources - Settings & Safety Check";
            this.Size = new Size(780, 680);
            this.MinimizeBox = false; this.MaximizeBox = false;
            this.StartPosition = FormStartPosition.CenterParent;
            this.BackColor = Color.FromArgb(24, 29, 36);
            this.ForeColor = Color.FromArgb(230, 236, 242);
            this.Font = new Font("Segoe UI", 9.5f);
            try { this.Icon = SystemIcons.Shield; } catch {}

            GroupBox gb = new GroupBox();
            gb.Text = "Startup & Peer Selection Settings";
            gb.Location = new Point(16, 14); gb.Size = new Size(732, 266);
            gb.ForeColor = Color.FromArgb(120, 220, 180);
            this.Controls.Add(gb);

            chkStart = new CheckBox();
            chkStart.Text = "Open Settings menu on every start (turn OFF to skip this menu)";
            chkStart.Checked = host.OpenSettingsOnStart;
            chkStart.Location = new Point(18, 26); chkStart.AutoSize = true;
            gb.Controls.Add(chkStart);

            chkDualIdle = new CheckBox();
            chkDualIdle.Text = "Friend dual inactivity randomization (default OFF): only pick friends who are also idle when both sides are inactive";
            chkDualIdle.Checked = host.FriendDualInactivityRandomization;
            chkDualIdle.Location = new Point(18, 56); chkDualIdle.AutoSize = true;
            gb.Controls.Add(chkDualIdle);

            chkRandomize = new CheckBox();
            chkRandomize.Text = "Randomize select (default ON): randomize which eligible friend/peer receives resources instead of always the first";
            chkRandomize.Checked = host.RandomizeSelect;
            chkRandomize.Location = new Point(18, 86); chkRandomize.AutoSize = true;
            gb.Controls.Add(chkRandomize);

            chkBg = new CheckBox();
            chkBg.Text = "Run in background / tray when the window is closed (default ON)";
            chkBg.Checked = host.RunInBackground;
            chkBg.Location = new Point(18, 116); chkBg.AutoSize = true;
            gb.Controls.Add(chkBg);

            chkUpd2 = new CheckBox();
            chkUpd2.Text = "Read-only GitHub update check on start (never downloads or installs)";
            chkUpd2.Checked = host.CheckForUpdates;
            chkUpd2.Location = new Point(18, 146); chkUpd2.AutoSize = true;
            gb.Controls.Add(chkUpd2);

            Label note = new Label();
            note.Text = "Both randomization options stay within your TLS + token + cert-pinned + idle-gated + rate-limited safety rules.\r\n"
                + "Friend dual inactivity randomization requires the remote friend's status to report shareAvailable=true.";
            note.Location = new Point(18, 182); note.Size = new Size(690, 66);
            note.ForeColor = Color.FromArgb(170, 185, 200);
            gb.Controls.Add(note);

            GroupBox gbAudit = new GroupBox();
            gbAudit.Text = "Safety Features Audit (double-checked)";
            gbAudit.Location = new Point(16, 290); gbAudit.Size = new Size(732, 318);
            gbAudit.ForeColor = Color.FromArgb(120, 220, 180);
            this.Controls.Add(gbAudit);

            audit = new TextBox();
            audit.Multiline = true; audit.ReadOnly = true; audit.ScrollBars = ScrollBars.Vertical;
            audit.Location = new Point(14, 24); audit.Size = new Size(700, 220);
            audit.BackColor = Color.FromArgb(16, 20, 26); audit.ForeColor = Color.FromArgb(205, 225, 215);
            audit.Font = new Font("Consolas", 8.8f);
            gbAudit.Controls.Add(audit);

            Button btnRefresh = new Button();
            btnRefresh.Text = "Re-run Safety Check"; btnRefresh.Location = new Point(14, 252); btnRefresh.Size = new Size(150, 28);
            btnRefresh.FlatStyle = FlatStyle.Flat; btnRefresh.BackColor = Color.FromArgb(52, 90, 78); btnRefresh.ForeColor = Color.White;
            btnRefresh.Click += delegate { audit.Text = host.SafetyAuditReport(); };
            gbAudit.Controls.Add(btnRefresh);

            Button btnGit = new Button();
            btnGit.Text = "Open KRiLL GitHub"; btnGit.Location = new Point(174, 252); btnGit.Size = new Size(150, 28);
            btnGit.FlatStyle = FlatStyle.Flat; btnGit.BackColor = Color.FromArgb(52, 90, 78); btnGit.ForeColor = Color.White;
            btnGit.Click += delegate { MainForm.OpenGitHub(); };
            gbAudit.Controls.Add(btnGit);

            Button btnSec = new Button();
            btnSec.Text = "Open Windows Security"; btnSec.Location = new Point(334, 252); btnSec.Size = new Size(170, 28);
            btnSec.FlatStyle = FlatStyle.Flat; btnSec.BackColor = Color.FromArgb(55, 60, 68); btnSec.ForeColor = Color.White;
            btnSec.Click += delegate { try { Process.Start(new ProcessStartInfo("ms-settings:windowsdefender") { UseShellExecute = true }); } catch {} };
            gbAudit.Controls.Add(btnSec);

            Button btnUpd = new Button();
            btnUpd.Text = "Check GitHub Update (read-only)"; btnUpd.Location = new Point(510, 252); btnUpd.Size = new Size(208, 28);
            btnUpd.FlatStyle = FlatStyle.Flat; btnUpd.BackColor = Color.FromArgb(52, 90, 78); btnUpd.ForeColor = Color.White;
            lblUpdate = new Label(); lblUpdate.Location = new Point(14, 286); lblUpdate.Size = new Size(700, 24);
            lblUpdate.ForeColor = Color.FromArgb(170, 205, 240);
            btnUpd.Click += delegate { MainForm.CheckForUpdatesAsync(host, lblUpdate); };
            gbAudit.Controls.Add(btnUpd);
            gbAudit.Controls.Add(lblUpdate);

            Button ok = new Button();
            ok.Text = "Save & Continue";
            ok.Location = new Point(430, 622); ok.Size = new Size(180, 36);
            ok.FlatStyle = FlatStyle.Flat; ok.BackColor = Color.FromArgb(52, 90, 78); ok.ForeColor = Color.White;
            ok.Click += delegate {
                host.OpenSettingsOnStart = chkStart.Checked;
                host.FriendDualInactivityRandomization = chkDualIdle.Checked;
                host.RandomizeSelect = chkRandomize.Checked;
                host.RunInBackground = chkBg.Checked;
                host.CheckForUpdates = chkUpd2.Checked;
                host.SaveAllSettings();
                this.DialogResult = DialogResult.OK; this.Close();
            };
            this.Controls.Add(ok);

            Button cancel = new Button();
            cancel.Text = "Exit";
            cancel.Location = new Point(620, 622); cancel.Size = new Size(120, 36);
            cancel.FlatStyle = FlatStyle.Flat; cancel.BackColor = Color.FromArgb(55, 60, 68); cancel.ForeColor = Color.White;
            cancel.Click += delegate { this.DialogResult = DialogResult.Cancel; this.Close(); };
            this.Controls.Add(cancel);
            this.AcceptButton = ok; this.CancelButton = cancel;

            audit.Text = host.SafetyAuditReport();
        }
    }
    public class MainForm : Form {
        const string APP_NAME = "KRiLL Share And Borrow Resources";
        public const string VERSION = "1.4 (Easy Friends + Resource Borrow + Credits)";
        const int DEFAULT_PORT = 47831;
        const string PROTOCOL = "krill-share-v2-tls";
        const int MAX_CONCURRENT = 4;
        const int MAX_REQ_PER_MIN = 18;
        const int MAX_HEADER_BYTES = 8192;
        const int BORROW_CAP_SECONDS = 3600;
        const int CREDIT_MAX_SECONDS = 7200;
        const int MAX_RAM_MB = 512;
        const string GITHUB_RELEASES_API = "https://api.github.com/repos/kittywantswing/KRiLL-.BAT-runner/releases/latest";
        const SslProtocols TLS_SUITE = (SslProtocols)0x00000C30;

        Label lblStatus; Label lblLocal; Label lblPeer; Label lblIdle; Label lblCredit; Label lblFriendsStatus;
        TextBox txtPort; TextBox txtPeerHost; TextBox txtPeerPort; TextBox txtToken;
        TextBox txtLog; TextBox txtAllowPeer; TextBox txtCertPin; TextBox txtMyFp; TextBox txtFriendCode;
        ListBox lstFriends;
        CheckBox chkIdleOnly; CheckBox chkEnableWorker; CheckBox chkAutoRefresh; CheckBox chkLoopbackOnly;
        CheckBox chkLendWhenFriendsAway; CheckBox chkAutoFriend;
        NumericUpDown nudIdleSec; NumericUpDown nudBenchSec;
        Button btnStart; Button btnStop; Button btnRefresh; Button btnConnect; Button btnRunBench;
        Button btnCopyStatus; Button btnSave; Button btnCopyFp; Button btnExportCert; Button btnPinPeer;
        Button btnSecCheck; Button btnOpenSecurity;
        Button btnAddFriend; Button btnRemoveFriend; Button btnCopyFriendCode; Button btnSendRequest;
        Button btnPingFriends; Button btnGrantCredit; Button btnRandomPeer; Button btnSettings; Button btnNewToken;
        Button btnBorrowRam; Button btnBorrowGpu; Button btnDisc; Button btnUpd;
        Label lblDefender; Label lblFirewall; Label lblSecAdvice;
        NotifyIcon trayIcon; bool reallyExit = false; Color uiAccent = Color.FromArgb(52, 90, 78);
        System.Windows.Forms.Timer uiTimer; System.Windows.Forms.Timer iconTimer;
        PictureBox iconBox; float iconAngle = 0f; Bitmap iconBmp;

        TcpListener tcpListener;
        X509Certificate2 serverCert;
        string myFingerprint = "";
        volatile string lastPeerFingerprint = "";
        Thread serverThread;
        volatile bool serverRunning = false;
        volatile SettingsSnapshot settings = new SettingsSnapshot();
        object settingsLock = new object();
        volatile string lastPeerJson = "";
        volatile string lastLocalJson = "";
        volatile bool workerBusy = false;
        volatile string workerLastResult = "none";
        int activeConnections = 0;
        object rateLock = new object();
        Dictionary<string, List<DateTime>> requestTimes = new Dictionary<string, List<DateTime>>();
        DateTime lastPresenceCheck = DateTime.MinValue;
        object logLock = new object();
        string configPath;
        string configEncPath;
        string configDir;
        static readonly byte[] CONFIG_ENTROPY = Encoding.UTF8.GetBytes("KRiLL-ShareSpecs-v2");

        public MainForm() {
            this.Text = APP_NAME + " v" + VERSION;
            this.Size = new Size(1340, 1000);
            this.MinimumSize = new Size(1180, 760);
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = Color.FromArgb(18, 22, 28);
            this.ForeColor = Color.FromArgb(230, 236, 242);
            this.Font = new Font("Segoe UI", 9f);
            this.AutoScaleMode = AutoScaleMode.Dpi;
            this.AutoScroll = true;
            try { this.Icon = BuildIcon(); } catch {}
            LoadKrillTheme();

            configDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "KRiLL");
            configPath = Path.Combine(configDir, "share_your_specs.cfg");
            configEncPath = Path.Combine(configDir, "share_your_specs.cfg.enc");

            BuildUi();
            LoadConfig();
            try { serverCert = CreateSelfSignedCert(); myFingerprint = Sha256Hex(serverCert.RawData); txtMyFp.Text = myFingerprint; }
            catch (Exception ex) { txtMyFp.Text = "CERT ERROR: " + ex.Message; Log("Certificate creation failed: " + ex.Message); }
            CaptureSettings();
            RefreshLocalSpecs();
            UpdateIdleLabel();
            CheckSecurityStatus();
            UpdateFriendUi();
            UpdateCreditUi();
            ThreadPool.QueueUserWorkItem(delegate { PresenceCheck(); });

            InitTray();
            if (settings.CheckForUpdates) CheckForUpdatesAsync(this, null);

            uiTimer = new System.Windows.Forms.Timer();
            uiTimer.Interval = 1000;
            uiTimer.Tick += delegate {
                CaptureSettings();
                UpdateIdleLabel();
                if (chkAutoRefresh.Checked) RefreshLocalSpecs(false);
                if ((DateTime.UtcNow - lastPresenceCheck).TotalSeconds > 5) ThreadPool.QueueUserWorkItem(delegate { PresenceCheck(); });
            };
            uiTimer.Start();

            iconTimer = new System.Windows.Forms.Timer();
            iconTimer.Interval = 50;
            iconTimer.Tick += delegate { iconAngle += 6f; if (iconAngle >= 360f) iconAngle -= 360f; if (iconBox != null) iconBox.Invalidate(); };
            iconTimer.Start();
        }

        public bool OpenSettingsOnStart {
            get { return settings.OpenSettingsOnStart; }
            set { lock (settingsLock) settings.OpenSettingsOnStart = value; }
        }
        public bool FriendDualInactivityRandomization {
            get { return settings.FriendDualInactivityRandomization; }
            set { lock (settingsLock) settings.FriendDualInactivityRandomization = value; }
        }
        public bool RandomizeSelect {
            get { return settings.RandomizeSelect; }
            set { lock (settingsLock) settings.RandomizeSelect = value; }
        }
        public bool RunInBackground {
            get { return settings.RunInBackground; }
            set { lock (settingsLock) settings.RunInBackground = value; }
        }
        public bool CheckForUpdates {
            get { return settings.CheckForUpdates; }
            set { lock (settingsLock) settings.CheckForUpdates = value; }
        }
        public string UpdateStatus = "";

        public static string KrillSettingsPath() {
            string[] candidates = new string[] {
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "KRiLL", "utility", "krill_settings.ini"),
                @"C:\KRiLL\utility\krill_settings.ini"
            };
            for (int i = 0; i < candidates.Length; i++) if (File.Exists(candidates[i])) return candidates[i];
            return candidates[0];
        }
        void LoadKrillTheme() {
            try {
                string p = KrillSettingsPath();
                if (!File.Exists(p)) return;
                bool dark = true; int r = 52, g = 90, b = 78;
                string[] lines = File.ReadAllLines(p);
                for (int i = 0; i < lines.Length; i++) {
                    int eq = lines[i].IndexOf('=');
                    if (eq <= 0) continue;
                    string k = lines[i].Substring(0, eq).Trim();
                    string v = lines[i].Substring(eq + 1).Trim();
                    if (k.Equals("DarkMode", StringComparison.OrdinalIgnoreCase)) dark = v != "0" && !v.Equals("false", StringComparison.OrdinalIgnoreCase);
                    else if (k.Equals("AccentR", StringComparison.OrdinalIgnoreCase)) int.TryParse(v, out r);
                    else if (k.Equals("AccentG", StringComparison.OrdinalIgnoreCase)) int.TryParse(v, out g);
                    else if (k.Equals("AccentB", StringComparison.OrdinalIgnoreCase)) int.TryParse(v, out b);
                }
                r = Math.Max(0, Math.Min(255, r)); g = Math.Max(0, Math.Min(255, g)); b = Math.Max(0, Math.Min(255, b));
                uiAccent = Color.FromArgb(r, g, b);
                this.BackColor = dark ? Color.FromArgb(18, 22, 28) : Color.FromArgb(240, 242, 245);
                this.ForeColor = dark ? Color.FromArgb(230, 236, 242) : Color.FromArgb(24, 28, 34);
            } catch {}
        }

        void InitTray() {
            try {
                trayIcon = new NotifyIcon();
                trayIcon.Icon = BuildIcon();
                trayIcon.Text = APP_NAME + " v" + VERSION;
                trayIcon.Visible = true;
                trayIcon.DoubleClick += delegate { ShowFromTray(); };
                ContextMenu cm = new ContextMenu();
                cm.MenuItems.Add("Show KRiLL", delegate { ShowFromTray(); });
                cm.MenuItems.Add("View Disclaimer", delegate { WarningForm.ShowDisclaimer(this); });
                cm.MenuItems.Add("Stop Host", delegate { StopServer(); });
                cm.MenuItems.Add("Exit", delegate { reallyExit = true; CleanupTray(); StopServer(); SaveConfig(); Application.Exit(); });
                trayIcon.ContextMenu = cm;
            } catch {}
        }
        void HideToTray() {
            Ui(delegate {
                this.Hide();
                try { if (trayIcon != null) trayIcon.ShowBalloonTip(2000, APP_NAME, "Running in background/tray. Double-click to restore.", ToolTipIcon.Info); } catch {}
                Log("Minimized to tray (background mode).");
            });
        }
        void ShowFromTray() {
            Ui(delegate { this.Show(); this.WindowState = FormWindowState.Normal; this.BringToFront(); });
        }
        public void CleanupTray() {
            try { if (trayIcon != null) { trayIcon.Visible = false; trayIcon.Dispose(); trayIcon = null; } } catch {}
        }

        public static void CheckForUpdatesAsync(MainForm host, Label lbl) {
            ThreadPool.QueueUserWorkItem(delegate {
                string msg = "GitHub update check: unavailable";
                try {
                    HttpWebRequest req = (HttpWebRequest)WebRequest.Create(GITHUB_RELEASES_API);
                    req.UserAgent = "KRiLL-ShareSpecs/1.4";
                    req.Accept = "application/vnd.github+json";
                    req.Timeout = 6000; req.ReadWriteTimeout = 6000;
                    using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
                    using (StreamReader sr = new StreamReader(resp.GetResponseStream())) {
                        string tag = JsonGet(sr.ReadToEnd(), "tag_name");
                        msg = tag.Length > 0
                            ? ("Latest GitHub release: " + tag + " (read-only check; nothing downloaded/installed)")
                            : "GitHub update check: no release tag found";
                    }
                } catch (Exception ex) { msg = "GitHub update check: could not reach GitHub (" + ex.Message + ")"; }
                if (host != null) {
                    host.UpdateStatus = msg;
                    host.Ui(delegate { if (lbl != null && !lbl.IsDisposed) lbl.Text = msg; });
                    host.Log(msg);
                } else Console.WriteLine(msg);
            });
        }

        public static int SelfTest() {
            StringBuilder sb = new StringBuilder();
            sb.AppendLine("SELFTEST_START " + DateTime.UtcNow.ToString("o"));
            try {
                SettingsSnapshot sn = new SettingsSnapshot();
                sb.AppendLine("OK settings port=" + sn.Port);
                sb.AppendLine("OK protocol " + PROTOCOL);
                Dictionary<string, string> qs = ParseQuery("token=abc&seconds=3&resource=ram&mb=256");
                sb.AppendLine(qs["resource"] == "ram" && qs["mb"] == "256" ? "OK query" : "FAIL query");
                string j = "{\"resources\":[\"cpu\",\"ram\",\"gpu-info\"],\"earnedBySharing\":true}";
                sb.AppendLine(JsonGet(j, "earnedBySharing") == "true" ? "OK jsonget" : "FAIL jsonget");
                sb.AppendLine("OK clamp " + ClampCredit(99999));
                sb.AppendLine("OK krill theme path " + KrillSettingsPath());
                sb.AppendLine("OK sha256 " + Sha256Hex(Encoding.UTF8.GetBytes("krill")).Substring(0, 12));
                sb.AppendLine("SELFTEST_PASS");
            } catch (Exception ex) { sb.AppendLine("SELFTEST_FAIL " + ex.Message); }
            string outPath = Path.Combine(Path.GetTempPath(), "krill_share_selftest.txt");
            File.WriteAllText(outPath, sb.ToString(), Encoding.UTF8);
            Console.Write(sb.ToString());
            return sb.ToString().IndexOf("SELFTEST_FAIL", StringComparison.Ordinal) >= 0 ? 1 : 0;
        }
        public void SaveAllSettings() {
            CaptureSettings(); SaveConfig(); UpdateFriendUi(); UpdateCreditUi(); UpdateIdleLabel();
        }
        public string SafetyAuditReport() {
            SettingsSnapshot s = settings;
            StringBuilder sb = new StringBuilder();
            bool certOk = serverCert != null && serverCert.HasPrivateKey && IsHex(myFingerprint, 64);
            sb.AppendLine((certOk ? "[OK] " : "[FAIL] ") + "TLS 2048-bit cert with private key + SHA-256 pin (" + (certOk ? myFingerprint.Substring(0, 12) + "..." : "missing") + ")");
            sb.AppendLine((s.Token.Length >= 16 ? "[OK] " : "[FAIL] ") + "Shared pairing token strength: " + s.Token.Length + " chars (min 16)");
            sb.AppendLine((chkIdleOnly.Checked ? "[OK] " : "[WARN] ") + "Idle-only gate: " + (chkIdleOnly.Checked ? "ON (threshold " + s.IdleThreshold + "s)" : "OFF"));
            sb.AppendLine("[OK] TLS-only transport (no plaintext HTTP listener), GET-only, header cap " + MAX_HEADER_BYTES + " bytes");
            sb.AppendLine("[OK] Limits: max " + MAX_CONCURRENT + " concurrent TLS conns, " + MAX_REQ_PER_MIN + " req/min per IP");
            sb.AppendLine("[OK] No remote shell / arbitrary code execution endpoints");
            sb.AppendLine("[OK] Friend cert SHA-256 pinning + input sanitization (max 50 friends)");
            sb.AppendLine("[OK] Startup safety warning/disclaimer before main window + View Disclaimer anytime");
            sb.AppendLine("[OK] Read-only GitHub update check (no silent installs), background/tray mode, KRiLL theme sync");
            sb.AppendLine("[OK] DPAPI-encrypted settings: " + (File.Exists(configEncPath) ? "present" : "will be created on save"));
            sb.AppendLine((lblDefender != null && lblDefender.Text.IndexOf("[OK]") >= 0 ? "[OK] " : "[WARN] ") + lblDefender.Text);
            sb.AppendLine((lblFirewall != null && lblFirewall.Text.IndexOf("ON", StringComparison.OrdinalIgnoreCase) >= 0 ? "[OK] " : "[WARN] ") + lblFirewall.Text);
            sb.AppendLine("[INFO] RandomizeSelect=" + (s.RandomizeSelect ? "ON" : "OFF")
                + " | FriendDualInactivityRandomization=" + (s.FriendDualInactivityRandomization ? "ON" : "OFF")
                + " | OpenSettingsOnStart=" + (s.OpenSettingsOnStart ? "ON" : "OFF"));
            return sb.ToString();
        }
        public static void OpenGitHub() {
            try { Process.Start(new ProcessStartInfo("https://github.com/kittywantswing/KRiLL-.BAT-runner") { UseShellExecute = true }); }
            catch (Exception ex) { MessageBox.Show("Could not open GitHub: " + ex.Message); }
        }

        Icon BuildIcon() {
            try {
                byte[] bytes = Convert.FromBase64String(KRILL_ICON_B64);
                using (MemoryStream ms = new MemoryStream(bytes)) { iconBmp = new Bitmap(ms); }
                return Icon.FromHandle(new Bitmap(iconBmp, new Size(32,32)).GetHicon());
            } catch { return SystemIcons.Application; }
        }

        void BuildUi() {
            Panel top = new Panel();
            top.Dock = DockStyle.Top; top.Height = 86; top.BackColor = Color.FromArgb(24, 30, 38);
            this.Controls.Add(top);
            iconBox = new PictureBox();
            iconBox.Size = new Size(60, 60); iconBox.Location = new Point(12, 11);
            iconBox.BackColor = Color.Transparent; iconBox.Paint += IconBox_Paint;
            iconBox.Cursor = Cursors.Hand;
            ToolTip iconTip = new ToolTip(); iconTip.SetToolTip(iconBox, "KRiLL on GitHub - click to open the repository");
            iconBox.Click += delegate { MainForm.OpenGitHub(); };
            top.Controls.Add(iconBox);
            Label title = new Label();
            title.Text = APP_NAME.Replace("_"," ") + "  -  Share with Friends, Lend when Idle";
            title.Font = new Font("Segoe UI Semibold", 16f, FontStyle.Bold);
            title.ForeColor = Color.FromArgb(120, 220, 180); title.AutoSize = true; title.Location = new Point(82, 10);
            top.Controls.Add(title);
            Label sub = new Label();
            sub.Text = "TLS + cert pinning + token + peer allowlist + usage-based borrow credit (earn by lending) | CPU/RAM/GPU borrow | No remote code execution | View Disclaimer anytime";
            sub.Font = new Font("Segoe UI", 8.8f); sub.ForeColor = Color.FromArgb(170, 185, 200);
            sub.AutoSize = true;             sub.Location = new Point(84, 46);
            top.Controls.Add(sub);
            btnSettings = MakeButton("Settings / Safety", 966, 14, 110, 28);
            btnSettings.Click += delegate { using (SettingsForm sf = new SettingsForm(this)) { if (sf.ShowDialog(this) == DialogResult.OK) Log("Settings saved (DPAPI)."); } };
            top.Controls.Add(btnSettings);
            btnNewToken = MakeButton("New Token", 1080, 14, 70, 28);
            btnNewToken.Click += delegate { txtToken.Text = "krill-" + RandomToken(32); CaptureSettings(); SaveConfig(); UpdateFriendUi(); Log("New strong shared token generated (share your updated friend code)."); };
            top.Controls.Add(btnNewToken);
            btnUpd = MakeButton("Check Update", 1154, 14, 78, 28);
            btnUpd.Click += delegate { CheckForUpdatesAsync(this, null); };
            top.Controls.Add(btnUpd);
            btnDisc = MakeButton("View Disclaimer", 1236, 14, 78, 28);
            btnDisc.Click += delegate { WarningForm.ShowDisclaimer(this); };
            top.Controls.Add(btnDisc);

            Panel left = new Panel();
            left.Dock = DockStyle.Left; left.Width = 530; left.Padding = new Padding(8);
            left.BackColor = Color.FromArgb(18, 22, 28);
            left.AutoScroll = true; left.AutoScrollMinSize = new Size(510, 900);
            this.Controls.Add(left);
            Panel right = new Panel();
            right.Dock = DockStyle.Fill; right.Padding = new Padding(8);
            right.BackColor = Color.FromArgb(18, 22, 28);
            right.AutoScroll = true;
            this.Controls.Add(right);

            GroupBox gbMode = MakeGroup("Encrypted Host", 504, 290);
            gbMode.Location = new Point(8, 8); left.Controls.Add(gbMode);
            AddLabel(gbMode, "Port:", 12, 24); txtPort = MakeBox(gbMode, DEFAULT_PORT.ToString(), 12, 42, 70);
            AddLabel(gbMode, "Idle sec:", 96, 24);
            nudIdleSec = MakeNum(gbMode, 120, 15, 3600, 96, 42, 70);
            chkIdleOnly = MakeCheck(gbMode, "Idle only", 185, 24, true);
            chkLoopbackOnly = MakeCheck(gbMode, "Loopback only", 185, 46, false);
            chkEnableWorker = MakeCheck(gbMode, "Allow bounded CPU benchmark (no shell/code execution)", 12, 72, true);
            AddLabel(gbMode, "Shared secret token:", 12, 98); txtToken = MakeBox(gbMode, "krill-" + RandomToken(16), 12, 116, 478);
            AddLabel(gbMode, "Allowed peer IP/host (* = any with token/friend):", 12, 144); txtAllowPeer = MakeBox(gbMode, "*", 12, 162, 478);
            AddLabel(gbMode, "My TLS cert SHA-256 (share with friends):", 12, 190); txtMyFp = MakeBox(gbMode, "", 12, 208, 340);
            btnCopyFp = MakeButton("Copy FP", 360, 205, 52, 24); btnCopyFp.Click += delegate { try { Clipboard.SetText(txtMyFp.Text); Log("Cert fingerprint copied."); } catch {} }; gbMode.Controls.Add(btnCopyFp);
            btnExportCert = MakeButton("Export PEM", 416, 205, 48, 24); btnExportCert.Click += delegate { ExportPublicCert(); }; gbMode.Controls.Add(btnExportCert);
            btnStart = MakeButton("Start HTTPS Host", 12, 246, 155, 28); btnStart.Click += delegate { StartServer(); }; gbMode.Controls.Add(btnStart);
            btnStop = MakeButton("Stop Host", 175, 246, 115, 28); btnStop.Click += delegate { StopServer(); }; btnStop.Enabled = false; gbMode.Controls.Add(btnStop);
            btnSave = MakeButton("Save Encrypted", 298, 246, 166, 28); btnSave.Click += delegate { SaveConfig(); Log("Settings + credit + friends saved (DPAPI)."); }; gbMode.Controls.Add(btnSave);

            GroupBox gbFriends = MakeGroup("Friends / Easy Friending / Usage-Based Credit", 504, 320);
            gbFriends.Location = new Point(8, 306); left.Controls.Add(gbFriends);
            lblCredit = new Label(); lblCredit.Location = new Point(12, 22); lblCredit.Size = new Size(478, 40);
            lblCredit.Font = new Font("Consolas", 9f); lblCredit.ForeColor = Color.FromArgb(150, 230, 180);
            gbFriends.Controls.Add(lblCredit);
            lblFriendsStatus = new Label(); lblFriendsStatus.Location = new Point(12, 64); lblFriendsStatus.Size = new Size(478, 22);
            lblFriendsStatus.ForeColor = Color.FromArgb(180, 205, 240);
            gbFriends.Controls.Add(lblFriendsStatus);
            lstFriends = new ListBox(); lstFriends.Location = new Point(12, 90); lstFriends.Size = new Size(478, 112);
            lstFriends.BackColor = Color.FromArgb(12, 14, 18); lstFriends.ForeColor = Color.FromArgb(210, 225, 215);
            lstFriends.Font = new Font("Consolas", 8.5f);
            gbFriends.Controls.Add(lstFriends);
            btnAddFriend = MakeButton("Add Friend", 12, 210, 95, 26); btnAddFriend.Click += delegate { AddFriendDialog(); }; gbFriends.Controls.Add(btnAddFriend);
            btnRemoveFriend = MakeButton("Remove", 113, 210, 80, 26); btnRemoveFriend.Click += delegate { RemoveFriend(); }; gbFriends.Controls.Add(btnRemoveFriend);
            btnCopyFriendCode = MakeButton("Copy My Code", 199, 210, 105, 26); btnCopyFriendCode.Click += delegate { CopyFriendCode(); }; gbFriends.Controls.Add(btnCopyFriendCode);
            btnPingFriends = MakeButton("Ping Friends", 310, 210, 95, 26); btnPingFriends.Click += delegate { ThreadPool.QueueUserWorkItem(delegate { PresenceCheck(); }); }; gbFriends.Controls.Add(btnPingFriends);
            btnGrantCredit = MakeButton("Credit info", 411, 210, 79, 26); btnGrantCredit.Click += delegate { ShowCreditInfo(); }; gbFriends.Controls.Add(btnGrantCredit);
            chkLendWhenFriendsAway = MakeCheck(gbFriends, "Lend to others when friends are absent (default ON)", 12, 244, true);
            chkAutoFriend = MakeCheck(gbFriends, "Auto-accept friend requests (default ON)", 12, 266, true);
            AddLabel(gbFriends, "My friend code (send to a friend):", 12, 288);
            txtFriendCode = MakeBox(gbFriends, "", 195, 285, 295); txtFriendCode.ReadOnly = true;

            GroupBox gbPeer = MakeGroup("Choose / Connect to a Peer (borrow CPU/RAM/GPU)", 504, 230);
            gbPeer.Location = new Point(8, 630); left.Controls.Add(gbPeer);
            AddLabel(gbPeer, "Peer host/IP:", 12, 24); txtPeerHost = MakeBox(gbPeer, "127.0.0.1", 12, 42, 165);
            AddLabel(gbPeer, "Port:", 190, 24); txtPeerPort = MakeBox(gbPeer, DEFAULT_PORT.ToString(), 190, 42, 60);
            btnConnect = MakeButton("Fetch Peer Specs", 265, 40, 130, 28); btnConnect.Click += delegate { FetchPeerSpecs(); }; gbPeer.Controls.Add(btnConnect);
            AddLabel(gbPeer, "Expected cert SHA-256 (pin; blank = accept any self-signed + warn):", 12, 82);
            txtCertPin = MakeBox(gbPeer, "", 12, 100, 320);
            btnPinPeer = MakeButton("Pin Current", 338, 98, 128, 26); btnPinPeer.Click += delegate { PinCurrentPeer(); }; gbPeer.Controls.Add(btnPinPeer);
            AddLabel(gbPeer, "Borrow seconds (limited by credit):", 12, 134);
            nudBenchSec = MakeNum(gbPeer, 3, 1, 7200, 150, 130, 72);
            nudBenchSec.ValueChanged += delegate { CaptureSettings(); };
            btnRunBench = MakeButton("Borrow CPU (uses credit)", 12, 160, 180, 28); btnRunBench.Click += delegate { RunPeerBench(); }; gbPeer.Controls.Add(btnRunBench);
            btnSendRequest = MakeButton("Send Friend Request", 200, 160, 160, 28); btnSendRequest.Click += delegate { SendFriendRequest(); }; gbPeer.Controls.Add(btnSendRequest);
            btnRandomPeer = MakeButton("Random Peer", 364, 160, 126, 28); btnRandomPeer.Click += delegate { RandomizePeerSelect(); }; gbPeer.Controls.Add(btnRandomPeer);
            btnBorrowRam = MakeButton("Borrow RAM", 12, 192, 140, 26); btnBorrowRam.Click += delegate { BorrowResource("ram", 256); }; gbPeer.Controls.Add(btnBorrowRam);
            btnBorrowGpu = MakeButton("Borrow GPU/Probe", 160, 192, 160, 26); btnBorrowGpu.Click += delegate { BorrowResource("gpu", 256); }; gbPeer.Controls.Add(btnBorrowGpu);

            GroupBox gbStatus = MakeGroup("Status / Peer Result", 776, 180);
            gbStatus.Dock = DockStyle.Top; gbStatus.Height = 180; right.Controls.Add(gbStatus);
            lblStatus = new Label(); lblStatus.Location = new Point(12, 22); lblStatus.Size = new Size(740, 36);
            lblStatus.ForeColor = Color.FromArgb(255, 210, 120); lblStatus.Font = new Font("Segoe UI", 9.5f, FontStyle.Bold);
            lblStatus.Text = "HTTPS Host stopped."; gbStatus.Controls.Add(lblStatus);
            lblIdle = new Label(); lblIdle.Location = new Point(12, 58); lblIdle.Size = new Size(740, 22); lblIdle.ForeColor = Color.FromArgb(170, 200, 255);
            gbStatus.Controls.Add(lblIdle);
            lblPeer = new Label(); lblPeer.Location = new Point(12, 82); lblPeer.Size = new Size(740, 90);
            lblPeer.Font = new Font("Consolas", 8.5f); lblPeer.ForeColor = Color.FromArgb(205, 225, 200); lblPeer.Text = "Peer: none";
            lblPeer.AutoEllipsis = true;
            gbStatus.Controls.Add(lblPeer);

            GroupBox gbSec = MakeGroup("Protection Status (read-only)", 776, 140);
            gbSec.Dock = DockStyle.Top; gbSec.Height = 140; right.Controls.Add(gbSec);
            right.Controls.SetChildIndex(gbSec, 1);
            lblDefender = new Label(); lblDefender.Location = new Point(12, 22); lblDefender.Size = new Size(612, 22); lblDefender.ForeColor = Color.FromArgb(210, 230, 210);
            lblFirewall = new Label(); lblFirewall.Location = new Point(12, 46); lblFirewall.Size = new Size(612, 22); lblFirewall.ForeColor = Color.FromArgb(210, 230, 210);
            lblSecAdvice = new Label(); lblSecAdvice.Location = new Point(12, 70); lblSecAdvice.Size = new Size(612, 34); lblSecAdvice.ForeColor = Color.FromArgb(170, 185, 200);
            lblSecAdvice.Text = "Never installs/modifies antivirus. Use only with people you trust; see startup warning.";
            gbSec.Controls.Add(lblDefender); gbSec.Controls.Add(lblFirewall); gbSec.Controls.Add(lblSecAdvice);
            btnSecCheck = MakeButton("Re-check", 12, 100, 95, 24); btnSecCheck.Click += delegate { CheckSecurityStatus(); }; gbSec.Controls.Add(btnSecCheck);
            btnOpenSecurity = MakeButton("Open Windows Security", 115, 100, 180, 24); btnOpenSecurity.Click += delegate { try { Process.Start("ms-settings:windowsdefender"); } catch { try { Process.Start("control.exe", "/name Microsoft.WindowsSecurityCenter"); } catch (Exception ex) { Log("Could not open Windows Security: " + ex.Message); } } }; gbSec.Controls.Add(btnOpenSecurity);

            GroupBox gbLocal = MakeGroup("This Machine", 776, 150);
            gbLocal.Dock = DockStyle.Top; gbLocal.Height = 150; right.Controls.Add(gbLocal);
            right.Controls.SetChildIndex(gbLocal, 2);
            lblLocal = new Label(); lblLocal.Location = new Point(12, 22); lblLocal.Size = new Size(612, 105);
            lblLocal.Font = new Font("Consolas", 8.8f); lblLocal.ForeColor = Color.FromArgb(210, 225, 235);
            gbLocal.Controls.Add(lblLocal);
            btnRefresh = MakeButton("Refresh", 12, 116, 85, 26); btnRefresh.Click += delegate { RefreshLocalSpecs(); }; gbLocal.Controls.Add(btnRefresh);
            chkAutoRefresh = MakeCheck(gbLocal, "Auto refresh", 110, 120, true);
            btnCopyStatus = MakeButton("Copy Status JSON", 440, 116, 180, 26); btnCopyStatus.Click += delegate { try { Clipboard.SetText(lastLocalJson); Log("Status JSON copied."); } catch {} }; gbLocal.Controls.Add(btnCopyStatus);

            GroupBox gbLog = MakeGroup("Log / Encrypted Protocol", 776, 260);
            gbLog.Dock = DockStyle.Fill; right.Controls.Add(gbLog);
            right.Controls.SetChildIndex(gbLog, 0);
            txtLog = new TextBox(); txtLog.Multiline = true; txtLog.ScrollBars = ScrollBars.Both;
            txtLog.ReadOnly = true; txtLog.WordWrap = false;
            txtLog.BackColor = Color.FromArgb(12, 14, 18); txtLog.ForeColor = Color.FromArgb(180, 220, 180);
            txtLog.Font = new Font("Consolas", 8.8f);
            txtLog.Location = new Point(12, 22); txtLog.Dock = DockStyle.Fill;
            gbLog.Controls.Add(txtLog);
            this.FormClosing += delegate(object sender, FormClosingEventArgs e) {
                if (!reallyExit && settings.RunInBackground && trayIcon != null) { e.Cancel = true; HideToTray(); }
                else { CleanupTray(); StopServer(); SaveConfig(); }
            };
        }

        GroupBox MakeGroup(string text, int w, int h) {
            GroupBox g = new GroupBox(); g.Text = text; g.Size = new Size(w, h);
            g.ForeColor = Color.FromArgb(150, 210, 180); g.BackColor = Color.FromArgb(24, 29, 36);
            return g;
        }
        void AddLabel(Control p, string text, int x, int y) {
            Label l = new Label(); l.Text = text; l.Location = new Point(x, y); l.AutoSize = true; l.ForeColor = Color.FromArgb(210, 220, 230); p.Controls.Add(l);
        }
        TextBox MakeBox(Control p, string text, int x, int y, int w) {
            TextBox t = new TextBox(); t.Text = text; t.Location = new Point(x, y); t.Width = w;
            t.BackColor = Color.FromArgb(34, 40, 48); t.ForeColor = Color.FromArgb(235, 240, 245); t.BorderStyle = BorderStyle.FixedSingle;
            p.Controls.Add(t); return t;
        }
        NumericUpDown MakeNum(Control p, int val, int min, int max, int x, int y, int w) {
            NumericUpDown n = new NumericUpDown(); n.Location = new Point(x, y); n.Width = w;
            n.Minimum = min; n.Maximum = max; n.Value = val;
            n.BackColor = Color.FromArgb(34, 40, 48); n.ForeColor = Color.FromArgb(235, 240, 245);
            p.Controls.Add(n); return n;
        }
        CheckBox MakeCheck(Control p, string text, int x, int y, bool val) {
            CheckBox c = new CheckBox(); c.Text = text; c.Location = new Point(x, y); c.AutoSize = true;
            c.Checked = val; c.ForeColor = this.ForeColor; p.Controls.Add(c); return c;
        }
        Button MakeButton(string text, int x, int y, int w, int h) {
            Button b = new Button(); b.Text = text; b.Location = new Point(x, y); b.Size = new Size(w, h);
            b.FlatStyle = FlatStyle.Flat; b.BackColor = uiAccent; b.ForeColor = Color.White;
            return b;
        }
        void IconBox_Paint(object sender, PaintEventArgs e) {
            e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
            e.Graphics.Clear(Color.Transparent);
            if (iconBmp == null) return;
            GraphicsState st = e.Graphics.Save();
            e.Graphics.TranslateTransform(iconBox.Width / 2f, iconBox.Height / 2f);
            e.Graphics.RotateTransform(iconAngle);
            e.Graphics.TranslateTransform(-iconBox.Width / 2f, -iconBox.Height / 2f);
            e.Graphics.DrawImage(iconBmp, new Rectangle(3, 3, iconBox.Width - 6, iconBox.Height - 6));
            e.Graphics.Restore(st);
        }

        void Log(string msg) {
            string line = "[" + DateTime.Now.ToString("HH:mm:ss") + "] " + msg;
            lock (logLock) {
                try {
                    if (txtLog.IsDisposed) return;
                    if (txtLog.InvokeRequired) { txtLog.BeginInvoke(new Action(delegate { AppendLog(line); })); }
                    else AppendLog(line);
                } catch { }
            }
        }
        void AppendLog(string line) {
            txtLog.AppendText(line + Environment.NewLine);
            if (txtLog.TextLength > 60000) txtLog.Text = txtLog.Text.Substring(txtLog.TextLength - 40000);
        }
        void Ui(Action a) {
            try { if (this.IsDisposed) return; if (this.InvokeRequired) this.BeginInvoke(a); else a(); } catch {}
        }

        void CaptureSettings() {
            SettingsSnapshot sn = new SettingsSnapshot();
            sn.Token = (txtToken.Text ?? "").Trim();
            sn.AllowPeer = (txtAllowPeer.Text ?? "").Trim();
            int p; if (!int.TryParse((txtPort.Text ?? "").Trim(), out p)) p = DEFAULT_PORT; sn.Port = p;
            sn.PeerHost = (txtPeerHost.Text ?? "").Trim();
            sn.PeerPort = (txtPeerPort.Text ?? "").Trim();
            sn.CertPin = (txtCertPin.Text ?? "").Trim();
            sn.IdleThreshold = (int)nudIdleSec.Value;
            sn.BenchSeconds = (int)nudBenchSec.Value;
            sn.IdleOnly = chkIdleOnly.Checked;
            sn.WorkerEnabled = chkEnableWorker.Checked;
            sn.AutoRefresh = chkAutoRefresh.Checked;
            sn.LoopbackOnly = chkLoopbackOnly.Checked;
            sn.LendWhenFriendsAway = chkLendWhenFriendsAway.Checked;
            sn.AutoFriend = chkAutoFriend.Checked;
            lock (settingsLock) {
                sn.CreditSeconds = settings.CreditSeconds;
                sn.LentSeconds = settings.LentSeconds;
                sn.BorrowedSeconds = settings.BorrowedSeconds;
                sn.PeerId = settings.PeerId;
                sn.DisplayName = settings.DisplayName;
                sn.Friends = new List<FriendEntry>(settings.Friends);
                sn.FriendsAllAbsent = settings.FriendsAllAbsent;
                sn.FriendsOnline = settings.FriendsOnline;
                sn.OpenSettingsOnStart = settings.OpenSettingsOnStart;
                sn.FriendDualInactivityRandomization = settings.FriendDualInactivityRandomization;
                sn.RandomizeSelect = settings.RandomizeSelect;
            }
            settings = sn;
        }

        void UpdateCreditUi() {
            SettingsSnapshot s = settings;
            Ui(delegate {
                lblCredit.Text = "Borrow credit: " + Math.Max(0, Math.Floor(s.CreditSeconds)).ToString(CultureInfo.InvariantCulture) + "s / " + BORROW_CAP_SECONDS.ToString(CultureInfo.InvariantCulture)
                    + "s | Lent: " + Math.Floor(s.LentSeconds).ToString(CultureInfo.InvariantCulture) + "s | Borrowed: " + Math.Floor(s.BorrowedSeconds).ToString(CultureInfo.InvariantCulture)
                    + "s | PeerID: " + s.PeerId.Substring(0, Math.Min(8, s.PeerId.Length));
                try {
                    int maxSec = Math.Max(1, Math.Min(BORROW_CAP_SECONDS, (int)Math.Floor(s.CreditSeconds)));
                    if (nudBenchSec != null) {
                        nudBenchSec.Maximum = Math.Max(1, maxSec);
                        if (nudBenchSec.Value > nudBenchSec.Maximum) nudBenchSec.Value = nudBenchSec.Maximum;
                        if (nudBenchSec.Value < 1) nudBenchSec.Value = 1;
                    }
                } catch {}
                try {
                    int maxSec = Math.Max(1, Math.Min(BORROW_CAP_SECONDS, (int)Math.Floor(s.CreditSeconds)));
                    if (nudBenchSec != null) {
                        nudBenchSec.Maximum = Math.Max(1, maxSec);
                        if (nudBenchSec.Value > nudBenchSec.Maximum) nudBenchSec.Value = nudBenchSec.Maximum;
                        if (nudBenchSec.Value < 1) nudBenchSec.Value = 1;
                    }
                } catch {}
                string openLend = (s.LendWhenFriendsAway && s.FriendsAllAbsent) ? "OPEN LENDING TO OTHERS (friends absent)" : "Friends-first sharing";
                lblFriendsStatus.Text = "Friends: " + s.Friends.Count + " | Online: " + s.FriendsOnline + " | " + openLend;
            });
        }
        void UpdateFriendUi() {
            SettingsSnapshot s = settings;
            Ui(delegate {
                try {
                    lstFriends.BeginUpdate();
                    lstFriends.Items.Clear();
                    for (int i = 0; i < s.Friends.Count; i++) {
                        FriendEntry f = s.Friends[i];
                        lstFriends.Items.Add((f.Online ? "[ONLINE] " : "[absent] ") + f.Name + " | " + f.Host + ":" + f.Port.ToString(CultureInfo.InvariantCulture)
                            + " | auto=" + (f.AutoShare ? "yes" : "no") + (f.GrantUnlimited ? " | UNLIMITED" : ""));
                    }
                    lstFriends.EndUpdate();
                    UpdateCreditUi();
                    txtFriendCode.Text = BuildFriendCode();
                } catch {}
            });
        }

        void UpdateIdleLabel() {
            uint idle = GetIdleSeconds();
            int thr = settings.IdleThreshold;
            lblIdle.Text = "Idle: " + idle + "s / " + thr + "s | Idle now: " + (idle >= (uint)thr ? "YES" : "no")
                + " | Bench busy: " + (workerBusy ? "YES" : "no") + " | Active TLS: " + Interlocked.CompareExchange(ref activeConnections, 0, 0) + "/" + MAX_CONCURRENT;
            if (serverRunning) {
                lblStatus.Text = "HTTPS Host RUNNING on " + (chkLoopbackOnly.Checked ? "127.0.0.1" : "LAN") + ":" + txtPort.Text.Trim()
                    + " | " + (CanShareNow() ? "SHARING " + (CanLendToOthersNow() ? "(friends-first + open)" : "(friends-first)") : "BLOCKED (not idle/busy)");
            }
        }

        bool CanShareNow() {
            if (!serverRunning || workerBusy) return false;
            if (settings.IdleOnly && GetIdleSeconds() < (uint)settings.IdleThreshold) return false;
            return true;
        }
        bool CanLendToOthersNow() {
            return settings.LendWhenFriendsAway && settings.FriendsAllAbsent;
        }

        void RefreshLocalSpecs() { RefreshLocalSpecs(true); }
        void RefreshLocalSpecs(bool logIt) {
            try {
                cachedCpu = GetCpuName(); cachedGpu = GetGpuNames();
                cachedRamTotal = GetTotalRamGb(); cachedRamAvail = GetAvailableRamGb();
                lastLocalJson = BuildStatusJson();
                lblLocal.Text = "OS: " + Environment.OSVersion.ToString() + "\r\n"
                    + "Machine: " + settings.DisplayName + " (" + Environment.MachineName + ") | PeerID: " + settings.PeerId + "\r\n"
                    + "CPU: " + cachedCpu + " (" + Environment.ProcessorCount + " cores)\r\n"
                    + "RAM: " + cachedRamAvail.ToString("0.0", CultureInfo.InvariantCulture) + " GB free / " + cachedRamTotal.ToString("0.0", CultureInfo.InvariantCulture) + " GB total\r\n"
                    + "GPU: " + cachedGpu + "\r\n"
                    + "Idle: " + GetIdleSeconds() + "s | Last bench: " + workerLastResult;
                if (logIt) Log("Local specs refreshed.");
            } catch (Exception ex) { Log("Spec refresh error: " + ex.Message); }
        }

        volatile string cachedCpu = "Unknown CPU";
        volatile string cachedGpu = "Unknown GPU";
        double cachedRamTotal = 0;
        double cachedRamAvail = 0;

        string BuildStatusJson() {
            SettingsSnapshot s = settings;
            StringBuilder sb = new StringBuilder();
            sb.Append("{");
            sb.Append("\"protocol\":\"" + Esc(PROTOCOL) + "\",");
            sb.Append("\"app\":\"" + Esc(APP_NAME) + "\",");
            sb.Append("\"version\":\"" + Esc(VERSION) + "\",");
            sb.Append("\"os\":\"windows\",");
            sb.Append("\"peerId\":\"" + Esc(s.PeerId) + "\",");
            sb.Append("\"machine\":\"" + Esc(s.DisplayName) + "\",");
            sb.Append("\"cpu\":\"" + Esc(cachedCpu) + "\",");
            sb.Append("\"cpuCores\":" + Environment.ProcessorCount + ",");
            sb.Append("\"ramTotalGb\":" + cachedRamTotal.ToString("0.##", CultureInfo.InvariantCulture) + ",");
            sb.Append("\"ramAvailGb\":" + cachedRamAvail.ToString("0.##", CultureInfo.InvariantCulture) + ",");
            sb.Append("\"gpu\":\"" + Esc(cachedGpu) + "\",");
            sb.Append("\"certSha256\":\"" + Esc(myFingerprint) + "\",");
            sb.Append("\"tls\":true,");
            sb.Append("\"idleSeconds\":" + GetIdleSeconds() + ",");
            sb.Append("\"idleThresholdSeconds\":" + s.IdleThreshold + ",");
            sb.Append("\"shareAvailable\":" + (CanShareNow() ? "true" : "false") + ",");
            sb.Append("\"workerEnabled\":" + (s.WorkerEnabled ? "true" : "false") + ",");
            sb.Append("\"lendWhenFriendsAway\":" + (s.LendWhenFriendsAway ? "true" : "false") + ",");
            sb.Append("\"friendsAllAbsent\":" + (s.FriendsAllAbsent ? "true" : "false") + ",");
            sb.Append("\"autoFriend\":" + (s.AutoFriend ? "true" : "false") + ",");
            sb.Append("\"randomizeSelect\":" + (s.RandomizeSelect ? "true" : "false") + ",");
            sb.Append("\"friendDualInactivityRandomization\":" + (s.FriendDualInactivityRandomization ? "true" : "false") + ",");
            sb.Append("\"friendsOnline\":" + s.FriendsOnline + ",");
            sb.Append("\"friendCount\":" + s.Friends.Count + ",");
            sb.Append("\"earnedBySharing\":true,");
            sb.Append("\"resources\":[\"cpu\",\"ram\",\"gpu-info\"],");
            sb.Append("\"creditSeconds\":" + Math.Max(0, Math.Floor(s.CreditSeconds)).ToString(CultureInfo.InvariantCulture) + ",");
            sb.Append("\"borrowCapSeconds\":" + BORROW_CAP_SECONDS.ToString(CultureInfo.InvariantCulture) + ",");
            sb.Append("\"lastBench\":\"" + Esc(workerLastResult) + "\",");
            sb.Append("\"timestampUtc\":\"" + Esc(DateTime.UtcNow.ToString("o")) + "\"");
            sb.Append("}");
            return sb.ToString();
        }
        static string Esc(string s) {
            if (s == null) return "";
            return s.Replace("\\", "\\\\").Replace("\"", "\\\"").Replace("\r", " ").Replace("\n", " ").Replace("\t", " ");
        }
        string GetCpuName() {
            try {
                using (ManagementObjectSearcher s = new ManagementObjectSearcher("select Name from Win32_Processor")) {
                    foreach (ManagementObject o in s.Get()) { object v = o["Name"]; if (v != null) return v.ToString().Trim(); }
                }
            } catch { }
            try { return Environment.GetEnvironmentVariable("PROCESSOR_IDENTIFIER") ?? "Unknown CPU"; } catch { return "Unknown CPU"; }
        }
        string GetGpuNames() {
            try {
                List<string> names = new List<string>();
                using (ManagementObjectSearcher s = new ManagementObjectSearcher("select Name from Win32_VideoController")) {
                    foreach (ManagementObject o in s.Get()) { object v = o["Name"]; if (v != null && v.ToString().Trim().Length > 0) names.Add(v.ToString().Trim()); }
                }
                if (names.Count > 0) return string.Join(" | ", names.ToArray());
            } catch { }
            return "Unknown GPU";
        }
        double GetTotalRamGb() {
            try {
                using (ManagementObjectSearcher s = new ManagementObjectSearcher("select TotalPhysicalMemory from Win32_ComputerSystem")) {
                    foreach (ManagementObject o in s.Get()) { object v = o["TotalPhysicalMemory"]; if (v != null) return Convert.ToDouble(v) / 1073741824.0; }
                }
            } catch { }
            return 0;
        }
        double GetAvailableRamGb() {
            try { using (PerformanceCounter pc = new PerformanceCounter("Memory", "Available MBytes")) return pc.NextValue() / 1024.0; }
            catch { return 0; }
        }

        [StructLayout(LayoutKind.Sequential)]
        struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
        [DllImport("user32.dll")]
        static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);
        uint GetIdleSeconds() {
            try {
                LASTINPUTINFO lii = new LASTINPUTINFO();
                lii.cbSize = (uint)Marshal.SizeOf(typeof(LASTINPUTINFO));
                if (!GetLastInputInfo(ref lii)) return 0;
                uint idleMs = (uint)Environment.TickCount - lii.dwTime;
                return idleMs / 1000u;
            } catch { return 0; }
        }
        static string RandomToken(int hexChars) {
            byte[] buf = new byte[(hexChars + 1) / 2];
            using (RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider()) { rng.GetBytes(buf); }
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < buf.Length; i++) sb.Append(buf[i].ToString("x2"));
            return sb.ToString().Substring(0, hexChars);
        }
        static string Sha256Hex(byte[] data) {
            using (SHA256 sha = SHA256.Create()) {
                byte[] hash = sha.ComputeHash(data);
                StringBuilder sb = new StringBuilder(hash.Length * 2);
                for (int i = 0; i < hash.Length; i++) sb.Append(hash[i].ToString("X2"));
                return sb.ToString();
            }
        }
        static bool IsHex(string s, int len) {
            if (s == null || s.Length != len) return false;
            return Regex.IsMatch(s, "^[0-9a-fA-F]+$");
        }

        [StructLayout(LayoutKind.Sequential)]
        struct CRYPTOAPI_BLOB { public uint cbData; public IntPtr pbData; }
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct CRYPT_KEY_PROV_INFO {
            public string pwszContainerName; public string pwszProvName;
            public uint dwProvType; public uint dwFlags; public uint cProvParam;
            public IntPtr rgProvParam; public uint dwKeySpec;
        }
        [DllImport("crypt32.dll", SetLastError = true, CharSet = CharSet.Ansi)]
        static extern IntPtr CertStrToName(uint dwCertEncodingType, string pszX500, uint dwStrType, IntPtr pvReserved, byte[] pbEncoded, ref uint pcbEncoded, IntPtr ppszError);
        [DllImport("crypt32.dll", SetLastError = true)]
        static extern IntPtr CertCreateSelfSignCertificate(UIntPtr hCryptProvOrNCryptKey, ref CRYPTOAPI_BLOB pSubjectIssuerBlob, uint dwFlags, ref CRYPT_KEY_PROV_INFO pKeyProvInfo, IntPtr pSignatureAlgorithm, IntPtr pStartTime, IntPtr pEndTime, IntPtr pExtensions);
        [DllImport("crypt32.dll", SetLastError = true)]
        static extern IntPtr CertOpenStore(IntPtr lpszStoreProvider, uint dwEncodingType, UIntPtr hCryptProv, uint dwFlags, IntPtr pvPara);
        [DllImport("crypt32.dll", SetLastError = true)]
        static extern bool CertAddCertificateContextToStore(IntPtr hCertStore, IntPtr pCertContext, uint dwAddDisposition, out IntPtr ppStoreContext);
        [DllImport("crypt32.dll", SetLastError = true)]
        static extern bool PFXExportCertStoreEx(IntPtr hCertStore, ref CRYPTOAPI_BLOB pPFX, IntPtr szPassword, IntPtr pvReserved, uint dwFlags);
        [DllImport("crypt32.dll", SetLastError = true)]
        static extern bool CertFreeCertificateContext(IntPtr pCertContext);
        [DllImport("crypt32.dll", SetLastError = true)]
        static extern bool CertCloseStore(IntPtr hCertStore, uint dwFlags);

        X509Certificate2 CreateSelfSignedCert() {
            IntPtr pCert = IntPtr.Zero; IntPtr hStore = IntPtr.Zero; IntPtr pw = IntPtr.Zero;
            try {
                uint nameLen = 0;
                CertStrToName(1, "CN=KRiLL-ShareSpecs, O=KRiLL, C=US", 3, IntPtr.Zero, null, ref nameLen, IntPtr.Zero);
                if (nameLen == 0) throw new Exception("CertStrToName size failed, err=" + Marshal.GetLastWin32Error());
                byte[] nameBytes = new byte[nameLen];
                if (CertStrToName(1, "CN=KRiLL-ShareSpecs, O=KRiLL, C=US", 3, IntPtr.Zero, nameBytes, ref nameLen, IntPtr.Zero) == IntPtr.Zero)
                    throw new Exception("CertStrToName failed, err=" + Marshal.GetLastWin32Error());
                CRYPTOAPI_BLOB subject = new CRYPTOAPI_BLOB();
                subject.cbData = nameLen; subject.pbData = Marshal.AllocHGlobal((int)nameLen);
                Marshal.Copy(nameBytes, 0, subject.pbData, (int)nameLen);
                try {
                    string container = "KRiLL_ShareSpecs_TLS_" + RandomToken(12);
                    CspParameters csp = new CspParameters(24, "Microsoft Enhanced RSA and AES Cryptographic Provider", container);
                    csp.KeyNumber = 1;
                    using (RSACryptoServiceProvider rsa = new RSACryptoServiceProvider(2048, csp)) {}
                    CRYPT_KEY_PROV_INFO kpi = new CRYPT_KEY_PROV_INFO();
                    kpi.pwszContainerName = container;
                    kpi.pwszProvName = "Microsoft Enhanced RSA and AES Cryptographic Provider";
                    kpi.dwProvType = 24; kpi.dwFlags = 0; kpi.cProvParam = 0;
                    kpi.rgProvParam = IntPtr.Zero; kpi.dwKeySpec = 1;
                    pCert = CertCreateSelfSignCertificate(UIntPtr.Zero, ref subject, 0, ref kpi, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
                    if (pCert == IntPtr.Zero) throw new Exception("CertCreateSelfSignCertificate failed, err=" + Marshal.GetLastWin32Error());
                    hStore = CertOpenStore(new IntPtr(2), 0, UIntPtr.Zero, 0, IntPtr.Zero);
                    if (hStore == IntPtr.Zero) throw new Exception("CertOpenStore failed, err=" + Marshal.GetLastWin32Error());
                    IntPtr unused;
                    if (!CertAddCertificateContextToStore(hStore, pCert, 3, out unused))
                        throw new Exception("CertAddCertificateContextToStore failed, err=" + Marshal.GetLastWin32Error());
                    pw = Marshal.StringToHGlobalUni("");
                    CRYPTOAPI_BLOB pfx = new CRYPTOAPI_BLOB();
                    if (!PFXExportCertStoreEx(hStore, ref pfx, pw, IntPtr.Zero, 0x0004))
                        throw new Exception("PFXExportCertStoreEx(size) failed, err=" + Marshal.GetLastWin32Error());
                    if (pfx.cbData == 0) throw new Exception("PFXExportCertStoreEx returned size 0");
                    pfx.pbData = Marshal.AllocHGlobal((int)pfx.cbData);
                    byte[] pfxBytes;
                    try {
                        if (!PFXExportCertStoreEx(hStore, ref pfx, pw, IntPtr.Zero, 0x0004))
                            throw new Exception("PFXExportCertStoreEx(data) failed, err=" + Marshal.GetLastWin32Error());
                        pfxBytes = new byte[pfx.cbData];
                        Marshal.Copy(pfx.pbData, pfxBytes, 0, (int)pfx.cbData);
                    } finally { Marshal.FreeHGlobal(pfx.pbData); }
                    return new X509Certificate2(pfxBytes, "", X509KeyStorageFlags.Exportable);
                } finally { Marshal.FreeHGlobal(subject.pbData); }
            } finally {
                if (pCert != IntPtr.Zero) CertFreeCertificateContext(pCert);
                if (hStore != IntPtr.Zero) CertCloseStore(hStore, 0);
                if (pw != IntPtr.Zero) Marshal.FreeHGlobal(pw);
            }
        }

        void ExportPublicCert() {
            try {
                if (serverCert == null) { Log("No certificate available."); return; }
                SaveFileDialog dlg = new SaveFileDialog();
                dlg.Filter = "PEM certificate (*.pem)|*.pem"; dlg.FileName = "krill_share_specs_cert.pem";
                if (dlg.ShowDialog(this) != DialogResult.OK) return;
                string b64 = Convert.ToBase64String(serverCert.RawData);
                StringBuilder sb = new StringBuilder();
                sb.AppendLine("-----BEGIN CERTIFICATE-----");
                for (int i = 0; i < b64.Length; i += 64) sb.AppendLine(b64.Substring(i, Math.Min(64, b64.Length - i)));
                sb.AppendLine("-----END CERTIFICATE-----");
                File.WriteAllText(dlg.FileName, sb.ToString(), Encoding.ASCII);
                Log("Public cert exported: " + dlg.FileName + " | SHA-256: " + myFingerprint);
            } catch (Exception ex) { Log("Export cert error: " + ex.Message); }
        }

        void SaveConfig() {
            try {
                if (!Directory.Exists(configDir)) Directory.CreateDirectory(configDir);
                SettingsSnapshot s = settings;
                List<string> lines = new List<string>();
                lines.Add("port=" + s.Port.ToString(CultureInfo.InvariantCulture));
                lines.Add("peerHost=" + s.PeerHost);
                lines.Add("peerPort=" + s.PeerPort);
                lines.Add("token=" + s.Token);
                lines.Add("allowPeer=" + s.AllowPeer);
                lines.Add("certPin=" + s.CertPin);
                lines.Add("idleSeconds=" + s.IdleThreshold.ToString(CultureInfo.InvariantCulture));
                lines.Add("benchSeconds=" + s.BenchSeconds.ToString(CultureInfo.InvariantCulture));
                lines.Add("idleOnly=" + (s.IdleOnly ? "1" : "0"));
                lines.Add("workerEnabled=" + (s.WorkerEnabled ? "1" : "0"));
                lines.Add("autoRefresh=" + (s.AutoRefresh ? "1" : "0"));
                lines.Add("loopbackOnly=" + (s.LoopbackOnly ? "1" : "0"));
                lines.Add("lendWhenFriendsAway=" + (s.LendWhenFriendsAway ? "1" : "0"));
                lines.Add("autoFriend=" + (s.AutoFriend ? "1" : "0"));
                lines.Add("openSettingsOnStart=" + (s.OpenSettingsOnStart ? "1" : "0"));
                lines.Add("friendDualInactivityRandomization=" + (s.FriendDualInactivityRandomization ? "1" : "0"));
                lines.Add("randomizeSelect=" + (s.RandomizeSelect ? "1" : "0"));
                lines.Add("runInBackground=" + (s.RunInBackground ? "1" : "0"));
                lines.Add("checkForUpdates=" + (s.CheckForUpdates ? "1" : "0"));
                lines.Add("creditSeconds=" + s.CreditSeconds.ToString("0.###", CultureInfo.InvariantCulture));
                lines.Add("lentSeconds=" + s.LentSeconds.ToString("0.###", CultureInfo.InvariantCulture));
                lines.Add("borrowedSeconds=" + s.BorrowedSeconds.ToString("0.###", CultureInfo.InvariantCulture));
                lines.Add("peerId=" + s.PeerId);
                lines.Add("displayName=" + s.DisplayName);
                for (int i = 0; i < s.Friends.Count; i++) lines.Add("friend=" + s.Friends[i].ToConfig());
                byte[] plain = Encoding.UTF8.GetBytes(string.Join("\r\n", lines.ToArray()));
                byte[] enc = ProtectedData.Protect(plain, CONFIG_ENTROPY, DataProtectionScope.CurrentUser);
                File.WriteAllText(configEncPath, Convert.ToBase64String(enc), Encoding.ASCII);
                try { if (File.Exists(configPath)) File.Delete(configPath); } catch {}
            } catch (Exception ex) { Log("Config save error: " + ex.Message); }
        }

        Dictionary<string, string> ReadConfigDictionary() {
            Dictionary<string, string> d = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            try {
                if (File.Exists(configEncPath)) {
                    byte[] enc = Convert.FromBase64String(File.ReadAllText(configEncPath, Encoding.ASCII).Trim());
                    byte[] plain = ProtectedData.Unprotect(enc, CONFIG_ENTROPY, DataProtectionScope.CurrentUser);
                    ParseConfig(Encoding.UTF8.GetString(plain), d); return d;
                }
                if (File.Exists(configPath)) {
                    ParseConfig(File.ReadAllText(configPath, Encoding.UTF8), d);
                    Log("Migrated plaintext config to DPAPI-encrypted file.");
                }
            } catch (Exception ex) { Log("Config load error: " + ex.Message); }
            return d;
        }
        static void ParseConfig(string text, Dictionary<string, string> d) {
            string[] lines = text.Split(new char[] { '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries);
            for (int i = 0; i < lines.Length; i++) {
                int eq = lines[i].IndexOf('=');
                if (eq > 0) {
                    string k = lines[i].Substring(0, eq).Trim();
                    string v = lines[i].Substring(eq + 1).Trim();
                    if (k == "friend") {
                        FriendEntry f = FriendEntry.FromConfig(v);
                        if (f != null) d["friend:" + f.PeerId] = f.ToConfig();
                    } else d[k] = v;
                }
            }
        }

        void LoadConfig() {
            Dictionary<string, string> d = ReadConfigDictionary();
            if (d.ContainsKey("port")) txtPort.Text = d["port"];
            if (d.ContainsKey("peerHost")) txtPeerHost.Text = d["peerHost"];
            if (d.ContainsKey("peerPort")) txtPeerPort.Text = d["peerPort"];
            if (d.ContainsKey("token") && d["token"].Length > 0) txtToken.Text = d["token"];
            if (d.ContainsKey("allowPeer")) txtAllowPeer.Text = d["allowPeer"];
            if (d.ContainsKey("certPin")) txtCertPin.Text = d["certPin"];
            if (d.ContainsKey("idleSeconds")) { int v; if (int.TryParse(d["idleSeconds"], out v) && v >= 15 && v <= 3600) nudIdleSec.Value = v; }
            if (d.ContainsKey("benchSeconds")) { int v; if (int.TryParse(d["benchSeconds"], out v) && v >= 1) { try { nudBenchSec.Maximum = Math.Max((int)nudBenchSec.Maximum, v); } catch {} nudBenchSec.Value = Math.Min(v, (int)nudBenchSec.Maximum); } }
            if (d.ContainsKey("idleOnly")) chkIdleOnly.Checked = d["idleOnly"] == "1";
            if (d.ContainsKey("workerEnabled")) chkEnableWorker.Checked = d["workerEnabled"] == "1";
            if (d.ContainsKey("autoRefresh")) chkAutoRefresh.Checked = d["autoRefresh"] == "1";
            if (d.ContainsKey("loopbackOnly")) chkLoopbackOnly.Checked = d["loopbackOnly"] == "1";
            if (d.ContainsKey("lendWhenFriendsAway")) chkLendWhenFriendsAway.Checked = d["lendWhenFriendsAway"] != "0";
            if (d.ContainsKey("autoFriend")) chkAutoFriend.Checked = d["autoFriend"] != "0";
            lock (settingsLock) {
                if (d.ContainsKey("creditSeconds")) { double v; if (double.TryParse(d["creditSeconds"], NumberStyles.Any, CultureInfo.InvariantCulture, out v)) settings.CreditSeconds = ClampCredit(v); }
                if (d.ContainsKey("lentSeconds")) { double v; if (double.TryParse(d["lentSeconds"], NumberStyles.Any, CultureInfo.InvariantCulture, out v)) settings.LentSeconds = Math.Max(0, v); }
                if (d.ContainsKey("borrowedSeconds")) { double v; if (double.TryParse(d["borrowedSeconds"], NumberStyles.Any, CultureInfo.InvariantCulture, out v)) settings.BorrowedSeconds = Math.Max(0, v); }
                if (d.ContainsKey("openSettingsOnStart")) settings.OpenSettingsOnStart = d["openSettingsOnStart"] != "0";
                if (d.ContainsKey("friendDualInactivityRandomization")) settings.FriendDualInactivityRandomization = d["friendDualInactivityRandomization"] == "1";
                if (d.ContainsKey("randomizeSelect")) settings.RandomizeSelect = d["randomizeSelect"] != "0";
                if (d.ContainsKey("runInBackground")) settings.RunInBackground = d["runInBackground"] != "0";
                if (d.ContainsKey("checkForUpdates")) settings.CheckForUpdates = d["checkForUpdates"] == "1";
                settings.PeerId = d.ContainsKey("peerId") && IsHex(d["peerId"], 32) ? d["peerId"] : RandomToken(32);
                settings.DisplayName = d.ContainsKey("displayName") && d["displayName"].Length > 0 ? FriendEntry.Clean(d["displayName"], 48) : Environment.MachineName;
                settings.Friends.Clear();
                foreach (KeyValuePair<string, string> kv in d) {
                    if (kv.Key.StartsWith("friend:", StringComparison.OrdinalIgnoreCase)) {
                        FriendEntry f = FriendEntry.FromConfig(kv.Value);
                        if (f != null) settings.Friends.Add(f);
                    }
                }
            }
        }
        static double ClampCredit(double v) {
            if (v < 0) return 0; if (v > CREDIT_MAX_SECONDS) return CREDIT_MAX_SECONDS; return v;
        }

        string BuildFriendCode() {
            SettingsSnapshot s = settings;
            int port; int.TryParse(txtPort.Text.Trim(), out port);
            if (port < 1 || port > 65535) port = DEFAULT_PORT;
            return "KRF1|" + s.DisplayName + "|" + s.PeerId + "|" + GetLanIp() + "|" + port.ToString(CultureInfo.InvariantCulture)
                + "|" + myFingerprint + "|" + s.Token;
        }
        static string GetLanIp() {
            try {
                IPHostEntry he = Dns.GetHostEntry(Dns.GetHostName());
                for (int i = 0; i < he.AddressList.Length; i++) {
                    IPAddress a = he.AddressList[i];
                    if (a.AddressFamily == AddressFamily.InterNetwork && !IPAddress.IsLoopback(a)) return a.ToString();
                }
            } catch {}
            return "127.0.0.1";
        }
        void CopyFriendCode() {
            try { string code = BuildFriendCode(); Clipboard.SetText(code); Log("Friend code copied: " + code.Replace(settings.Token, "<TOKEN>")); }
            catch (Exception ex) { Log("Copy friend code error: " + ex.Message); }
        }

        void AddFriendDialog() {
            Form dlg = new Form();
            dlg.Text = "Add Friend (exchange friend codes)";
            dlg.Size = new Size(600, 330); dlg.MinimizeBox = false; dlg.MaximizeBox = false;
            dlg.StartPosition = FormStartPosition.CenterParent;
            dlg.BackColor = Color.FromArgb(24, 29, 36); dlg.ForeColor = this.ForeColor; dlg.Font = this.Font;
            Label l1 = new Label(); l1.Text = "Paste your friend's KRF1 code:"; l1.Location = new Point(14, 12); l1.AutoSize = true; dlg.Controls.Add(l1);
            TextBox code = new TextBox(); code.Location = new Point(14, 34); code.Size = new Size(556, 60);
            code.Multiline = true; code.BackColor = Color.FromArgb(34, 40, 48); code.ForeColor = Color.White; dlg.Controls.Add(code);
            Label l2 = new Label(); l2.Text = "Auto-share when idle / Grant unlimited credit to this friend:"; l2.Location = new Point(14, 104); l2.AutoSize = true; dlg.Controls.Add(l2);
            CheckBox auto = new CheckBox(); auto.Text = "Auto-share with this friend when idle (recommended)"; auto.Checked = true; auto.Location = new Point(14, 126); auto.AutoSize = true; dlg.Controls.Add(auto);
            CheckBox unlimited = new CheckBox(); unlimited.Text = "Allow this friend to borrow even when their credit is 0"; unlimited.Checked = false; unlimited.Location = new Point(14, 148); unlimited.AutoSize = true; dlg.Controls.Add(unlimited);
            Label msg = new Label(); msg.Location = new Point(14, 180); msg.Size = new Size(556, 70); msg.ForeColor = Color.FromArgb(255, 175, 100); dlg.Controls.Add(msg);
            Button ok = new Button(); ok.Text = "Add Friend"; ok.Location = new Point(340, 256); ok.Size = new Size(120, 32);
            ok.FlatStyle = FlatStyle.Flat; ok.BackColor = Color.FromArgb(52, 90, 78); ok.ForeColor = Color.White; dlg.Controls.Add(ok);
            Button cancel = new Button(); cancel.Text = "Cancel"; cancel.Location = new Point(470, 256); cancel.Size = new Size(100, 32);
            cancel.FlatStyle = FlatStyle.Flat; cancel.BackColor = Color.FromArgb(55, 60, 68); cancel.ForeColor = Color.White; dlg.Controls.Add(cancel);
            cancel.Click += delegate { dlg.DialogResult = DialogResult.Cancel; dlg.Close(); };
            ok.Click += delegate {
                FriendEntry f = ParseFriendCode(code.Text.Trim());
                if (f == null) { msg.Text = "Invalid KRF1 code. Check that you pasted the full code from your friend."; return; }
                f.AutoShare = auto.Checked; f.GrantUnlimited = unlimited.Checked;
                lock (settingsLock) {
                    for (int i = settings.Friends.Count - 1; i >= 0; i--) if (settings.Friends[i].PeerId == f.PeerId) settings.Friends.RemoveAt(i);
                    if (settings.Friends.Count >= 50) { msg.Text = "Friend limit (50) reached."; return; }
                    settings.Friends.Add(f);
                }
                bool tokenChanged = txtToken.Text.Trim() != f.Token;
                if (tokenChanged) txtToken.Text = f.Token;
                Log("Friend added: " + f.Name + " (" + f.Host + ":" + f.Port + ") auto=" + f.AutoShare
                    + (tokenChanged ? " | Pairing token adopted from friend code" : ""));
                SaveConfig(); UpdateFriendUi();
                dlg.DialogResult = DialogResult.OK; dlg.Close();
            };
            dlg.ShowDialog(this);
        }

        FriendEntry ParseFriendCode(string code) {
            string[] p = code.Split('|');
            if (p.Length < 7 || p[0] != "KRF1") return null;
            FriendEntry f = new FriendEntry();
            f.Name = FriendEntry.Clean(p[1], 48);
            f.PeerId = FriendEntry.Clean(p[2], 64).ToLowerInvariant();
            f.Host = FriendEntry.Clean(p[3], 128);
            int port; if (!int.TryParse(p[4], out port) || port < 1 || port > 65535) return null;
            f.Port = port;
            f.CertFp = FriendEntry.Clean(p[5], 64).ToUpperInvariant();
            f.Token = FriendEntry.Clean(p[6], 128);
            if (!IsHex(f.PeerId, 32) || !IsHex(f.CertFp, 64) || f.Host.Length == 0 || f.Token.Length == 0) return null;
            if (f.Name.Length == 0) f.Name = f.Host;
            return f;
        }

        void RemoveFriend() {
            int idx = lstFriends.SelectedIndex;
            if (idx < 0 || idx >= settings.Friends.Count) { MessageBox.Show("Select a friend to remove."); return; }
            FriendEntry f = settings.Friends[idx];
            lock (settingsLock) { for (int i = settings.Friends.Count - 1; i >= 0; i--) if (settings.Friends[i].PeerId == f.PeerId) settings.Friends.RemoveAt(i); }
            Log("Friend removed: " + f.Name);
            SaveConfig(); UpdateFriendUi();
        }

        void ShowCreditInfo() {
            SettingsSnapshot s = settings;
            MessageBox.Show("Usage-based borrow credit: " + Math.Floor(s.CreditSeconds) + "s available (cap " + BORROW_CAP_SECONDS + "s).\r\n\r\n"
                + "You earn credit by starting the encrypted host and lending your idle CPU/RAM/GPU to others. "
                + "Borrowing spends credit. Manual time grants were removed in v1.4; a friend can still explicitly allow "
                + "an override for their own connection.", "Credit info", MessageBoxButtons.OK, MessageBoxIcon.Information);
        }

        void SendFriendRequest() {
            string host = txtPeerHost.Text.Trim(); int port;
            if (!int.TryParse(txtPeerPort.Text.Trim(), out port)) { MessageBox.Show("Invalid peer port."); return; }
            if (host.Length == 0) { MessageBox.Show("Peer host required."); return; }
            string pin = txtCertPin.Text.Trim().Replace(":", "").Replace(" ", "");
            if (pin.Length == 0) { MessageBox.Show("Enter the peer's cert SHA-256 pin first (fetch specs then Pin Current)."); return; }
            string token = settings.Token;
            string path = "/krill-share/friend-request?token=" + Uri.EscapeDataString(token)
                + "&peerId=" + Uri.EscapeDataString(settings.PeerId)
                + "&name=" + Uri.EscapeDataString(settings.DisplayName)
                + "&host=" + Uri.EscapeDataString(GetLanIp())
                + "&port=" + port.ToString(CultureInfo.InvariantCulture)
                + "&certFp=" + Uri.EscapeDataString(myFingerprint);
            Log("Sending friend request to https://" + host + ":" + port);
            ThreadPool.QueueUserWorkItem(delegate {
                try {
                    string resp = HttpGetTls(host, port, path, pin, 10000);
                    Ui(delegate { lblPeer.Text = "Friend request response: " + resp; });
                    Log("Friend request response: " + resp);
                    Thread.Sleep(300);
                    PresenceCheck();
                } catch (Exception ex) { Log("Friend request failed: " + ex.Message); Ui(delegate { lblPeer.Text = "Friend request error: " + ex.Message; }); }
            });
        }

        FriendEntry ChooseFriendForShare(List<FriendEntry> candidates) {
            if (candidates == null || candidates.Count == 0) return null;
            SettingsSnapshot s = settings;
            List<FriendEntry> pool = new List<FriendEntry>();
            bool dualIdle = s.FriendDualInactivityRandomization && s.IdleOnly && GetIdleSeconds() >= (uint)s.IdleThreshold;
            for (int i = 0; i < candidates.Count; i++) {
                FriendEntry f = candidates[i];
                if (!f.AutoShare) continue;
                if (dualIdle && !f.Idle) continue;
                pool.Add(f);
            }
            if (pool.Count == 0) return null;
            if (!s.RandomizeSelect) return pool[0];
            byte[] rnd = new byte[4];
            using (RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider()) rng.GetBytes(rnd);
            Random r = new Random(BitConverter.ToInt32(rnd, 0));
            for (int i = pool.Count - 1; i > 0; i--) {
                int j = r.Next(i + 1);
                FriendEntry tmp = pool[i]; pool[i] = pool[j]; pool[j] = tmp;
            }
            return pool[0];
        }

        void RandomizePeerSelect() {
            SettingsSnapshot s = settings;
            List<FriendEntry> candidates = new List<FriendEntry>();
            bool dualIdle = s.FriendDualInactivityRandomization && s.IdleOnly && GetIdleSeconds() >= (uint)s.IdleThreshold;
            for (int i = 0; i < s.Friends.Count; i++) {
                FriendEntry f = s.Friends[i];
                if (!f.Online) continue;
                if (dualIdle && !f.Idle) continue;
                candidates.Add(f);
            }
            FriendEntry chosen = ChooseFriendForShare(candidates);
            if (chosen == null) {
                Log("Randomize select: no eligible online friend" + (dualIdle ? " (dual idle required)" : "") + ".");
                MessageBox.Show("No eligible online friend found. Ping Friends first.");
                return;
            }
            txtPeerHost.Text = chosen.Host;
            txtPeerPort.Text = chosen.Port.ToString(CultureInfo.InvariantCulture);
            txtCertPin.Text = chosen.CertFp;
            txtAllowPeer.Text = chosen.Host;
            txtToken.Text = chosen.Token;
            CaptureSettings(); SaveConfig(); UpdateIdleLabel();
            Log("Randomize select (" + (s.RandomizeSelect ? "ON" : "OFF") + ", dual-idle=" + (s.FriendDualInactivityRandomization ? "ON" : "OFF") + ") chose: " + chosen.Name + " (" + chosen.Host + ":" + chosen.Port + ")");
            lblPeer.Text = "Selected peer: " + chosen.Name + " | " + chosen.Host + ":" + chosen.Port + "\r\nCert SHA-256: " + chosen.CertFp + " [PINNED]";
        }

        void PresenceCheck() {
            if (this.IsDisposed) return;
            lastPresenceCheck = DateTime.UtcNow;
            SettingsSnapshot s = settings;
            int online = 0;
            Log("Requesting shared status from " + s.Friends.Count + " friend(s)...");
            for (int i = 0; i < s.Friends.Count; i++) {
                FriendEntry f = s.Friends[i];
                bool wasOnline = f.Online;
                bool ok = false;
                try {
                    string path = "/krill-share/status?token=" + Uri.EscapeDataString(f.Token) + "&peerId=" + Uri.EscapeDataString(s.PeerId);
                    string resp = HttpGetTls(f.Host, f.Port, path, f.CertFp, 1800);
                    ok = resp.IndexOf("\"protocol\":\"" + PROTOCOL, StringComparison.OrdinalIgnoreCase) >= 0;
                    f.Idle = JsonGet(resp, "shareAvailable") == "true";
                } catch { f.Idle = false; }
                f.Online = ok;
                if (ok) online++;
                if (ok != wasOnline) Ui(delegate { Log("Friend " + f.Name + (ok ? " is ONLINE" : " is absent")); });
            }
            bool allAbsent = s.Friends.Count >= 2 && online == 0;
            lock (settingsLock) {
                settings.FriendsOnline = online;
                settings.FriendsAllAbsent = allAbsent;
            }
            Ui(delegate { UpdateFriendUi(); });
        }

        void CheckSecurityStatus() {
            bool av = false, avFound = false, rt = false;
            try {
                using (ManagementObjectSearcher s = new ManagementObjectSearcher(@"root\Microsoft\Windows\Defender", "select AntivirusEnabled, RealTimeProtectionEnabled from MSFT_MpComputerStatus")) {
                    foreach (ManagementObject o in s.Get()) {
                        avFound = true;
                        object a = o["AntivirusEnabled"]; object r = o["RealTimeProtectionEnabled"];
                        av = a != null && Convert.ToBoolean(a); rt = r != null && Convert.ToBoolean(r);
                    }
                }
            } catch { }
            if (!avFound) {
                try {
                    using (ManagementObjectSearcher s = new ManagementObjectSearcher(@"root\SecurityCenter2", "select productState from AntiVirusProduct")) {
                        foreach (ManagementObject o in s.Get()) {
                            avFound = true; object ps = o["productState"];
                            int state = ps != null ? Convert.ToInt32(ps) : 0;
                            av = (state & 0x0010) != 0; rt = av;
                        }
                    }
                } catch { }
            }
            lblDefender.Text = !avFound ? "Defender / AV: unable to query (check Windows Security manually)"
                : "Windows Defender / AV: " + (av ? "ON" : "OFF") + " | Real-time: " + (rt ? "ON" : "OFF") + (av && rt ? "  [OK]" : "  [RECOMMEND ENABLING]");
            lblDefender.ForeColor = (av && rt) ? Color.FromArgb(130, 235, 160) : Color.FromArgb(255, 175, 100);
            string fw = "unknown";
            try {
                ProcessStartInfo psi = new ProcessStartInfo("netsh", "advfirewall show allprofiles state");
                psi.UseShellExecute = false; psi.RedirectStandardOutput = true; psi.CreateNoWindow = true;
                using (Process p = Process.Start(psi)) {
                    string output = p.StandardOutput.ReadToEnd(); p.WaitForExit(4000);
                    string lc = output.ToLowerInvariant(); int on = 0, idx = 0;
                    while ((idx = lc.IndexOf("state", idx, StringComparison.Ordinal)) >= 0) {
                        if (lc.Substring(idx, Math.Min(40, lc.Length - idx)).Contains("on")) on++;
                        idx += 5;
                    }
                    if (on > 0) fw = on + " profile(s) ON"; else if (lc.Length > 0) fw = "OFF";
                }
            } catch { }
            lblFirewall.Text = "Windows Firewall: " + fw + " | Keep ON for LAN protection.";
            lblFirewall.ForeColor = fw.IndexOf("ON", StringComparison.OrdinalIgnoreCase) >= 0 ? Color.FromArgb(130, 235, 160) : Color.FromArgb(255, 175, 100);
            Log("Security check: AV=" + (avFound ? (av ? "ON" : "OFF") : "unknown") + ", realtime=" + (avFound ? (rt ? "ON" : "OFF") : "unknown") + ", firewall=" + fw);
        }

        void StartServer() {
            if (serverRunning) return;
            int port;
            if (!int.TryParse(txtPort.Text.Trim(), out port) || port < 1 || port > 65535) { MessageBox.Show("Invalid port."); return; }
            if (settings.Token.Length < 16) { MessageBox.Show("Shared token is too weak (minimum 16 characters). Click 'New Token'."); return; }
            if (serverCert == null || !serverCert.HasPrivateKey) { MessageBox.Show("TLS certificate with private key unavailable."); return; }
            try {
                IPAddress bind = chkLoopbackOnly.Checked ? IPAddress.Loopback : IPAddress.Any;
                tcpListener = new TcpListener(bind, port);
                tcpListener.Start();
                serverRunning = true;
                lock (rateLock) { requestTimes.Clear(); }
                btnStart.Enabled = false; btnStop.Enabled = true;
                Log("HTTPS host STARTED on " + bind + ":" + port + " | PeerID=" + settings.PeerId);
                Log("Cert SHA-256: " + myFingerprint + " (friends must pin this)");
                serverThread = new Thread(ServerLoop); serverThread.IsBackground = true; serverThread.Start();
                UpdateIdleLabel();
            } catch (Exception ex) {
                serverRunning = false;
                Log("Start failed: " + ex.Message);
                MessageBox.Show("Could not start HTTPS host: " + ex.Message);
            }
        }
        void StopServer() {
            serverRunning = false;
            try { if (tcpListener != null) tcpListener.Stop(); } catch {}
            tcpListener = null;
            try { if (btnStart != null) btnStart.Enabled = true; } catch {}
            try { if (btnStop != null) btnStop.Enabled = false; } catch {}
            Log("HTTPS host stopped.");
            UpdateIdleLabel();
        }
        void ServerLoop() {
            while (serverRunning && tcpListener != null) {
                TcpClient client;
                try { client = tcpListener.AcceptTcpClient(); }
                catch { if (!serverRunning) break; Thread.Sleep(100); continue; }
                if (Interlocked.CompareExchange(ref activeConnections, 0, 0) >= MAX_CONCURRENT) {
                    Log("Rejected (concurrency cap " + MAX_CONCURRENT + ")"); try { client.Close(); } catch {} continue;
                }
                Interlocked.Increment(ref activeConnections);
                ThreadPool.QueueUserWorkItem(delegate(object st) { HandleTlsClient((TcpClient)st); }, client);
            }
        }

        void HandleTlsClient(TcpClient client) {
            SslStream ssl = null;
            try {
                client.ReceiveTimeout = 8000; client.SendTimeout = 20000;
                ssl = new SslStream(client.GetStream(), false);
                ssl.AuthenticateAsServer(serverCert, false, TLS_SUITE, false);
                string raw = ReadHttpHead(ssl, MAX_HEADER_BYTES);
                if (string.IsNullOrEmpty(raw)) return;
                string[] lines = raw.Split(new string[] { "\r\n" }, StringSplitOptions.RemoveEmptyEntries);
                string[] parts = lines.Length > 0 ? lines[0].Split(' ') : new string[0];
                string method = parts.Length > 0 ? parts[0].ToUpperInvariant() : "";
                string target = parts.Length > 1 ? parts[1] : "";
                string remoteIp = "unknown";
                if (client.Client.RemoteEndPoint is IPEndPoint) remoteIp = ((IPEndPoint)client.Client.RemoteEndPoint).Address.ToString();
                Log("TLS " + method + " " + target + " from " + remoteIp + " [" + ssl.CipherAlgorithm + "]");
                if (method != "GET") { WriteHttp(ssl, 405, "{\"error\":\"GET only\"}"); return; }
                if (!RateAllowed(remoteIp)) { Log("Rate limit denied " + remoteIp); WriteHttp(ssl, 429, "{\"error\":\"rate limit exceeded\"}"); return; }
                string path, query;
                int q = target.IndexOf('?');
                if (q >= 0) { path = target.Substring(0, q).ToLowerInvariant(); query = target.Substring(q + 1); }
                else { path = target.ToLowerInvariant(); query = ""; }
                Dictionary<string, string> qs = ParseQuery(query);
                string token = qs.ContainsKey("token") ? qs["token"] : "";
                string peerId = qs.ContainsKey("peerId") ? FriendEntry.Clean(qs["peerId"], 64).ToLowerInvariant() : "";
                if (token != settings.Token) { Log("Denied " + remoteIp + " (bad token)"); WriteHttp(ssl, 403, "{\"error\":\"bad token\"}"); return; }
                if (path == "/krill-share/friend-request" || path == "/friend-request") {
                    HandleFriendRequest(qs, remoteIp, ssl); return;
                }
                FriendEntry friend = peerId.Length > 0 ? FindFriend(peerId) : null;
                if (friend == null) {
                    List<FriendEntry> autoCandidates = new List<FriendEntry>();
                    for (int i = 0; i < settings.Friends.Count; i++) if (settings.Friends[i].AutoShare && settings.Friends[i].Online) autoCandidates.Add(settings.Friends[i]);
                    friend = ChooseFriendForShare(autoCandidates);
                }
                if (friend != null && settings.FriendDualInactivityRandomization && settings.IdleOnly
                    && GetIdleSeconds() >= (uint)settings.IdleThreshold && !friend.Idle) friend = null;
                if (!AuthorizePeer(remoteIp, friend)) { Log("Denied " + remoteIp + " (not friend / not allowed / friends present)"); WriteHttp(ssl, 403, "{\"error\":\"peer not allowed\"}"); return; }
                if (path == "/krill-share/status" || path == "/status") {
                    lastLocalJson = BuildStatusJson(); WriteHttp(ssl, 200, lastLocalJson); return;
                }
                if (path == "/krill-share/bench" || path == "/bench" || path == "/krill-share/resource" || path == "/resource") {
                    if (!settings.WorkerEnabled) { WriteHttp(ssl, 403, "{\"error\":\"worker disabled by host\"}"); return; }
                    if (!CanShareNow()) { WriteHttp(ssl, 409, "{\"error\":\"not available (not idle/busy/stopped)\"}"); return; }
                    int seconds;
                    if (!int.TryParse(qs.ContainsKey("seconds") ? qs["seconds"] : "3", out seconds)) seconds = 3;
                    if (seconds < 1) seconds = 1; if (seconds > BORROW_CAP_SECONDS) seconds = BORROW_CAP_SECONDS;
                    if (!CheckBorrowerCredit(qs, friend, seconds)) {
                        WriteHttp(ssl, 402, "{\"error\":\"credit exhausted - share your resources to earn more credit (usage-based)\"}");
                        return;
                    }
                    string resource = FriendEntry.Clean(qs.ContainsKey("resource") ? qs["resource"] : "cpu", 16).ToLowerInvariant();
                    if (resource != "cpu" && resource != "ram" && resource != "gpu") resource = "cpu";
                    int mb;
                    if (!int.TryParse(qs.ContainsKey("mb") ? qs["mb"] : "256", out mb)) mb = 256;
                    if (mb < 64) mb = 64; if (mb > MAX_RAM_MB) mb = MAX_RAM_MB;
                    string result = RunResourceWorkload(seconds, resource, mb);
                    if (result == "busy") { WriteHttp(ssl, 409, "{\"error\":\"busy\"}"); return; }
                    RecordLend(seconds, remoteIp, friend != null ? friend.Name : "other");
                    WriteHttp(ssl, 200, "{\"protocol\":\"" + Esc(PROTOCOL) + "\",\"ok\":true,\"peerId\":\"" + Esc(settings.PeerId)
                        + "\",\"certSha256\":\"" + Esc(myFingerprint) + "\",\"benchSeconds\":" + seconds
                        + ",\"resource\":\"" + Esc(resource) + "\",\"resources\":[\"cpu\",\"ram\",\"gpu-info\"]"
                        + ",\"result\":\"" + Esc(result) + "\",\"timestampUtc\":\"" + Esc(DateTime.UtcNow.ToString("o")) + "\"}");
                    return;
                }
                if (path == "/krill-share/info" || path == "/info") {
                    WriteHttp(ssl, 200, "{\"protocol\":\"" + Esc(PROTOCOL) + "\",\"tls\":true,\"peerId\":\"" + Esc(settings.PeerId)
                        + "\",\"certSha256\":\"" + Esc(myFingerprint) + "\",\"creditSeconds\":" + Math.Max(0, Math.Floor(settings.CreditSeconds)).ToString(CultureInfo.InvariantCulture)
                        + ",\"earnedBySharing\":true,\"resources\":[\"cpu\",\"ram\",\"gpu-info\"]"
                        + ",\"endpoints\":[\"/krill-share/status\",\"/krill-share/bench\",\"/krill-share/resource\",\"/krill-share/friend-request\"]}");
                    return;
                }
                WriteHttp(ssl, 404, "{\"error\":\"not found\"}");
            } catch (Exception ex) {
                Log("TLS handler: " + ex.Message);
                try { WriteHttp(ssl, 500, "{\"error\":\"" + Esc(ex.Message) + "\"}"); } catch {}
            } finally {
                try { if (ssl != null) ssl.Close(); } catch {}
                try { client.Close(); } catch {}
                Interlocked.Decrement(ref activeConnections);
            }
        }

        FriendEntry FindFriend(string peerId) {
            if (peerId.Length == 0) return null;
            SettingsSnapshot s = settings;
            for (int i = 0; i < s.Friends.Count; i++) if (s.Friends[i].PeerId == peerId) return s.Friends[i];
            return null;
        }
        bool AuthorizePeer(string remoteIp, FriendEntry friend) {
            SettingsSnapshot s = settings;
            if (friend != null) return friend.AutoShare;
            if (s.AllowPeer == "*") return CanLendToOthersNow();
            string[] parts = s.AllowPeer.Split(new char[] { ',', ';', ' ' }, StringSplitOptions.RemoveEmptyEntries);
            string remoteName = "";
            try { remoteName = Dns.GetHostEntry(remoteIp).HostName; } catch {}
            for (int i = 0; i < parts.Length; i++) {
                string p = parts[i].Trim().ToLowerInvariant();
                if (p.Length == 0) continue;
                if (p == remoteIp.ToLowerInvariant()) return true;
                if (remoteName.Length > 0 && (remoteName.ToLowerInvariant() == p || remoteName.ToLowerInvariant().StartsWith(p + "."))) return true;
            }
            if (remoteIp == "127.0.0.1" || remoteIp == "::1") {
                for (int i = 0; i < parts.Length; i++) {
                    string p = parts[i].Trim().ToLowerInvariant();
                    if (p == "localhost" || p == "127.0.0.1" || p == "::1") return true;
                }
            }
            return false;
        }

        bool CheckBorrowerCredit(Dictionary<string, string> qs, FriendEntry friend, int seconds) {
            double reportedCredit;
            double.TryParse(qs.ContainsKey("credit") ? qs["credit"] : "0", NumberStyles.Any, CultureInfo.InvariantCulture, out reportedCredit);
            bool overrideByFriend = friend != null && friend.GrantUnlimited;
            bool remoteOverride = qs.ContainsKey("override") && qs["override"] == "1" && settings.AutoFriend;
            if (reportedCredit <= 0 && !overrideByFriend && !remoteOverride) return false;
            return true;
        }
        void RecordLend(int seconds, string remoteIp, string who) {
            lock (settingsLock) {
                settings.LentSeconds += seconds;
                settings.CreditSeconds = ClampCredit(settings.CreditSeconds + seconds);
            }
            SaveConfig(); UpdateCreditUi();
            Log("LENT " + seconds + "s to " + who + " (" + remoteIp + ") | credit now " + Math.Floor(settings.CreditSeconds) + "s");
        }
        void RecordBorrow(int seconds, string who) {
            lock (settingsLock) {
                settings.CreditSeconds = Math.Max(0, settings.CreditSeconds - seconds);
                settings.BorrowedSeconds += seconds;
            }
            SaveConfig(); UpdateCreditUi();
            Log("BORROWED " + seconds + "s from " + who + " | credit now " + Math.Floor(settings.CreditSeconds) + "s");
        }

        void HandleFriendRequest(Dictionary<string, string> qs, string remoteIp, SslStream ssl) {
            if (!settings.AutoFriend) { WriteHttp(ssl, 403, "{\"error\":\"auto friend requests disabled\"}"); return; }
            string pid = FriendEntry.Clean(qs.ContainsKey("peerId") ? qs["peerId"] : "", 64).ToLowerInvariant();
            string name = FriendEntry.Clean(qs.ContainsKey("name") ? qs["name"] : "", 48);
            string host = FriendEntry.Clean(qs.ContainsKey("host") ? qs["host"] : remoteIp, 128);
            string fp = FriendEntry.Clean(qs.ContainsKey("certFp") ? qs["certFp"] : "", 64).ToUpperInvariant();
            int port; if (!int.TryParse(qs.ContainsKey("port") ? qs["port"] : "47831", out port) || port < 1 || port > 65535) { WriteHttp(ssl, 400, "{\"error\":\"bad port\"}"); return; }
            if (!IsHex(pid, 32) || !IsHex(fp, 64) || pid == settings.PeerId) { WriteHttp(ssl, 400, "{\"error\":\"bad peerId/certFp\"}"); return; }
            FriendEntry f = new FriendEntry();
            f.Name = name.Length > 0 ? name : host; f.PeerId = pid; f.Host = host; f.Port = port;
            f.CertFp = fp; f.Token = settings.Token; f.AutoShare = true;
            bool added = false;
            lock (settingsLock) {
                bool exists = false;
                for (int i = 0; i < settings.Friends.Count; i++) if (settings.Friends[i].PeerId == pid) { exists = true; break; }
                if (!exists && settings.Friends.Count < 50) { settings.Friends.Add(f); added = true; }
            }
            if (added) { SaveConfig(); UpdateFriendUi(); Log("Auto-friended " + f.Name + " (" + host + ":" + port + ")"); }
            WriteHttp(ssl, 200, "{\"ok\":true,\"added\":" + (added ? "true" : "false") + ",\"peerId\":\"" + Esc(settings.PeerId) + "\"}");
        }

        string ReadHttpHead(Stream s, int maxBytes) {
            MemoryStream ms = new MemoryStream();
            byte[] one = new byte[1]; int total = 0;
            while (total < maxBytes) {
                int n = s.Read(one, 0, 1); if (n <= 0) break;
                ms.Write(one, 0, 1); total++;
                if (total >= 4) {
                    byte[] buf = ms.GetBuffer();
                    if (buf[total - 4] == '\r' && buf[total - 3] == '\n' && buf[total - 2] == '\r' && buf[total - 1] == '\n') break;
                }
            }
            return Encoding.ASCII.GetString(ms.ToArray());
        }
        static Dictionary<string, string> ParseQuery(string query) {
            Dictionary<string, string> d = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            if (string.IsNullOrEmpty(query)) return d;
            string[] pairs = query.Split('&');
            for (int i = 0; i < pairs.Length; i++) {
                int eq = pairs[i].IndexOf('=');
                if (eq < 0) continue;
                d[Uri.UnescapeDataString(pairs[i].Substring(0, eq))] = Uri.UnescapeDataString(pairs[i].Substring(eq + 1));
            }
            return d;
        }
        bool RateAllowed(string ip) {
            lock (rateLock) {
                DateTime now = DateTime.UtcNow; List<DateTime> times;
                if (!requestTimes.TryGetValue(ip, out times)) { times = new List<DateTime>(); requestTimes[ip] = times; }
                while (times.Count > 0 && (now - times[0]).TotalSeconds > 60.0) times.RemoveAt(0);
                if (times.Count >= MAX_REQ_PER_MIN) return false;
                times.Add(now); return true;
            }
        }
        void WriteHttp(SslStream ssl, int status, string json) {
            try {
                byte[] body = Encoding.UTF8.GetBytes(json);
                string reason = status == 200 ? "OK" : status == 400 ? "Bad Request" : status == 402 ? "Payment Required" : status == 403 ? "Forbidden" : status == 404 ? "Not Found" : status == 405 ? "Method Not Allowed" : status == 409 ? "Conflict" : status == 429 ? "Too Many Requests" : "Error";
                string head = "HTTP/1.1 " + status + " " + reason + "\r\nContent-Type: application/json; charset=utf-8\r\nContent-Length: " + body.Length + "\r\nConnection: close\r\nX-KRiLL-Protocol: " + PROTOCOL + "\r\n\r\n";
                byte[] hb = Encoding.ASCII.GetBytes(head);
                ssl.Write(hb, 0, hb.Length); ssl.Write(body, 0, body.Length); ssl.Flush();
            } catch { try { ssl.Close(); } catch {} }
        }

        string RunCpuBench(int seconds) { return RunResourceWorkload(seconds, "cpu", 256); }
        string RunResourceWorkload(int seconds, string resource, int mb) {
            if (workerBusy) return "busy";
            workerBusy = true;
            resource = (resource ?? "cpu").ToLowerInvariant();
            if (resource != "cpu" && resource != "ram" && resource != "gpu") resource = "cpu";
            try {
                Log("Resource workload requested: " + resource + " " + seconds + "s" + (resource == "ram" ? " " + mb + "MB" : ""));
                Stopwatch sw = Stopwatch.StartNew();
                if (resource == "ram") {
                    int maxMb = Math.Max(64, Math.Min(MAX_RAM_MB, mb));
                    List<byte[]> blocks = new List<byte[]>();
                    const int CHUNK = 1048576;
                    int touched = 0;
                    try {
                        while (sw.Elapsed.TotalSeconds < seconds && touched < maxMb) {
                            byte[] b = new byte[CHUNK];
                            for (int i = 0; i < CHUNK; i += 4096) b[i] = (byte)((i + touched) & 255);
                            blocks.Add(b); touched++;
                        }
                        while (sw.Elapsed.TotalSeconds < seconds) {
                            for (int k = 0; k < Math.Min(32, blocks.Count); k++) blocks[k][0] = (byte)(blocks[k][0] + 1);
                        }
                    } finally { blocks.Clear(); }
                    sw.Stop();
                    workerLastResult = "resource=ram mb=" + maxMb + " touched=" + touched + "MB s=" + sw.Elapsed.TotalSeconds.ToString("0.00", CultureInfo.InvariantCulture);
                } else {
                    int threads = Math.Max(1, Environment.ProcessorCount / 2);
                    if (threads > (resource == "gpu" ? 4 : 8)) threads = (resource == "gpu" ? 4 : 8);
                    long totalOps = 0; object l = new object();
                    ManualResetEvent done = new ManualResetEvent(false);
                    int remaining = threads;
                    for (int t = 0; t < threads; t++) {
                        Thread worker = new Thread(delegate() {
                            long ops = 0;
                            Random rnd = new Random(Environment.TickCount ^ Thread.CurrentThread.ManagedThreadId);
                            double x = rnd.NextDouble() + 0.1;
                            while (sw.Elapsed.TotalSeconds < seconds) {
                                x = Math.Sqrt(x * 1.000001 + 0.12345) + Math.Sin(x) + Math.Cos(x * 0.7);
                                if (x > 1000000) x = x % 1000 + 0.1;
                                ops++;
                            }
                            lock (l) { totalOps += ops; }
                            if (Interlocked.Decrement(ref remaining) == 0) done.Set();
                        });
                        worker.IsBackground = true; worker.Start();
                    }
                    done.WaitOne((seconds + 5) * 1000);
                    sw.Stop();
                    double opsPerSec = totalOps / Math.Max(0.001, sw.Elapsed.TotalSeconds);
                    workerLastResult = (resource == "gpu" ? "resource=gpu gpu=\"" + cachedGpu.Replace("\"", "'").Substring(0, Math.Min(180, cachedGpu.Length)) + "\"" : "resource=cpu")
                        + " threads=" + threads + " s=" + sw.Elapsed.TotalSeconds.ToString("0.00", CultureInfo.InvariantCulture)
                        + " ops=" + totalOps + " ops/s=" + opsPerSec.ToString("0", CultureInfo.InvariantCulture);
                }
                Log("Resource workload done: " + workerLastResult);
                return workerLastResult;
            } catch (Exception ex) { workerLastResult = "error:" + ex.Message; Log("Resource workload error: " + ex.Message); return workerLastResult; }
            finally { workerBusy = false; }
        }

        void FetchPeerSpecs() { FetchPeer("/krill-share/status?token=", null, 12000, false, "cpu", 256); }
        void RunPeerBench() { BorrowResource("cpu", 256); }
        void BorrowResource(string resource, int mb) {
            if (settings.CreditSeconds <= 0) {
                MessageBox.Show("Your borrow credit is used up.\n\nLet others use your idle hardware (Start HTTPS Host) to earn more credit, unless the other person grants an override.");
                Log("Borrow blocked: credit exhausted (" + Math.Floor(settings.CreditSeconds) + "s)");
                return;
            }
            int maxSec = Math.Max(1, (int)Math.Floor(settings.CreditSeconds));
            try { nudBenchSec.Maximum = maxSec; if (nudBenchSec.Value > maxSec) nudBenchSec.Value = maxSec; } catch {}
            int sec = Math.Min((int)nudBenchSec.Value, maxSec);
            if (sec <= 0) sec = 1;
            string extra = "&seconds=" + sec.ToString(CultureInfo.InvariantCulture)
                + "&resource=" + Uri.EscapeDataString(resource) + "&mb=" + mb.ToString(CultureInfo.InvariantCulture);
            FetchPeer("/krill-share/resource?token=", extra, sec * 1000 + 15000, true, resource, mb);
        }

        void PinCurrentPeer() {
            string fp = lastPeerFingerprint;
            if (string.IsNullOrEmpty(fp)) { Log("No peer fingerprint captured yet. Fetch peer specs first."); return; }
            txtCertPin.Text = fp; Log("Pinned peer cert: " + fp);
        }

        void FetchPeer(string basePath, string extraQuery, int timeoutMs, bool isBench, string resource, int mb) {
            string host = txtPeerHost.Text.Trim(); int port;
            if (!int.TryParse(txtPeerPort.Text.Trim(), out port)) { MessageBox.Show("Invalid peer port."); return; }
            if (host.Length == 0) { MessageBox.Show("Peer host required."); return; }
            string pin = txtCertPin.Text.Trim().Replace(":", "").Replace(" ", "");
            string path = basePath + Uri.EscapeDataString(settings.Token)
                + "&peerId=" + Uri.EscapeDataString(settings.PeerId)
                + "&credit=" + Math.Floor(settings.CreditSeconds).ToString(CultureInfo.InvariantCulture);
            if (extraQuery != null) path += extraQuery;
            int sec = (int)nudBenchSec.Value;
            Log("TLS GET https://" + host + ":" + port + path.Replace(settings.Token, "<TOKEN>")
                + (isBench ? " (Requesting shared " + resource + ")" : ""));
            ThreadPool.QueueUserWorkItem(delegate {
                try {
                    string json = HttpGetTls(host, port, path, pin, timeoutMs);
                    if (isBench && path.IndexOf("/krill-share/resource?", StringComparison.OrdinalIgnoreCase) >= 0) {
                        try {
                            string statusJson = HttpGetTls(host, port, "/krill-share/status?token=" + Uri.EscapeDataString(settings.Token)
                                + "&peerId=" + Uri.EscapeDataString(settings.PeerId), pin, 6000);
                            if (statusJson.IndexOf("\"resources\":[\"cpu\",\"ram\",\"gpu-info\"]", StringComparison.OrdinalIgnoreCase) < 0
                                && statusJson.IndexOf("\"app\"", StringComparison.OrdinalIgnoreCase) >= 0) {
                                json = HttpGetTls(host, port, "/krill-share/bench?token=" + Uri.EscapeDataString(settings.Token)
                                    + "&peerId=" + Uri.EscapeDataString(settings.PeerId) + "&credit=" + Math.Floor(settings.CreditSeconds).ToString(CultureInfo.InvariantCulture)
                                    + "&seconds=" + sec.ToString(CultureInfo.InvariantCulture), pin, timeoutMs);
                            }
                        } catch {}
                    }
                    lastPeerJson = json;
                    if (isBench) RecordBorrow(sec, host);
                    string fp = lastPeerFingerprint;
                    string summary = (isBench ? "Resource result: " + resource + " -> " + JsonGet(json, "result") : SummarizePeerJson(json))
                        + "\r\nCert SHA-256: " + fp + (pin.Length > 0 ? " [PIN MATCHED]" : " [unpinned - click Pin Current]");
                    Ui(delegate { lblPeer.Text = summary; });
                    Log("Peer response received.");
                } catch (Exception ex) {
                    Log("TLS peer error: " + ex.Message);
                    Ui(delegate { lblPeer.Text = (isBench ? "Borrow" : "Peer") + " error: " + ex.Message; });
                }
            });
        }

        string HttpGetTls(string host, int port, string pathAndQuery, string pin, int timeoutMs) {
            string capturedFp = "";
            using (TcpClient client = new TcpClient()) {
                client.ReceiveTimeout = timeoutMs; client.SendTimeout = timeoutMs;
                client.Connect(host, port);
                RemoteCertificateValidationCallback cb = delegate(object sender, X509Certificate certificate, X509Chain chain, SslPolicyErrors errors) {
                    capturedFp = Sha256Hex(certificate.GetRawCertData());
                    lastPeerFingerprint = capturedFp;
                    if (pin.Length > 0) return string.Equals(capturedFp, pin, StringComparison.OrdinalIgnoreCase);
                    Log("WARNING: unpinned self-signed cert accepted: " + capturedFp + " (verify then click Pin Current)");
                    return true;
                };
                using (SslStream ssl = new SslStream(client.GetStream(), false, cb)) {
                    ssl.AuthenticateAsClient(host, null, TLS_SUITE, false);
                    string head = "GET " + pathAndQuery + " HTTP/1.1\r\nHost: " + host + ":" + port + "\r\nConnection: close\r\nUser-Agent: KRiLL-ShareSpecs/1.4\r\n\r\n";
                    byte[] hb = Encoding.ASCII.GetBytes(head);
                    ssl.Write(hb, 0, hb.Length); ssl.Flush();
                    string headers = ReadHttpHead(ssl, 65536);
                    string first = headers.Split(new string[] { "\r\n" }, StringSplitOptions.None)[0];
                    if (first.IndexOf(" 200", StringComparison.Ordinal) < 0) throw new Exception(first.Trim());
                    int contentLength = 0;
                    string[] hl = headers.Split(new string[] { "\r\n" }, StringSplitOptions.RemoveEmptyEntries);
                    for (int i = 0; i < hl.Length; i++) {
                        if (hl[i].StartsWith("Content-Length:", StringComparison.OrdinalIgnoreCase))
                            int.TryParse(hl[i].Substring("Content-Length:".Length).Trim(), out contentLength);
                    }
                    if (contentLength <= 0) contentLength = 16384;
                    if (contentLength > 1048576) contentLength = 1048576;
                    byte[] body = new byte[contentLength]; int got = 0;
                    while (got < contentLength) { int n = ssl.Read(body, got, contentLength - got); if (n <= 0) break; got += n; }
                    return Encoding.UTF8.GetString(body, 0, got).Trim();
                }
            }
        }

        string SummarizePeerJson(string json) {
            return "Peer: " + JsonGet(json, "machine") + " (peerId=" + JsonGet(json, "peerId") + ")\r\n"
                + "CPU: " + JsonGet(json, "cpu") + " | GPU: " + JsonGet(json, "gpu") + "\r\n"
                + "RAM: " + JsonGet(json, "ramAvailGb") + " / " + JsonGet(json, "ramTotalGb") + " GB free/total\r\n"
                + "Idle: " + JsonGet(json, "idleSeconds") + "s | available: " + JsonGet(json, "shareAvailable")
                + " | credit: " + JsonGet(json, "creditSeconds") + "s | earnedBySharing: " + JsonGet(json, "earnedBySharing")
                + " | resources: " + JsonGet(json, "resources") + " | TLS: " + JsonGet(json, "tls") + "\r\n"
                + "Last bench: " + JsonGet(json, "lastBench");
        }
        static string JsonGet(string json, string key) {
            if (json == null) return "";
            string q = "\"" + key + "\":";
            int i = json.IndexOf(q, StringComparison.OrdinalIgnoreCase);
            if (i < 0) return "";
            i += q.Length;
            while (i < json.Length && (json[i] == ' ' || json[i] == '\t' || json[i] == '\r' || json[i] == '\n')) i++;
            if (i >= json.Length) return "";
            if (json[i] == '"') {
                i++; StringBuilder sb = new StringBuilder();
                while (i < json.Length) {
                    char c = json[i++];
                    if (c == '\\' && i < json.Length) { sb.Append(json[i++]); continue; }
                    if (c == '"') break;
                    sb.Append(c);
                }
                return sb.ToString();
            } else {
                int j = i;
                while (j < json.Length && json[j] != ',' && json[j] != '}' && json[j] != ']') j++;
                return json.Substring(i, j - i).Trim();
            }
        }

        static readonly string KRILL_ICON_B64 = "AAABAAEAQEAAAAEAIAAeCgAAFgAAAIlQTkcNChoKAAAADUlIRFIAAABAAAAAQAgGAAAAqmlx3gAAAAFzUkdCAK7OHOkAAAAEZ0FNQQAAsY8L/GEFAAAACXBIWXMAAA7DAAAOwwHHb6hkAAAJs0lEQVR4Xu1ba2xcxRXmJ/+o1BZBq8QpxMTgPB3yMEkab7y7d21s50EekODUTrASG2GcOLFMcVM3SXEgoUm8j2t7EY4sQcHB2di7G9stECER8RAtj6hUVSsEKmkpMQQQqdTmx1TfuHM998zd3Xt31/ZG4kifEt9zd+a85syZx73hhu/oO5oS8p3rWV420r1OGw23A6UvnXjDPXDyXRmCpw331GjD4ZLV53tvpO1cNwThobD7jP+0FtP/7RsNs3TgGfC/DIOUx3pvoX3kJEHp0v4TI1q8+xpVJlO4I51/0IZ7dudkZCBkEcZUaIE1zx1jyw7uYQsbtnPka6Vstmu1CYK35LF6VhI+rLQh4B0K/gtRQWWYFiof7VnoHui8QIUEXKeOcIV+snwZu+VHsxxj5vwFrHDrBrays01pmxtiMPgJIo7KNCWEMPQMBl6gQgFLDzzC8hYvVhTKBDPunMuN6Y34lf48Q8H3pjRHoDPPYOADKsg9HfuzrjjFj2cXsLub65gW083REAtdQTRSWbNO6ASdyZ0jRNMN83SBiECukOXQ4l3XfKPd91OZs0ZonGb3BXVbFeGmEkimdFh4oqHDVPaMCcqbQi7iZ3MqvIpA0wEMO8wysnz+/s74t6dORqgeaRGqONnz6GyqQz4VkBtW6e1cvqqRMLvU18munjoJdFB9HBESnjzmoTw6owLkAm7Nm21MmY3Rbm6Ab3pP/Ofb3kB6MwSmOvfZwEU57Cc7y2cKOEcMh/MvBLkRPu7rbKG62SLU8fK4QsKhHeYi4CQ468mIzg3w++c7L1PdUhKmO1n56c72TgFnPTbUxQ3w+m8DzPH0KJe3K461Kh1cD2g7vJ8bINYf5IWS7UUU6mvZ+7mW8e2ir6meG6B7IDSuS0zfR3W1JO8Z/0dCeZS3tOHrAXkzZ7PPup7iBtgZ7+G6oFJMuWaQvY96Gysy2ng24Z03n1UuXMRBeZmg2l3Klb94rN1UJGmxkJ/qbCL36eNviZex6KANZwNQ+pWajexy8w4Fb9fdz+6zmGqdGuqdjjZugNZN63nFahggrl9NmAvWnu/9nlzxZdv7M2fcxo6UlSpKW6Fv471sv2sVe33HZoUnDPW4ezVvk/YjvP+x/wk+FPDMFAXD4RKqOye53kdZSRt2iuKCu7jHVhfO5X8fr/Aoiljh8+ZaNta8U3luBRoxUPgvxw9xA+xdV2U8RzSnHAalpzvj4qV0533h5UtNNUQpVXgrQHn6zA4eWLqE9x+sqxmf+w+Zp25suQndvNHQZ1R3XvZmGv7wNDxChZssxLZWsU8fHTf0R43b2Y41Lq78l888ze5ZUKTIJy+bvSPdBSYDeEfCPsHEXh798dzb71CeyYDn39+9VRHSCcYsnlkBShflzWI33fQDNuOHt7IP67exsX0PsbHAE9wAHdUPKPIB2KoTOvpGwq0mA2C7WTCx00J/vGtFMc/cyMaUB4TWaoqgAnbD3y66qzxceYFD7lXscksd+/o3B9iHx9qNxEdx16aqiTxwrqvHbIDRcLtgYvOR/hiJRggAZfPzJjqB9+mYdwonRoLHb/7+zYYBfle9zuBtL16uyC6A9YExBM4GRk0GkFd+sBT9MbK5LATG3CM/XcF5GPtUSKdwYgDgzZ2b2S9cK9jAlgrjGYbBk5WJd6lQ0gsdPZHgX00GwFmdYFote4vyCxQhAAyLI+X25vbJxpcH9/Ic8OLeBla2rFjRAYndiIBY6IrJAHL9b7X4QcjTDnMNV460cgMIPF37oJIPhI6AyQCeoeDXgpFoCqQdOoe94iZd/LnhQTZvTiFXXBhh+Od7TEYo7T8+kQiH9VkTBjgTuCQYiba90AHtdAL2lEtW4aVbBAmIYgjAEBCrwXDDTuO5fKBiWhPIB5uomqjyQKIiB4apWb7U9kyAhPePPQmU3WvxzAZQZlN5YQQURTCCa/ESvl9oeD+uXzWU5wZIMQsA56o3KB0jCYoiqbZ4mS0j7HOtYvcW3c1+XVnGnqrwsoOaiwMzDdrC/+20IwDlrRZFALwviiNEttARB6smA3iioaOCOa9ms9IQ0L+lUumYvoMFkFjqjrXsYl883sAu73uI/41IEcvZw+sr2Fcdray+1KW0UTJ/EatfU8KiFgaXAYegP/p7GVgQwQB9jbtM6wHPYOAtkwF8Iz1NgrmosVZpCHhmQxnvGDUAvE35MlAxnn+4livpv69CWccP1FVzHpSlv23yujkP/2L2wW+x9KWRQn9nhYcryo08YKoEY/pzZgNIS+FEm6DoHHkgldWBvBm3s7//qpn9ra1J4QHvtjRwJfEe5Yno2LZypcJzirMtjcbSGBWuYYDRHvOJEfbKJOtYnv7Aq3IJnAybiou5Et3bNiq8/Fl3cN6bzbsVHtC7fQvn+4qsZyO7QOJDEgQwPWKRZ+SAkbDPZACQO+L/k3jhzvXlSoNOIJSoWrJU4UEx8J7fYb3nENv9M85fXFCo8OwCc//Fo780xr9cBWrnuv5ruS2GJaJ4Cfd5aKN2kSr8xRg/UFmm8ABEBvj0uRPAABj32BbLv20OT+xCN1+8K0Z154RNAnkY4LCRNmwHycIfwHPw8R7lATBcIuM5BZTHv/I9o6QXrDyRwKfixUTTYSokC3/gtUfrOH9evppngGT5IR3Iq0AAm79Ub4Nwu0K8iLrZaRSkCn8AfIA+BzDuYQDkAcpLFzjcMbwf1y9QnU3EL0ANBb5JNwrgVUTA0Y1rFR4XpnB+UgVFgkQblJcOqPdx2YPqrBDO0DKJgmSAh5H9W8o1hSf4KJKsKsR0IF+41IZCw1RXS8IUId8KSVQZ5jrMJ0Jd15Sd4GQkl8aYEaw2SXIZuEbn6EyQEo+CqP5P0QAaQ6O0o1wEhqy4MDXuff1qylNhK8ItkfHLh+MNYTxlMx9MFlDECZkBy7LXLtHLErl+XwBHerK8GMpUJ8ekxbra5EZh4VyMBKq8suTNhLxRfUBuHGMsV3ICnEHDHjfILRc86dL49fhQRO4kF26MyjdEDeUHAx8kLXczIblI+n+YOa4WswUc4NA7wojUrHreinDDgn4IBUGm6vI0os7yK5JsJDy7hKoKO6tUCIRjom31TIFNDTrWAczzGU116RJCDZsoNBoA1AzIyokOWewCiRbfDckrOpPy0dCzaRU52SR+uWooGKLCCWAvDnd0xNdhiY7ekNDEO8gryb4c06KhVx3V9lNBOGujM0UqYMjQ73+SwRvT/5jwlleuECIC2+wwBsYnVcIp4G3cYDEdZl5PhATFvwmO6y/jDFJeZJkUjetf8G+I4/oF7NvDiJM+pU03TfdH0v8DyXHio5iT2OMAAAAASUVORK5CYII=";
    }
}
