<# :
:: DESC: Generates 1-1000 random 5x5 BINGO cards (B 1-15, I 16-30, N 31-45, G 46-60, O 61-75, center FREE). Mark called numbers across all cards with a keypad.
:: DESC: Graphical BINGO card generator/marker. Slider picks card count (1-1000), keypad enters called numbers, matching cells are marked on every card.
@echo off
setlocal EnableExtensions
title BINGO Cards
cd /d "%~dp0"

set "APP_NAME=KRiLL_BingoCards_v1_0"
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
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Globalization;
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

internal sealed class BingoCard {
    public int[,] Numbers = new int[5, 5];
    public bool[,] Marked = new bool[5, 5];
    public int Id;

    public BingoCard(int id, Random rng) {
        Id = id;
        int[] ranges = new int[] { 1, 16, 31, 46, 61 };
        for (int col = 0; col < 5; col++) {
            List<int> pool = new List<int>();
            for (int n = ranges[col]; n < ranges[col] + 15; n++) pool.Add(n);
            for (int i = pool.Count - 1; i > 0; i--) {
                int j = rng.Next(i + 1);
                int tmp = pool[i]; pool[i] = pool[j]; pool[j] = tmp;
            }
            int take = 0;
            for (int row = 0; row < 5; row++) {
                if (col == 2 && row == 2) {
                    Numbers[row, col] = 0;
                    Marked[row, col] = true;
                } else {
                    Numbers[row, col] = pool[take++];
                    Marked[row, col] = false;
                }
            }
        }
    }

    public int MarkNumber(int number) {
        int hits = 0;
        for (int r = 0; r < 5; r++) {
            for (int c = 0; c < 5; c++) {
                if (Numbers[r, c] == number && !Marked[r, c]) {
                    Marked[r, c] = true;
                    hits++;
                }
            }
        }
        return hits;
    }

    public void ClearMarks() {
        for (int r = 0; r < 5; r++) {
            for (int c = 0; c < 5; c++) {
                Marked[r, c] = (r == 2 && c == 2);
            }
        }
    }
}

internal sealed class CardPanel : Panel {
    private readonly BingoCard card;
    private readonly Font headerFont;
    private readonly Font numFont;
    private readonly Font freeFont;
    private readonly Font titleFont;

    public CardPanel(BingoCard card) {
        this.card = card;
        Width = 260;
        Height = 320;
        Margin = new Padding(8);
        BackColor = Color.FromArgb(252, 250, 244);
        ForeColor = Color.FromArgb(28, 28, 28);
        DoubleBuffered = true;
        headerFont = new Font("Segoe UI", 16f, FontStyle.Bold);
        numFont = new Font("Segoe UI", 14f, FontStyle.Bold);
        freeFont = new Font("Segoe UI", 9f, FontStyle.Bold);
        titleFont = new Font("Segoe UI", 9f, FontStyle.Bold);
    }

