// Dur-Moll-Trainer - eigenes Windows-Fenster fuer die App (WebView2).
// Wird beim Installieren auf dem PC aus diesem Quellcode gebaut.
using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

[assembly: System.Reflection.AssemblyTitle("Dur-Moll-Trainer")]
[assembly: System.Reflection.AssemblyProduct("Dur-Moll-Trainer")]

class App : Form
{
    const string Title = "Dur-Moll-Trainer";
    const string Url = "https://loaxleo.github.io/Dur-Moll-Trainer/";
    static readonly string Data = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), Title);
    static readonly string State = Path.Combine(Data, "fenster.txt");

    [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr value);
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] static extern uint GetDpiForWindow(IntPtr h);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int attr, ref int value, int size);

    readonly WebView2 web = new WebView2();
    bool dark;

    [STAThread]
    static void Main()
    {
        bool first;
        using (new Mutex(true, "loaleo-dur-moll-trainer", out first))
        {
            if (!first) { ShowRunning(); return; }
            try { SetProcessDpiAwarenessContext(new IntPtr(-4)); } catch (EntryPointNotFoundException) { }
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Directory.CreateDirectory(Data);
            Application.Run(new App());
        }
    }

    static void ShowRunning()
    {
        foreach (Process p in Process.GetProcessesByName(Process.GetCurrentProcess().ProcessName))
        {
            if (p.MainWindowHandle == IntPtr.Zero) continue;
            if (IsIconic(p.MainWindowHandle)) ShowWindow(p.MainWindowHandle, 9);
            SetForegroundWindow(p.MainWindowHandle);
        }
    }

    App()
    {
        Text = Title;
        float scale;
        using (Graphics g = Graphics.FromHwnd(IntPtr.Zero)) scale = g.DpiX / 96f;
        SharpIcon(scale);
        Rectangle area = Screen.PrimaryScreen.WorkingArea;
        Size = new Size(Math.Min((int)(460 * scale), area.Width), Math.Min((int)(760 * scale), area.Height));
        MinimumSize = new Size((int)(380 * scale), (int)(480 * scale));
        StartPosition = FormStartPosition.CenterScreen;
        LoadState();
        BackColor = dark ? Color.FromArgb(0x26, 0x27, 0x2A) : Color.FromArgb(0xF1, 0xF1, 0xEE);
        web.DefaultBackgroundColor = BackColor;
        web.Dock = DockStyle.Fill;
        Controls.Add(web);
        Load += delegate { TitleBar(); Start(); };
        FormClosing += delegate { SaveState(); };
    }

    // Symbol genau in der Groesse der Taskleiste (24 x Skalierung), sonst rechnet Windows es um und es wird unscharf
    void SharpIcon(float scale)
    {
        int n = (int)Math.Round(24 * scale);
        try { Icon = new Icon(Path.Combine(Application.StartupPath, "trainer.ico"), n, n); }
        catch (Exception) { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); }
    }

    protected override void WndProc(ref Message m)
    {
        base.WndProc(ref m);
        if (m.Msg == 0x02E0) SharpIcon(GetDpiForWindow(Handle) / 96f);   // WM_DPICHANGED
    }

    async void Start()
    {
        try
        {
            CoreWebView2Environment env = await CoreWebView2Environment.CreateAsync(null, Path.Combine(Data, "WebView2"));
            await web.EnsureCoreWebView2Async(env);
        }
        catch (Exception)
        {
            // Windows ohne WebView2: im Browser oeffnen
            Process.Start(Url);
            Close();
            return;
        }
        web.CoreWebView2.Settings.AreDefaultContextMenusEnabled = false;
        web.CoreWebView2.Settings.IsStatusBarEnabled = false;
        web.CoreWebView2.WebMessageReceived += delegate(object s, CoreWebView2WebMessageReceivedEventArgs e)
        {
            if (!e.Source.StartsWith(Url, StringComparison.OrdinalIgnoreCase)) return;
            dark = e.WebMessageAsJson == "\"dark\"";
            TitleBar();
        };
        web.CoreWebView2.NewWindowRequested += delegate(object s, CoreWebView2NewWindowRequestedEventArgs e) { e.Handled = true; };
        web.CoreWebView2.Navigate(Url);
        web.Focus();
    }

    // Titelleiste in der Farbe der App (Farbe ab Windows 11)
    void TitleBar()
    {
        int on = dark ? 1 : 0, color = dark ? 0x2A2726 : 0xEEF1F1;
        try
        {
            DwmSetWindowAttribute(Handle, 20, ref on, 4);
            DwmSetWindowAttribute(Handle, 35, ref color, 4);
        }
        catch (DllNotFoundException) { }
    }

    void LoadState()
    {
        try
        {
            string[] v = File.ReadAllText(State).Split(' ');
            dark = v[4] == "dark";
            Rectangle r = new Rectangle(int.Parse(v[0]), int.Parse(v[1]), int.Parse(v[2]), int.Parse(v[3]));
            foreach (Screen s in Screen.AllScreens)
            {
                Rectangle seen = Rectangle.Intersect(s.WorkingArea, r);
                if (seen.Width < 100 || seen.Height < 100) continue;
                StartPosition = FormStartPosition.Manual;
                Bounds = r;
                if (v[5] == "max") WindowState = FormWindowState.Maximized;
                return;
            }
        }
        catch (Exception) { }   // erster Start
    }

    void SaveState()
    {
        Rectangle r = WindowState == FormWindowState.Normal ? Bounds : RestoreBounds;
        try { File.WriteAllText(State, string.Join(" ", r.X, r.Y, r.Width, r.Height, dark ? "dark" : "light", WindowState == FormWindowState.Maximized ? "max" : "normal")); }
        catch (Exception) { }
    }
}
