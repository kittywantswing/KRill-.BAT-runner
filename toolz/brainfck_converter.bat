<# :
:: DESC: Graphical converter that turns any file or text into a Brainf*ck program (and decodes Brainf*ck back to text or bytes).
:: DESC: Encode text/any file bytes to Brainf*ck, or run Brainf*ck to decode back to text/raw bytes. Self-compiling C# WinForms tool.
@echo off
setlocal EnableExtensions
title Brainf*ck Converter
cd /d "%~dp0"

set "APP_NAME=KRiLL_BrainfckConverter_v1_1"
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

"%CSC%" /nologo /target:winexe /platform:anycpu /optimize+ /out:"%APP_EXE%" /r:System.dll /r:System.Core.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll "%CS_SRC%"
set "ERR=%errorlevel%"
if exist "%CS_SRC%" del "%CS_SRC%" >nul 2>&1
if %ERR% neq 0 (
    echo [ERROR] Build failed.
    if /I not "%~1"=="--build-only" pause
    exit /b 1
)
echo [OK] Built: %APP_EXE%
if /I "%~1"=="--build-only" exit /b 0

:run
start "" "%APP_EXE%"
exit /b 0

#>
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Text;
using System.Windows.Forms;

internal static class Program {
    [STAThread]
    private static void Main() {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new MainForm());
    }
}

internal sealed class MainForm : Form {
    private const string ReleasesUrl = "https://github.com/kittywantswing/KRill-.BAT-runner/releases/";
    private const string KrillIconBase64 = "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";
    private TextBox txtInput;
    private TextBox txtOutput;
    private TextBox txtInputFile;
    private TextBox txtOutputFile;
    private TextBox txtBrainInput;
    private ComboBox cmbMode;
    private ComboBox cmbWrap;
    private Label lblStatus;
    private CheckBox chkLive;
    private PictureBox picKrill;
    private Timer spinTimer;
    private Image krillIconImg;
    private float krillAngle;