    protected override void OnPaint(PaintEventArgs e) {
        base.OnPaint(e);
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(BackColor);

        using (Pen border = new Pen(Color.FromArgb(60, 60, 60), 2f)) {
            g.DrawRectangle(border, 1, 1, Width - 3, Height - 3);
        }

        string title = "Card #" + card.Id.ToString(CultureInfo.InvariantCulture);
        SizeF tsize = g.MeasureString(title, titleFont);
        g.DrawString(title, titleFont, Brushes.DimGray, (Width - tsize.Width) / 2f, 4f);

        float top = 28f;
        float headerH = 34f;
        float gridTop = top + headerH;
        float gridH = Height - gridTop - 10f;
        float gridW = Width - 20f;
        float left = 10f;
        float cellW = gridW / 5f;
        float cellH = gridH / 5f;
        string[] headers = new string[] { "B", "I", "N", "G", "O" };
        Color[] hcolors = new Color[] {
            Color.FromArgb(198, 57, 57),
            Color.FromArgb(224, 140, 35),
            Color.FromArgb(46, 140, 90),
            Color.FromArgb(52, 108, 196),
            Color.FromArgb(124, 72, 180)
        };

        for (int c = 0; c < 5; c++) {
            RectangleF hr = new RectangleF(left + c * cellW, top, cellW, headerH);
            using (SolidBrush hb = new SolidBrush(hcolors[c])) {
                g.FillRectangle(hb, hr);
            }
            using (Pen p = new Pen(Color.FromArgb(40, 40, 40), 1f)) {
                g.DrawRectangle(p, hr.X, hr.Y, hr.Width, hr.Height);
            }
            SizeF hs = g.MeasureString(headers[c], headerFont);
            g.DrawString(headers[c], headerFont, Brushes.White, hr.X + (hr.Width - hs.Width) / 2f, hr.Y + (hr.Height - hs.Height) / 2f);
        }

        for (int r = 0; r < 5; r++) {
            for (int c = 0; c < 5; c++) {
                RectangleF cell = new RectangleF(left + c * cellW, gridTop + r * cellH, cellW, cellH);
                bool marked = card.Marked[r, c];
                bool free = (r == 2 && c == 2);
                if (marked) {
                    using (SolidBrush mb = new SolidBrush(Color.FromArgb(255, 232, 140))) {
                        g.FillRectangle(mb, cell);
                    }
                    using (Pen gp = new Pen(Color.FromArgb(180, 90, 40), 2f)) {
                        float pad = 6f;
                        g.DrawEllipse(gp, cell.X + pad, cell.Y + pad, cell.Width - pad * 2, cell.Height - pad * 2);
                    }
                } else {
                    using (SolidBrush wb = new SolidBrush(Color.White)) {
                        g.FillRectangle(wb, cell);
                    }
                }
                using (Pen p = new Pen(Color.FromArgb(60, 60, 60), 1f)) {
                    g.DrawRectangle(p, cell.X, cell.Y, cell.Width, cell.Height);
                }

                string text = free ? "FREE" : card.Numbers[r, c].ToString(CultureInfo.InvariantCulture);
                Font f = free ? freeFont : numFont;
                SizeF sz = g.MeasureString(text, f);
                Brush tb = marked ? Brushes.DarkRed : Brushes.Black;
                g.DrawString(text, f, tb, cell.X + (cell.Width - sz.Width) / 2f, cell.Y + (cell.Height - sz.Height) / 2f);
            }
        }
    }

    protected override void Dispose(bool disposing) {
        if (disposing) {
            headerFont.Dispose();
            numFont.Dispose();
            freeFont.Dispose();
            titleFont.Dispose();
        }
        base.Dispose(disposing);
    }
}
internal sealed class MainForm : Form {
    private const string KrillIconBase64 = "AAABAAEAQEAAAAEAIAAeCgAAFgAAAIlQTkcNChoKAAAADUlIRFIAAABAAAAAQAgGAAAAqmlx3gAAAAFzUkdCAK7OHOkAAAAEZ0FNQQAAsY8L/GEFAAAACXBIWXMAAA7DAAAOwwHHb6hkAAAJs0lEQVR4Xu1ba2xcxRXmJ/+o1BZBq8QpxMTgPB3yMEkab7y7d21s50EekODUTrASG2GcOLFMcVM3SXEgoUm8j2t7EY4sQcHB2di7G9stECER8RAtj6hUVSsEKmkpMQQQqdTmx1TfuHM998zd3Xt31/ZG4kifEt9zd+a85syZx73hhu/oO5oS8p3rWV420r1OGw23A6UvnXjDPXDyXRmCpw331GjD4ZLV53tvpO1cNwThobD7jP+0FtP/7RsNs3TgGfC/DIOUx3pvoX3kJEHp0v4TI1q8+xpVJlO4I51/0IZ7dudkZCBkEcZUaIE1zx1jyw7uYQsbtnPka6Vstmu1CYK35LF6VhI+rLQh4B0K/gtRQWWYFiof7VnoHui8QIUEXKeOcIV+snwZu+VHsxxj5vwFrHDrBrays01pmxtiMPgJIo7KNCWEMPQMBl6gQgFLDzzC8hYvVhTKBDPunMuN6Y34lf48Q8H3pjRHoDPPYOADKsg9HfuzrjjFj2cXsLub65gW083REAtdQTRSWbNO6ASdyZ0jRNMN83SBiECukOXQ4l3XfKPd91OZs0ZonGb3BXVbFeGmEkimdFh4oqHDVPaMCcqbQi7iZ3MqvIpA0wEMO8wysnz+/s74t6dORqgeaRGqONnz6GyqQz4VkBtW6e1cvqqRMLvU18munjoJdFB9HBESnjzmoTw6owLkAm7Nm21MmY3Rbm6Ab3pP/Ofb3kB6MwSmOvfZwEU57Cc7y2cKOEcMh/MvBLkRPu7rbKG62SLU8fK4QsKhHeYi4CQ468mIzg3w++c7L1PdUhKmO1n56c72TgFnPTbUxQ3w+m8DzPH0KJe3K461Kh1cD2g7vJ8bINYf5IWS7UUU6mvZ+7mW8e2ir6meG6B7IDSuS0zfR3W1JO8Z/0dCeZS3tOHrAXkzZ7PPup7iBtgZ7+G6oFJMuWaQvY96Gysy2ng24Z03n1UuXMRBeZmg2l3Klb94rN1UJGmxkJ/qbCL36eNviZex6KANZwNQ+pWajexy8w4Fb9fdz+6zmGqdGuqdjjZugNZN63nFahggrl9NmAvWnu/9nlzxZdv7M2fcxo6UlSpKW6Fv471sv2sVe33HZoUnDPW4ezVvk/YjvP+x/wk+FPDMFAXD4RKqOye53kdZSRt2iuKCu7jHVhfO5X8fr/Aoiljh8+ZaNta8U3luBRoxUPgvxw9xA+xdV2U8RzSnHAalpzvj4qV0533h5UtNNUQpVXgrQHn6zA4eWLqE9x+sqxmf+w+Zp25suQndvNHQZ1R3XvZmGv7wNDxChZssxLZWsU8fHTf0R43b2Y41Lq78l888ze5ZUKTIJy+bvSPdBSYDeEfCPsHEXh798dzb71CeyYDn39+9VRHSCcYsnlkBShflzWI33fQDNuOHt7IP67exsX0PsbHAE9wAHdUPKPIB2KoTOvpGwq0mA2C7WTCx00J/vGtFMc/cyMaUB4TWaoqgAnbD3y66qzxceYFD7lXscksd+/o3B9iHx9qNxEdx16aqiTxwrqvHbIDRcLtgYvOR/hiJRggAZfPzJjqB9+mYdwonRoLHb/7+zYYBfle9zuBtL16uyC6A9YExBM4GRk0GkFd+sBT9MbK5LATG3CM/XcF5GPtUSKdwYgDgzZ2b2S9cK9jAlgrjGYbBk5WJd6lQ0gsdPZHgX00GwFmdYFote4vyCxQhAAyLI+X25vbJxpcH9/Ic8OLeBla2rFjRAYndiIBY6IrJAHL9b7X4QcjTDnMNV460cgMIPF37oJIPhI6AyQCeoeDXgpFoCqQdOoe94iZd/LnhQTZvTiFXXBhh+Od7TEYo7T8+kQiH9VkTBjgTuCQYiba90AHtdAL2lEtW4aVbBAmIYgjAEBCrwXDDTuO5fKBiWhPIB5uomqjyQKIiB4apWb7U9kyAhPePPQmU3WvxzAZQZlN5YQQURTCCa/ESvl9oeD+uXzWU5wZIMQsA56o3KB0jCYoiqbZ4mS0j7HOtYvcW3c1+XVnGnqrwsoOaiwMzDdrC/+20IwDlrRZFALwviiNEttARB6smA3iioaOCOa9ms9IQ0L+lUumYvoMFkFjqjrXsYl883sAu73uI/41IEcvZw+sr2Fcdray+1KW0UTJ/EatfU8KiFgaXAYegP/p7GVgQwQB9jbtM6wHPYOAtkwF8Iz1NgrmosVZpCHhmQxnvGDUAvE35MlAxnn+4livpv69CWccP1FVzHpSlv23yujkP/2L2wW+x9KWRQn9nhYcryo08YKoEY/pzZgNIS+FEm6DoHHkgldWBvBm3s7//qpn9ra1J4QHvtjRwJfEe5Yno2LZypcJzirMtjcbSGBWuYYDRHvOJEfbKJOtYnv7Aq3IJnAybiou5Et3bNiq8/Fl3cN6bzbsVHtC7fQvn+4qsZyO7QOJDEgQwPWKRZ+SAkbDPZACQO+L/k3jhzvXlSoNOIJSoWrJU4UEx8J7fYb3nENv9M85fXFCo8OwCc//Fo780xr9cBWrnuv5ruS2GJaJ4Cfd5aKN2kSr8xRg/UFmm8ABEBvj0uRPAABj32BbLv20OT+xCN1+8K0Z154RNAnkY4LCRNmwHycIfwHPw8R7lATBcIuM5BZTHv/I9o6QXrDyRwKfixUTTYSokC3/gtUfrOH9evppngGT5IR3Iq0AAm79Ub4Nwu0K8iLrZaRSkCn8AfIA+BzDuYQDkAcpLFzjcMbwf1y9QnU3EL0ANBb5JNwrgVUTA0Y1rFR4XpnB+UgVFgkQblJcOqPdx2YPqrBDO0DKJgmSAh5H9W8o1hSf4KJKsKsR0IF+41IZCw1RXS8IUId8KSVQZ5jrMJ0Jd15Sd4GQkl8aYEaw2SXIZuEbn6EyQEo+CqP5P0QAaQ6O0o1wEhqy4MDXuff1qylNhK8ItkfHLh+MNYTxlMx9MFlDECZkBy7LXLtHLErl+XwBHerK8GMpUJ8ekxbra5EZh4VyMBKq8suTNhLxRfUBuHGMsV3ICnEHDHjfILRc86dL49fhQRO4kF26MyjdEDeUHAx8kLXczIblI+n+YOa4WswUc4NA7wojUrHreinDDgn4IBUGm6vI0os7yK5JsJDy7hKoKO6tUCIRjom31TIFNDTrWAczzGU116RJCDZsoNBoA1AzIyokOWewCiRbfDckrOpPy0dCzaRU52SR+uWooGKLCCWAvDnd0xNdhiY7ekNDEO8gryb4c06KhVx3V9lNBOGujM0UqYMjQ73+SwRvT/5jwlleuECIC2+wwBsYnVcIp4G3cYDEdZl5PhATFvwmO6y/jDFJeZJkUjetf8G+I4/oF7NvDiJM+pU03TfdH0v8DyXHio5iT2OMAAAAASUVORK5CYII=";
    private readonly List<BingoCard> cards = new List<BingoCard>();
    private readonly HashSet<int> called = new HashSet<int>();
    private readonly Random rng = new Random();
    private readonly FlowLayoutPanel cardsPanel;
    private readonly TrackBar slider;
    private readonly NumericUpDown countUpDown;
    private readonly NumericUpDown numberUpDown;
    private readonly Label statusLabel;
    private readonly Label calledLabel;
    private readonly TextBox calledListBox;
    private PictureBox picKrill;
    private Timer spinTimer;
    private Image krillIconImg;
    private float krillAngle;
    private int lastBingoLines;
    private int lastBingoCards;