    public MainForm() {
        Text = "KRiLL Brainf*ck Converter";
        StartPosition = FormStartPosition.CenterScreen;
        Size = new Size(980, 740);
        MinimumSize = new Size(860, 640);
        BackColor = Color.FromArgb(24, 27, 34);
        ForeColor = Color.FromArgb(232, 236, 242);
        Font = new Font("Segoe UI", 9f, FontStyle.Regular, GraphicsUnit.Point);
        InitKrillBrand();

        TableLayoutPanel root = new TableLayoutPanel();
        root.Dock = DockStyle.Fill;
        root.ColumnCount = 1;
        root.RowCount = 6;
        root.Padding = new Padding(10);
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 72));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 86));
        root.RowStyles.Add(new RowStyle(SizeType.Percent, 42));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 54));
        root.RowStyles.Add(new RowStyle(SizeType.Percent, 58));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 34));
        Controls.Add(root);

        Panel brand = BuildBrandPanel();
        brand.Dock = DockStyle.Fill;
        root.Controls.Add(brand, 0, 0);

        GroupBox top = MakeGroup("Source / Mode");
        top.Dock = DockStyle.Fill;
        root.Controls.Add(top, 0, 1);

        TableLayoutPanel topGrid = new TableLayoutPanel();
        topGrid.Dock = DockStyle.Fill;
        topGrid.ColumnCount = 8;
        topGrid.RowCount = 2;
        topGrid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 70));
        topGrid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        topGrid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 90));
        topGrid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 90));
        topGrid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 55));
        topGrid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 170));
        topGrid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 55));
        topGrid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 120));
        topGrid.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));
        topGrid.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));
        top.Controls.Add(topGrid);

        topGrid.Controls.Add(MakeLabel("Input file:"), 0, 0);
        txtInputFile = MakeTextBox();
        txtInputFile.ReadOnly = true;
        topGrid.Controls.Add(txtInputFile, 1, 0);

        Button btnBrowseIn = MakeButton("Browse...");
        btnBrowseIn.Click += delegate { BrowseInput(); };
        topGrid.Controls.Add(btnBrowseIn, 2, 0);

        Button btnLoad = MakeButton("Load file");
        btnLoad.Click += delegate { LoadInputFile(); };
        topGrid.Controls.Add(btnLoad, 3, 0);

        topGrid.Controls.Add(MakeLabel("Mode:"), 4, 0);
        cmbMode = new ComboBox();
        cmbMode.DropDownStyle = ComboBoxStyle.DropDownList;
        cmbMode.Items.Add("Text/Bytes -> Brainf*ck");
        cmbMode.Items.Add("Brainf*ck -> Text");
        cmbMode.Items.Add("Brainf*ck -> Raw bytes (hex)");
        cmbMode.SelectedIndex = 0;
        cmbMode.BackColor = Color.FromArgb(40, 44, 54);
        cmbMode.ForeColor = ForeColor;
        cmbMode.FlatStyle = FlatStyle.Flat;
        cmbMode.Dock = DockStyle.Fill;
        cmbMode.SelectedIndexChanged += delegate { UpdateModeUi(); MaybeLive(); };
        topGrid.Controls.Add(cmbMode, 5, 0);

        topGrid.Controls.Add(MakeLabel("Wrap:"), 6, 0);
        cmbWrap = new ComboBox();
        cmbWrap.DropDownStyle = ComboBoxStyle.DropDownList;
        cmbWrap.Items.Add("None");
        cmbWrap.Items.Add("64 chars");
        cmbWrap.Items.Add("80 chars");
        cmbWrap.SelectedIndex = 1;
        cmbWrap.BackColor = Color.FromArgb(40, 44, 54);
        cmbWrap.ForeColor = ForeColor;
        cmbWrap.FlatStyle = FlatStyle.Flat;
        cmbWrap.Dock = DockStyle.Fill;
        topGrid.Controls.Add(cmbWrap, 7, 0);

        topGrid.Controls.Add(MakeLabel("Save as:"), 0, 1);
        txtOutputFile = MakeTextBox();
        txtOutputFile.ReadOnly = true;
        topGrid.Controls.Add(txtOutputFile, 1, 1);

        Button btnBrowseOut = MakeButton("Save to...");
        btnBrowseOut.Click += delegate { BrowseOutput(); };
        topGrid.Controls.Add(btnBrowseOut, 2, 1);

        Button btnSave = MakeButton("Save output");
        btnSave.Click += delegate { SaveOutput(); };
        topGrid.Controls.Add(btnSave, 3, 1);

        chkLive = new CheckBox();
        chkLive.Text = "Live convert input text";
        chkLive.Checked = true;
        chkLive.ForeColor = ForeColor;
        chkLive.Dock = DockStyle.Fill;
        topGrid.SetColumnSpan(chkLive, 2);
        topGrid.Controls.Add(chkLive, 4, 1);

        Button btnSwap = MakeButton("Use output as input");
        btnSwap.Click += delegate { SwapOutputToInput(); };
        topGrid.SetColumnSpan(btnSwap, 2);
        topGrid.Controls.Add(btnSwap, 6, 1);

        GroupBox inBox = MakeGroup("Input (type text here, or load any file)");
        inBox.Dock = DockStyle.Fill;
        root.Controls.Add(inBox, 0, 2);
        txtInput = MakeMultiline();
        txtInput.TextChanged += delegate { MaybeLive(); };
        inBox.Controls.Add(txtInput);

        TableLayoutPanel mid = new TableLayoutPanel();
        mid.Dock = DockStyle.Fill;
        mid.ColumnCount = 6;
        mid.RowCount = 1;
        mid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 120));
        mid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 120));
        mid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 120));
        mid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 90));
        mid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        mid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 120));
        root.Controls.Add(mid, 0, 3);

        Button btnConvert = MakeButton("Convert");
        btnConvert.Click += delegate { DoConvert(); };
        mid.Controls.Add(btnConvert, 0, 0);

        Button btnClear = MakeButton("Clear");
        btnClear.Click += delegate { txtInput.Clear(); txtOutput.Clear(); SetStatus("Cleared."); };
        mid.Controls.Add(btnClear, 1, 0);

        Button btnCopy = MakeButton("Copy output");
        btnCopy.Click += delegate { CopyOutput(); };
        mid.Controls.Add(btnCopy, 2, 0);

        mid.Controls.Add(MakeLabel("BF input (,):"), 3, 0);
        txtBrainInput = MakeTextBox();
        txtBrainInput.Text = "";
        mid.Controls.Add(txtBrainInput, 4, 0);

        Button btnAbout = MakeButton("About / Help");
        btnAbout.Click += delegate { ShowHelp(); };
        mid.Controls.Add(btnAbout, 5, 0);

        GroupBox outBox = MakeGroup("Output");
        outBox.Dock = DockStyle.Fill;
        root.Controls.Add(outBox, 0, 4);
        txtOutput = MakeMultiline();
        outBox.Controls.Add(txtOutput);

        lblStatus = new Label();
        lblStatus.Dock = DockStyle.Fill;
        lblStatus.TextAlign = ContentAlignment.MiddleLeft;
        lblStatus.ForeColor = Color.FromArgb(160, 220, 190);
        lblStatus.Text = "Ready. Type text or load any file, then Convert.";
        root.Controls.Add(lblStatus, 0, 5);

        UpdateModeUi();
    }

    private GroupBox MakeGroup(string title) {
        GroupBox g = new GroupBox();
        g.Text = title;
        g.ForeColor = ForeColor;
        g.Padding = new Padding(8);
        return g;
    }

    private Label MakeLabel(string text) {
        Label l = new Label();
        l.Text = text;
        l.Dock = DockStyle.Fill;
        l.TextAlign = ContentAlignment.MiddleLeft;
        l.ForeColor = ForeColor;
        return l;
    }

    private TextBox MakeTextBox() {
        TextBox t = new TextBox();
        t.Dock = DockStyle.Fill;
        t.BackColor = Color.FromArgb(40, 44, 54);
        t.ForeColor = ForeColor;
        t.BorderStyle = BorderStyle.FixedSingle;
        return t;
    }

    private TextBox MakeMultiline() {
        TextBox t = new TextBox();
        t.Dock = DockStyle.Fill;
        t.Multiline = true;
        t.ScrollBars = ScrollBars.Both;
        t.WordWrap = false;
        t.AcceptsReturn = true;
        t.AcceptsTab = true;
        t.Font = new Font("Consolas", 10f, FontStyle.Regular, GraphicsUnit.Point);
        t.BackColor = Color.FromArgb(18, 20, 26);
        t.ForeColor = Color.FromArgb(220, 225, 232);
        t.BorderStyle = BorderStyle.FixedSingle;
        return t;
    }

    private Button MakeButton(string text) {
        Button b = new Button();
        b.Text = text;
        b.Dock = DockStyle.Fill;
        b.FlatStyle = FlatStyle.Flat;
        b.FlatAppearance.BorderColor = Color.FromArgb(90, 100, 120);
        b.BackColor = Color.FromArgb(52, 60, 76);
        b.ForeColor = ForeColor;
        b.Margin = new Padding(2);
        return b;
    }

    private void SetStatus(string text) { lblStatus.Text = text; }

    private void UpdateModeUi() {
        bool toBf = cmbMode.SelectedIndex == 0;
        txtBrainInput.Enabled = !toBf;
        chkLive.Enabled = toBf;
    }

    private void MaybeLive() {
        if (!chkLive.Checked) return;
        if (cmbMode.SelectedIndex != 0) return;
        if (!string.IsNullOrEmpty(txtInputFile.Text)) return;
        try {
            string bf = BrainfuckCodec.Encode(Encoding.UTF8.GetBytes(txtInput.Text ?? string.Empty));
            txtOutput.Text = WrapBf(bf);
            SetStatus("Live preview: " + (txtInput.Text ?? string.Empty).Length + " chars -> " + bf.Length + " BF chars.");
        } catch (Exception ex) {
            SetStatus("Live convert error: " + ex.Message);
        }
    }

    private void BrowseInput() {
        using (OpenFileDialog dlg = new OpenFileDialog()) {
            dlg.Title = "Select input file (any type)";
            dlg.Filter = "All files (*.*)|*.*";
            if (dlg.ShowDialog(this) != DialogResult.OK) return;
            txtInputFile.Text = dlg.FileName;
            SetStatus("Selected input: " + dlg.FileName);
        }
    }

    private void BrowseOutput() {
        using (SaveFileDialog dlg = new SaveFileDialog()) {
            dlg.Title = "Select output file";
            bool toBf = cmbMode.SelectedIndex == 0;
            dlg.Filter = toBf ? "Brainf*ck (*.bf;*.b)|*.bf;*.b|Text (*.txt)|*.txt|All files (*.*)|*.*"
                              : "Text (*.txt)|*.txt|Binary (*.bin)|*.bin|All files (*.*)|*.*";
            dlg.FileName = toBf ? "output.bf" : "output.txt";
            if (dlg.ShowDialog(this) != DialogResult.OK) return;
            txtOutputFile.Text = dlg.FileName;
            SetStatus("Output target: " + dlg.FileName);
        }
    }

    private void LoadInputFile() {
        if (string.IsNullOrEmpty(txtInputFile.Text) || !File.Exists(txtInputFile.Text)) {
            MessageBox.Show(this, "Pick an existing input file first.", "Brainf*ck Converter", MessageBoxButtons.OK, MessageBoxIcon.Information);
            return;
        }
        try {
            byte[] data = File.ReadAllBytes(txtInputFile.Text);
            if (cmbMode.SelectedIndex == 0) {
                txtInput.Text = ToSafePreview(data);
                SetStatus("Loaded " + data.Length + " bytes from file. Preview shown as text; conversion uses the actual file bytes.");
            } else {
                txtInput.Text = Encoding.UTF8.GetString(data);
                SetStatus("Loaded " + data.Length + " bytes as Brainf*ck/text source.");
            }
        } catch (Exception ex) {
            MessageBox.Show(this, "Could not load file:\r\n" + ex.Message, "Brainf*ck Converter", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }

    private string WrapBf(string bf) {
        int width = 0;
        if (cmbWrap.SelectedIndex == 1) width = 64;
        else if (cmbWrap.SelectedIndex == 2) width = 80;
        if (width <= 0 || bf == null || bf.Length <= width) return bf;
        StringBuilder sb = new StringBuilder(bf.Length + (bf.Length / width) + 8);
        for (int i = 0; i < bf.Length; i += width) {
            int len = Math.Min(width, bf.Length - i);
            sb.Append(bf, i, len);
            sb.Append("\r\n");
        }
        return sb.ToString();
    }

    private static string ToSafePreview(byte[] data) {
        if (data == null || data.Length == 0) return string.Empty;
        bool looksText = true;
        int sample = Math.Min(data.Length, 4096);
        int bad = 0;
        for (int i = 0; i < sample; i++) {
            byte b = data[i];
            if (b == 0) { bad++; continue; }
            if (b < 9) bad++;
        }
        if (bad > sample / 20) looksText = false;
        if (looksText) {
            try {
                string s = Encoding.UTF8.GetString(data);
                if (data.Length > 200000) return s.Substring(0, 200000) + "\r\n...[preview truncated; Convert/Save uses full file bytes]...";
                return s;
            } catch { }
        }
        StringBuilder sb = new StringBuilder();
        int max = Math.Min(data.Length, 4096);
        for (int i = 0; i < max; i++) {
            byte b = data[i];
            if (b >= 32 && b <= 126) sb.Append((char)b);
            else if (b == 10) sb.Append("\n");
            else if (b == 13) sb.Append("\r");
            else if (b == 9) sb.Append("\t");
            else sb.Append('.');
        }
        if (data.Length > max) sb.Append("\r\n...[binary preview truncated; Convert/Save uses full file bytes]...");
        return sb.ToString();
    }

    private byte[] GetInputBytesForEncode() {
        if (!string.IsNullOrEmpty(txtInputFile.Text) && File.Exists(txtInputFile.Text)) {
            return File.ReadAllBytes(txtInputFile.Text);
        }
        return Encoding.UTF8.GetBytes(txtInput.Text ?? string.Empty);
    }

    private string GetBrainfuckSource() {
        if (!string.IsNullOrEmpty(txtInputFile.Text) && File.Exists(txtInputFile.Text) && (txtInput.Text == null || txtInput.Text.Length == 0)) {
            return Encoding.UTF8.GetString(File.ReadAllBytes(txtInputFile.Text));
        }
        return txtInput.Text ?? string.Empty;
    }

    private void DoConvert() {
        try {
            if (cmbMode.SelectedIndex == 0) {
                byte[] data = GetInputBytesForEncode();
                string bf = BrainfuckCodec.Encode(data);
                txtOutput.Text = WrapBf(bf);
                SetStatus("Encoded " + data.Length + " bytes -> " + bf.Length + " Brainf*ck chars.");
                return;
            }

            string src = GetBrainfuckSource();
            byte[] output = BrainfuckCodec.Execute(src, Encoding.UTF8.GetBytes(txtBrainInput.Text ?? string.Empty), 300000000);
            if (cmbMode.SelectedIndex == 1) {
                txtOutput.Text = Encoding.UTF8.GetString(output);
                SetStatus("Decoded Brainf*ck -> " + output.Length + " bytes of UTF-8 text.");
            } else {
                txtOutput.Text = ToHexDump(output);
                SetStatus("Decoded Brainf*ck -> " + output.Length + " raw bytes (shown as hex). Use Save output for .bin.");
            }
        } catch (Exception ex) {
            MessageBox.Show(this, ex.Message, "Brainf*ck Converter", MessageBoxButtons.OK, MessageBoxIcon.Error);
            SetStatus("Error: " + ex.Message);
        }
    }

    private static string ToHexDump(byte[] data) {
        if (data == null || data.Length == 0) return string.Empty;
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < data.Length; i += 16) {
            sb.Append(i.ToString("X8"));
            sb.Append("  ");
            int line = Math.Min(16, data.Length - i);
            for (int j = 0; j < 16; j++) {
                if (j < line) sb.Append(data[i + j].ToString("X2")); else sb.Append("  ");
                sb.Append(' ');
                if (j == 7) sb.Append(' ');
            }
            sb.Append(" |");
            for (int j = 0; j < line; j++) {
                byte b = data[i + j];
                sb.Append((b >= 32 && b <= 126) ? (char)b : '.');
            }
            sb.Append('|');
            sb.Append("\r\n");
        }
        return sb.ToString();
    }

    private void SaveOutput() {
        try {
            if (string.IsNullOrEmpty(txtOutput.Text) && cmbMode.SelectedIndex != 0) {
            }
            string target = txtOutputFile.Text;
            if (string.IsNullOrEmpty(target)) {
                BrowseOutput();
                target = txtOutputFile.Text;
                if (string.IsNullOrEmpty(target)) return;
            }

            if (cmbMode.SelectedIndex == 2) {
                string src = GetBrainfuckSource();
                byte[] output = BrainfuckCodec.Execute(src, Encoding.UTF8.GetBytes(txtBrainInput.Text ?? string.Empty), 300000000);
                File.WriteAllBytes(target, output);
                SetStatus("Saved " + output.Length + " raw bytes to " + target);
                return;
            }

            if (cmbMode.SelectedIndex == 0 && !string.IsNullOrEmpty(txtInputFile.Text) && File.Exists(txtInputFile.Text)) {
                byte[] data = File.ReadAllBytes(txtInputFile.Text);
                string bf = BrainfuckCodec.Encode(data);
                bf = WrapBf(bf);
                File.WriteAllText(target, bf, new UTF8Encoding(false));
                txtOutput.Text = bf;
                SetStatus("Saved Brainf*ck (" + bf.Length + " chars) to " + target);
                return;
            }

            File.WriteAllText(target, txtOutput.Text ?? string.Empty, new UTF8Encoding(false));
            SetStatus("Saved output to " + target);
        } catch (Exception ex) {
            MessageBox.Show(this, "Could not save output:\r\n" + ex.Message, "Brainf*ck Converter", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }

    private void CopyOutput() {
        try {
            if (!string.IsNullOrEmpty(txtOutput.Text)) Clipboard.SetText(txtOutput.Text);
            SetStatus("Output copied to clipboard.");
        } catch (Exception ex) {
            SetStatus("Copy failed: " + ex.Message);
        }
    }

    private void SwapOutputToInput() {
        txtInputFile.Text = string.Empty;
        txtInput.Text = txtOutput.Text ?? string.Empty;
        SetStatus("Output moved to input. Pick a mode and Convert.");
    }


    private void InitKrillBrand() {
        try {
            byte[] bytes = Convert.FromBase64String(KrillIconBase64);
            krillIconImg = LoadKrillImage(bytes);
            try {
                using (MemoryStream ms = new MemoryStream(bytes)) { this.Icon = new Icon(ms); }
            } catch { }
        } catch {
            krillIconImg = null;
        }
    }

    private static Image LoadKrillImage(byte[] bytes) {
        if (bytes != null && bytes.Length >= 22) {
            try {
                int count = BitConverter.ToUInt16(bytes, 4);
                int offset = 6;
                int bestLen = 0; int bestOff = 0; int bestSize = -1;
                for (int i = 0; i < count && offset + 16 <= bytes.Length; i++) {
                    int w = bytes[offset] == 0 ? 256 : bytes[offset];
                    int h = bytes[offset + 1] == 0 ? 256 : bytes[offset + 1];
                    int len = BitConverter.ToInt32(bytes, offset + 8);
                    int off = BitConverter.ToInt32(bytes, offset + 12);
                    int size = w * h;
                    if (size > bestSize && off >= 0 && len > 0 && off + len <= bytes.Length) {
                        bestSize = size; bestLen = len; bestOff = off;
                    }
                    offset += 16;
                }
                if (bestLen > 0 && bestOff + bestLen <= bytes.Length) {
                    bool isPng = bytes[bestOff] == 0x89 && bytes[bestOff + 1] == 0x50;
                    if (isPng) {
                        byte[] png = new byte[bestLen];
                        Buffer.BlockCopy(bytes, bestOff, png, 0, bestLen);
                        using (MemoryStream ms = new MemoryStream(png)) {
                            return new Bitmap(ms);
                        }
                    }
                }
            } catch { }
            try {
                using (MemoryStream ms = new MemoryStream(bytes)) {
                    using (Icon ico = new Icon(ms)) { return ico.ToBitmap(); }
                }
            } catch { }
            try {
                using (MemoryStream ms = new MemoryStream(bytes)) { return new Bitmap(ms); }
            } catch { }
        }
        return DrawFallbackKrillIcon();
    }

    private static Image DrawFallbackKrillIcon() {
        Bitmap bmp = new Bitmap(64, 64);
        using (Graphics g = Graphics.FromImage(bmp)) {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.Clear(Color.Transparent);
            using (SolidBrush body = new SolidBrush(Color.FromArgb(255, 130, 170, 220))) {
                g.FillEllipse(body, 10, 18, 40, 24);
            }
            using (SolidBrush tail = new SolidBrush(Color.FromArgb(255, 110, 150, 210))) {
                g.FillEllipse(tail, 42, 20, 16, 10);
                g.FillEllipse(tail, 42, 32, 16, 10);
            }
            using (SolidBrush eye = new SolidBrush(Color.FromArgb(30, 30, 30))) {
                g.FillEllipse(eye, 16, 24, 5, 5);
            }
            using (Pen leg = new Pen(Color.FromArgb(220, 180, 190, 210), 1.5f)) {
                g.DrawLine(leg, 20, 40, 16, 50);
                g.DrawLine(leg, 28, 42, 26, 52);
                g.DrawLine(leg, 36, 42, 38, 52);
                g.DrawLine(leg, 44, 40, 48, 50);
            }
            using (Pen outline = new Pen(Color.FromArgb(80, 200, 220, 255), 1f)) {
                g.DrawEllipse(outline, 10, 18, 40, 24);
            }
        }
        return bmp;
    }

    private Panel BuildBrandPanel() {
        Panel p = new Panel();
        p.BackColor = Color.FromArgb(18, 20, 26);
        p.Padding = new Padding(6);

        picKrill = new PictureBox();
        picKrill.Size = new Size(56, 56);
        picKrill.Location = new Point(8, 8);
        picKrill.SizeMode = PictureBoxSizeMode.Zoom;
        picKrill.Cursor = Cursors.Hand;
        picKrill.BackColor = Color.Transparent;
        if (krillIconImg != null) picKrill.Image = (Image)krillIconImg.Clone();
        picKrill.Click += delegate { OpenKrillLink(); };
        ToolTip tip = new ToolTip();
        tip.SetToolTip(picKrill, "Open KRiLL releases on GitHub");
        p.Controls.Add(picKrill);

        Label title = new Label();
        title.AutoSize = true;
        title.Location = new Point(74, 10);
        title.Font = new Font("Segoe UI", 14f, FontStyle.Bold, GraphicsUnit.Point);
        title.ForeColor = Color.FromArgb(110, 225, 185);
        title.Text = "KRiLL Brainf*ck Converter";
        title.Cursor = Cursors.Hand;
        title.Click += delegate { OpenKrillLink(); };
        p.Controls.Add(title);

        Label sub = new Label();
        sub.AutoSize = true;
        sub.Location = new Point(76, 40);
        sub.ForeColor = Color.FromArgb(170, 180, 195);
        sub.Text = "Spin the KRiLL to open the KRiLL releases page";
        p.Controls.Add(sub);

        spinTimer = new Timer();
        spinTimer.Interval = 50;
        spinTimer.Tick += delegate { SpinKrillTick(); };
        spinTimer.Start();
        return p;
    }

    private void SpinKrillTick() {
        if (krillIconImg == null || picKrill == null) return;
        krillAngle += 12f;
        if (krillAngle >= 360f) krillAngle -= 360f;
        Image old = picKrill.Image;
        picKrill.Image = RotateImage(krillIconImg, krillAngle);
        if (old != null && old != krillIconImg) old.Dispose();
    }

    private static Image RotateImage(Image src, float angle) {
        Bitmap bmp = new Bitmap(src.Width, src.Height);
        bmp.SetResolution(src.HorizontalResolution, src.VerticalResolution);
        using (Graphics g = Graphics.FromImage(bmp)) {
            g.TranslateTransform((float)src.Width / 2f, (float)src.Height / 2f);
            g.RotateTransform(angle);
            g.TranslateTransform(-(float)src.Width / 2f, -(float)src.Height / 2f);
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.SmoothingMode = SmoothingMode.HighQuality;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.DrawImage(src, new Point(0, 0));
        }
        return bmp;
    }

    private void OpenKrillLink() {
        try {
            Process.Start(new ProcessStartInfo(ReleasesUrl) { UseShellExecute = true });
        } catch (Exception ex) {
            SetStatus("Could not open link: " + ex.Message);
        }
    }

    protected override void OnFormClosed(FormClosedEventArgs e) {
        try { if (spinTimer != null) spinTimer.Stop(); } catch { }
        base.OnFormClosed(e);
    }
    private void ShowHelp() {
        MessageBox.Show(this,
            "KRiLL Brainf*ck Converter\r\n\r\n" +
            "Modes:\r\n" +
            "- Text/Bytes -> Brainf*ck: converts input text or any selected file's bytes into a Brainf*ck program that prints those bytes.\r\n" +
            "- Brainf*ck -> Text: runs Brainf*ck and shows output as UTF-8 text.\r\n" +
            "- Brainf*ck -> Raw bytes (hex): runs Brainf*ck and lets you save the exact output bytes.\r\n\r\n" +
            "Notes:\r\n" +
            "- Brainf*ck is Turing-complete but not a practical format for normal source code conversion.\r\n" +
            "- \"Any language file\" can be encoded as bytes into Brainf*ck and decoded back to the original bytes.\r\n" +
            "- The BF input (,) field supplies bytes for Brainf*ck programs that read input.\r\n" +
            "- Execution is capped to prevent infinite loops from freezing the app.",
            "About / Help", MessageBoxButtons.OK, MessageBoxIcon.Information);
    }
}

internal static class BrainfuckCodec {
    public static string Encode(byte[] data) {
        if (data == null || data.Length == 0) return string.Empty;
        StringBuilder sb = new StringBuilder(data.Length * 8);
        int cur = 0;
        for (int i = 0; i < data.Length; i++) {
            int target = data[i];
            int delta = target - cur;
            if (delta > 0) {
                int wrapMinus = 256 - delta;
                if (delta <= wrapMinus) AppendRepeat(sb, '+', delta);
                else AppendRepeat(sb, '-', wrapMinus);
            } else if (delta < 0) {
                int ad = -delta;
                int wrapPlus = 256 - ad;
                if (ad <= wrapPlus) AppendRepeat(sb, '-', ad);
                else AppendRepeat(sb, '+', wrapPlus);
            }
            sb.Append('.');
            cur = target;
        }
        return sb.ToString();
    }

    private static void AppendRepeat(StringBuilder sb, char c, int count) {
        for (int i = 0; i < count; i++) sb.Append(c);
    }

    public static byte[] Execute(string code, byte[] input, int maxSteps) {
        if (code == null) code = string.Empty;
        if (input == null) input = new byte[0];
        int[] jump = BuildJumpTable(code);
        List<byte> tape = new List<byte>(1024);
        tape.Add(0);
        List<byte> output = new List<byte>(1024);
        int ptr = 0;
        int ip = 0;
        int inPtr = 0;
        int steps = 0;

        while (ip < code.Length) {
            char c = code[ip];
            switch (c) {
                case '>':
                    ptr++;
                    if (ptr >= tape.Count) tape.Add(0);
                    break;
                case '<':
                    ptr--;
                    if (ptr < 0) throw new InvalidOperationException("Brainf*ck pointer moved left of cell 0.");
                    break;
                case '+':
                    tape[ptr] = (byte)((tape[ptr] + 1) & 0xFF);
                    break;
                case '-':
                    tape[ptr] = (byte)((tape[ptr] - 1) & 0xFF);
                    break;
                case '.':
                    output.Add(tape[ptr]);
                    break;
                case ',':
                    tape[ptr] = inPtr < input.Length ? input[inPtr++] : (byte)0;
                    break;
                case '[':
                    if (tape[ptr] == 0) ip = jump[ip];
                    break;
                case ']':
                    if (tape[ptr] != 0) ip = jump[ip];
                    break;
                default:
                    break;
            }
            ip++;
            steps++;
            if (steps > maxSteps) throw new InvalidOperationException("Execution stopped: step limit reached (" + maxSteps + "). The program may be infinite or too large to run here.");
            if (output.Count > 16 * 1024 * 1024) throw new InvalidOperationException("Execution stopped: output exceeded 16 MB limit.");
        }
        return output.ToArray();
    }

    private static int[] BuildJumpTable(string code) {
        int[] jump = new int[code.Length];
        for (int i = 0; i < jump.Length; i++) jump[i] = -1;
        Stack<int> stack = new Stack<int>();
        for (int i = 0; i < code.Length; i++) {
            char c = code[i];
            if (c == '[') {
                stack.Push(i);
            } else if (c == ']') {
                if (stack.Count == 0) throw new InvalidOperationException("Brainf*ck syntax error: unmatched ']' at position " + i + ".");
                int open = stack.Pop();
                jump[open] = i;
                jump[i] = open;
            }
        }
        if (stack.Count > 0) throw new InvalidOperationException("Brainf*ck syntax error: unmatched '[' at position " + stack.Pop() + ".");
        return jump;
    }
}