    public MainForm() {
        Text = "BINGO Cards - KRiLL";
        StartPosition = FormStartPosition.CenterScreen;
        Width = 1200;
        Height = 800;
        MinimumSize = new Size(980, 640);
        BackColor = Color.FromArgb(32, 36, 42);
        Font = new Font("Segoe UI", 9f, FontStyle.Regular, GraphicsUnit.Point);

        Panel top = new Panel();
        top.Dock = DockStyle.Top;
        top.Height = 150;
        top.BackColor = Color.FromArgb(44, 50, 60);
        top.Padding = new Padding(10);
        Controls.Add(top);

        InitKrillBrand();
        picKrill = new PictureBox();
        picKrill.Size = new Size(56, 56);
        picKrill.Location = new Point(10, 8);
        picKrill.SizeMode = PictureBoxSizeMode.Zoom;
        picKrill.BackColor = Color.Transparent;
        if (krillIconImg != null) picKrill.Image = (Image)krillIconImg.Clone();
        picKrill.Cursor = Cursors.Hand;
        picKrill.Click += delegate { try { System.Diagnostics.Process.Start("https://github.com/kittywantswing/KRiLL-.BAT-runner/releases/"); } catch { } };
        top.Controls.Add(picKrill);

        Label title = new Label();
        title.Text = "BINGO Card Marker";
        title.Font = new Font("Segoe UI", 18f, FontStyle.Bold);
        title.ForeColor = Color.White;
        title.AutoSize = true;
        title.Location = new Point(74, 8);
        top.Controls.Add(title);

        Label sub = new Label();
        sub.Text = "B=1-15  I=16-30  N=31-45  G=46-60  O=61-75  (center FREE)";
        sub.Font = new Font("Segoe UI", 9f, FontStyle.Regular);
        sub.ForeColor = Color.FromArgb(210, 220, 235);
        sub.AutoSize = true;
        sub.Location = new Point(76, 42);
        top.Controls.Add(sub);

        spinTimer = new Timer();
        spinTimer.Interval = 50;
        spinTimer.Tick += delegate { SpinKrillTick(); };
        spinTimer.Start();
        FormClosed += delegate { if (spinTimer != null) spinTimer.Stop(); };

        Label countLbl = new Label();
        countLbl.Text = "Cards (1-1000):";
        countLbl.ForeColor = Color.White;
        countLbl.AutoSize = true;
        countLbl.Location = new Point(12, 72);
        top.Controls.Add(countLbl);

        slider = new TrackBar();
        slider.Minimum = 1;
        slider.Maximum = 1000;
        slider.TickFrequency = 50;
        slider.SmallChange = 1;
        slider.LargeChange = 25;
        slider.Value = 4;
        slider.Location = new Point(120, 64);
        slider.Width = 420;
        slider.Height = 45;
        slider.Scroll += delegate { countUpDown.Value = slider.Value; };
        top.Controls.Add(slider);

        countUpDown = new NumericUpDown();
        countUpDown.Minimum = 1;
        countUpDown.Maximum = 1000;
        countUpDown.Value = 4;
        countUpDown.Width = 80;
        countUpDown.Location = new Point(550, 70);
        countUpDown.ValueChanged += delegate { slider.Value = (int)countUpDown.Value; };
        top.Controls.Add(countUpDown);

        Button genBtn = new Button();
        genBtn.Text = "Generate Cards";
        genBtn.Width = 130;
        genBtn.Height = 30;
        genBtn.Location = new Point(640, 68);
        genBtn.BackColor = Color.FromArgb(70, 130, 180);
        genBtn.ForeColor = Color.White;
        genBtn.FlatStyle = FlatStyle.Flat;
        genBtn.Click += delegate { GenerateCards((int)countUpDown.Value); };
        top.Controls.Add(genBtn);

        Button clearMarksBtn = new Button();
        clearMarksBtn.Text = "Clear Marks";
        clearMarksBtn.Width = 100;
        clearMarksBtn.Height = 30;
        clearMarksBtn.Location = new Point(780, 68);
        clearMarksBtn.BackColor = Color.FromArgb(120, 90, 60);
        clearMarksBtn.ForeColor = Color.White;
        clearMarksBtn.FlatStyle = FlatStyle.Flat;
        clearMarksBtn.Click += delegate { ClearMarks(); };
        top.Controls.Add(clearMarksBtn);

        Label numLbl = new Label();
        numLbl.Text = "Call number (1-75):";
        numLbl.ForeColor = Color.White;
        numLbl.AutoSize = true;
        numLbl.Location = new Point(12, 112);
        top.Controls.Add(numLbl);

        numberUpDown = new NumericUpDown();
        numberUpDown.Minimum = 1;
        numberUpDown.Maximum = 75;
        numberUpDown.Value = 1;
        numberUpDown.Width = 80;
        numberUpDown.Location = new Point(140, 110);
        numberUpDown.KeyDown += NumberUpDown_KeyDown;
        top.Controls.Add(numberUpDown);

        Button markBtn = new Button();
        markBtn.Text = "Mark Number";
        markBtn.Width = 110;
        markBtn.Height = 30;
        markBtn.Location = new Point(230, 108);
        markBtn.BackColor = Color.FromArgb(60, 150, 95);
        markBtn.ForeColor = Color.White;
        markBtn.FlatStyle = FlatStyle.Flat;
        markBtn.Click += delegate { MarkCalledNumber((int)numberUpDown.Value); };
        top.Controls.Add(markBtn);

        Button unmarkBtn = new Button();
        unmarkBtn.Text = "Undo Last";
        unmarkBtn.Width = 90;
        unmarkBtn.Height = 30;
        unmarkBtn.Location = new Point(348, 108);
        unmarkBtn.BackColor = Color.FromArgb(150, 85, 70);
        unmarkBtn.ForeColor = Color.White;
        unmarkBtn.FlatStyle = FlatStyle.Flat;
        unmarkBtn.Click += delegate { UndoLast(); };
        top.Controls.Add(unmarkBtn);

        statusLabel = new Label();
        statusLabel.Text = "Ready.";
        statusLabel.ForeColor = Color.FromArgb(255, 230, 140);
        statusLabel.AutoSize = true;
        statusLabel.Location = new Point(450, 114);
        top.Controls.Add(statusLabel);

        Panel right = new Panel();
        right.Dock = DockStyle.Right;
        right.Width = 250;
        right.BackColor = Color.FromArgb(40, 44, 52);
        right.Padding = new Padding(8);
        Controls.Add(right);

        Label padLbl = new Label();
        padLbl.Text = "Number Keypad";
        padLbl.Font = new Font("Segoe UI", 11f, FontStyle.Bold);
        padLbl.ForeColor = Color.White;
        padLbl.Dock = DockStyle.Top;
        padLbl.Height = 28;
        right.Controls.Add(padLbl);

        calledLabel = new Label();
        calledLabel.Text = "Called: 0";
        calledLabel.ForeColor = Color.FromArgb(190, 230, 190);
        calledLabel.Dock = DockStyle.Top;
        calledLabel.Height = 22;
        right.Controls.Add(calledLabel);

        calledListBox = new TextBox();
        calledListBox.Multiline = true;
        calledListBox.ReadOnly = true;
        calledListBox.ScrollBars = ScrollBars.Vertical;
        calledListBox.Dock = DockStyle.Bottom;
        calledListBox.Height = 140;
        calledListBox.BackColor = Color.FromArgb(28, 30, 36);
        calledListBox.ForeColor = Color.FromArgb(220, 220, 220);
        calledListBox.Font = new Font("Consolas", 9f);
        right.Controls.Add(calledListBox);

        TableLayoutPanel keypad = new TableLayoutPanel();
        keypad.Dock = DockStyle.Fill;
        keypad.ColumnCount = 5;
        keypad.RowCount = 15;
        keypad.AutoScroll = true;
        keypad.Padding = new Padding(2);
        for (int i = 0; i < 5; i++) keypad.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 20f));
        for (int i = 0; i < 15; i++) keypad.RowStyles.Add(new RowStyle(SizeType.Absolute, 34f));
        right.Controls.Add(keypad);
        keypad.BringToFront();

        for (int n = 1; n <= 75; n++) {
            Button b = new Button();
            b.Text = n.ToString(CultureInfo.InvariantCulture);
            b.Tag = n;
            b.Dock = DockStyle.Fill;
            b.Margin = new Padding(2);
            b.FlatStyle = FlatStyle.Flat;
            b.Font = new Font("Segoe UI", 8f, FontStyle.Bold);
            b.BackColor = KeypadColorFor(n);
            b.ForeColor = Color.White;
            b.Click += Keypad_Click;
            int row = (n - 1) / 5;
            int col = (n - 1) % 5;
            keypad.Controls.Add(b, col, row);
        }

        cardsPanel = new FlowLayoutPanel();
        cardsPanel.Dock = DockStyle.Fill;
        cardsPanel.AutoScroll = true;
        cardsPanel.BackColor = Color.FromArgb(26, 30, 36);
        cardsPanel.Padding = new Padding(10);
        Controls.Add(cardsPanel);
        cardsPanel.BringToFront();

        GenerateCards(4);
    }
    private void NumberUpDown_KeyDown(object sender, KeyEventArgs e) {
        if (e.KeyCode == Keys.Enter) {
            MarkCalledNumber((int)numberUpDown.Value);
            e.Handled = true;
            e.SuppressKeyPress = true;
        }
    }

    private void Keypad_Click(object sender, EventArgs e) {
        Button b = sender as Button;
        if (b == null || b.Tag == null) return;
        int n = (int)b.Tag;
        numberUpDown.Value = n;
        MarkCalledNumber(n);
    }

    private static Color KeypadColorFor(int n) {
        if (n <= 15) return Color.FromArgb(150, 55, 55);
        if (n <= 30) return Color.FromArgb(170, 110, 35);
        if (n <= 45) return Color.FromArgb(45, 120, 80);
        if (n <= 60) return Color.FromArgb(50, 95, 160);
        return Color.FromArgb(100, 65, 150);
    }

    private void GenerateCards(int count) {
        if (count < 1) count = 1;
        if (count > 1000) count = 1000;
        cards.Clear();
        called.Clear();
        cardsPanel.SuspendLayout();
        cardsPanel.Controls.Clear();
        for (int i = 1; i <= count; i++) {
            BingoCard card = new BingoCard(i, rng);
            cards.Add(card);
            cardsPanel.Controls.Add(new CardPanel(card));
        }
        cardsPanel.ResumeLayout();
        lastBingoLines = 0;
        lastBingoCards = 0;
        UpdateCalledLabel();
        statusLabel.Text = "Generated " + count.ToString(CultureInfo.InvariantCulture) + " card(s).";
    }

    private void MarkCalledNumber(int number) {
        if (number < 1 || number > 75) {
            statusLabel.Text = "Enter a number from 1 to 75.";
            return;
        }
        if (called.Contains(number)) {
            statusLabel.Text = "Number " + number.ToString(CultureInfo.InvariantCulture) + " was already called.";
            return;
        }
        called.Add(number);
        int totalHits = 0;
        for (int i = 0; i < cards.Count; i++) {
            totalHits += cards[i].MarkNumber(number);
        }
        RefreshCardPanels();
        UpdateCalledLabel();
        string col = ColumnName(number);
        statusLabel.Text = "Called " + col + "-" + number.ToString(CultureInfo.InvariantCulture) + " | marked on " + totalHits.ToString(CultureInfo.InvariantCulture) + " card cell(s).";
        CheckForBingo();
    }

    private void UndoLast() {
        if (called.Count == 0) {
            statusLabel.Text = "No called numbers to undo.";
            return;
        }
        int last = -1;
        foreach (int n in called) last = n;
        called.Remove(last);
        ReapplyMarks();
        RefreshCardPanels();
        UpdateCalledLabel();
        UpdateBingoBaseline();
        statusLabel.Text = "Undid " + last.ToString(CultureInfo.InvariantCulture) + ".";
    }

    private void ClearMarks() {
        called.Clear();
        for (int i = 0; i < cards.Count; i++) cards[i].ClearMarks();
        RefreshCardPanels();
        UpdateCalledLabel();
        lastBingoLines = 0;
        lastBingoCards = 0;
        statusLabel.Text = "Cleared all marks (cards kept).";
    }

    private void ReapplyMarks() {
        for (int i = 0; i < cards.Count; i++) cards[i].ClearMarks();
        List<int> nums = new List<int>(called);
        nums.Sort();
        for (int i = 0; i < nums.Count; i++) {
            int n = nums[i];
            for (int c = 0; c < cards.Count; c++) cards[c].MarkNumber(n);
        }
    }

    private void RefreshCardPanels() {
        cardsPanel.SuspendLayout();
        for (int i = 0; i < cardsPanel.Controls.Count; i++) {
            cardsPanel.Controls[i].Invalidate();
        }
        cardsPanel.ResumeLayout();
    }

    private void UpdateCalledLabel() {
        calledLabel.Text = "Called: " + called.Count.ToString(CultureInfo.InvariantCulture);
        List<int> nums = new List<int>(called);
        nums.Sort();
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < nums.Count; i++) {
            int n = nums[i];
            sb.Append(ColumnName(n));
            sb.Append('-');
            sb.Append(n.ToString(CultureInfo.InvariantCulture));
            if (i < nums.Count - 1) sb.Append(", ");
            if ((i + 1) % 6 == 0) sb.AppendLine();
        }
        calledListBox.Text = sb.ToString();
    }

    private static string ColumnName(int n) {
        if (n <= 15) return "B";
        if (n <= 30) return "I";
        if (n <= 45) return "N";
        if (n <= 60) return "G";
        return "O";
    }

    private int CountBingoLines(BingoCard card) {
        int lines = 0;
        for (int r = 0; r < 5; r++) {
            bool ok = true;
            for (int c = 0; c < 5; c++) if (!card.Marked[r, c]) { ok = false; break; }
            if (ok) lines++;
        }
        for (int c = 0; c < 5; c++) {
            bool ok = true;
            for (int r = 0; r < 5; r++) if (!card.Marked[r, c]) { ok = false; break; }
            if (ok) lines++;
        }
        bool d1 = true;
        bool d2 = true;
        for (int i = 0; i < 5; i++) {
            if (!card.Marked[i, i]) d1 = false;
            if (!card.Marked[i, 4 - i]) d2 = false;
        }
        if (d1) lines++;
        if (d2) lines++;
        return lines;
    }

    private void GetBingoTotals(out int totalLines, out int cardsWithBingo) {
        totalLines = 0;
        cardsWithBingo = 0;
        for (int i = 0; i < cards.Count; i++) {
            int lines = CountBingoLines(cards[i]);
            totalLines += lines;
            if (lines > 0) cardsWithBingo++;
        }
    }

    private void UpdateBingoBaseline() {
        int totalLines;
        int cardsWithBingo;
        GetBingoTotals(out totalLines, out cardsWithBingo);
        lastBingoLines = totalLines;
        lastBingoCards = cardsWithBingo;
    }

    private void CheckForBingo() {
        int totalLines;
        int cardsWithBingo;
        GetBingoTotals(out totalLines, out cardsWithBingo);
        if (totalLines > lastBingoLines) {
            int newLines = totalLines - lastBingoLines;
            int newCards = cardsWithBingo - lastBingoCards;
            if (newCards < 0) newCards = 0;
            lastBingoLines = totalLines;
            lastBingoCards = cardsWithBingo;
            statusLabel.Text = "BINGO! " + cardsWithBingo.ToString(CultureInfo.InvariantCulture) + " card(s) have bingo (" + totalLines.ToString(CultureInfo.InvariantCulture) + " line(s) total).";
            string msg = "BINGO!\n\nCards with bingo: " + cardsWithBingo.ToString(CultureInfo.InvariantCulture) +
                "\nTotal bingo lines: " + totalLines.ToString(CultureInfo.InvariantCulture) +
                "\nNew lines this call: " + newLines.ToString(CultureInfo.InvariantCulture);
            if (newCards > 0) msg += "\nNew cards hitting bingo: " + newCards.ToString(CultureInfo.InvariantCulture);
            MessageBox.Show(this, msg, "BINGO!", MessageBoxButtons.OK, MessageBoxIcon.Information);
        } else {
            lastBingoLines = totalLines;
            lastBingoCards = cardsWithBingo;
        }
    }

    private void InitKrillBrand() {
        try {
            byte[] bytes = Convert.FromBase64String(KrillIconBase64);
            using (MemoryStream ms = new MemoryStream(bytes)) {
                using (Image img = Image.FromStream(ms)) {
                    krillIconImg = new Bitmap(img);
                }
            }
            try { this.Icon = Icon.FromHandle(((Bitmap)krillIconImg).GetHicon()); } catch { }
        } catch { krillIconImg = null; }
    }

    private void SpinKrillTick() {
        if (krillIconImg == null || picKrill == null) return;
        krillAngle += 10f;
        if (krillAngle >= 360f) krillAngle -= 360f;
        Bitmap bmp = new Bitmap(krillIconImg.Width, krillIconImg.Height);
        using (Graphics g = Graphics.FromImage(bmp)) {
            g.TranslateTransform((float)bmp.Width / 2f, (float)bmp.Height / 2f);
            g.RotateTransform(krillAngle);
            g.TranslateTransform(-(float)bmp.Width / 2f, -(float)bmp.Height / 2f);
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.DrawImage(krillIconImg, 0, 0, bmp.Width, bmp.Height);
        }
        Image old = picKrill.Image;
        picKrill.Image = bmp;
        if (old != null) old.Dispose();
    }
}







