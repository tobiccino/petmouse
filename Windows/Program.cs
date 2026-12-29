global using M = PetMouse.Move;
using System.Diagnostics;
namespace PetMouse;

static class Program
{
    [STAThread]
    static void Main(string[] args)
    {
        if (args is ["--watch", var value] && int.TryParse(value, out int pid)) { DesktopPointer.Watch(pid); return; }
        using var mutex = new Mutex(true, @"Local\PetMouse.App", out bool first);
        if (!first) { MessageBox.Show("PetMouse đang chạy. Mở lại từ biểu tượng bên cạnh đồng hồ.", "PetMouse"); return; }
        ApplicationConfiguration.Initialize();
        Application.SetUnhandledExceptionMode(UnhandledExceptionMode.ThrowException);
        using var form = new MainWindow();
        try { form.Start(args.Contains("--tray")); Application.Run(); }
        finally { form.Stop(); }
    }
}

partial class MainWindow : Form
{
    readonly Settings settings = Settings.Load();
    readonly Layer sprite = new(), gauge = new();
    readonly DesktopPointer pointer = new();
    readonly NotifyIcon tray = new();
    readonly ContextMenuStrip menu = new();
    readonly Volume volume = new();
    readonly Audio audio = new();
    readonly Stopwatch clock = Stopwatch.StartNew();
    double Now => clock.Elapsed.TotalSeconds;
    Motion? motion;
    nint monitor;
    double scale = 1, last, lastFrame, lastFront, lastUI;
    Bounds bounds;
    int pending, buttons;
    Vec pressedAt;
    double wheel;
    bool paused, exiting, bound, ready, dirty, active, dialog;
    bool? previousFront;
    int queued;
    System.Threading.Timer? timer;
    enum Page { Home, Pets, Play, Frames, Actual }
    Page page;
    int drawer, options;
    Pet PetNow => settings.Pet;
    Move current, selected = M.walk;
    public MainWindow()
    {
        Text = "PetMouse";
        DoubleBuffered = true;
        AutoScaleMode = AutoScaleMode.None;
        Icon = System.Drawing.Icon.ExtractAssociatedIcon(Environment.ProcessPath!);
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = RGB(0xedeceb);
        KeyPreview = true; AllowDrop = true;
        tray.Icon = Icon; tray.Text = Text; tray.ContextMenuStrip = menu;
        tray.DoubleClick += (_, _) => Open();
        tray.MouseClick += (_, e) => { if (e.Button == MouseButtons.Left) Open(); };
        menu.Opening += (_, _) => UpdateMenu();
        FormClosing += (_, e) => { if (!exiting && e.CloseReason == CloseReason.UserClosing) { e.Cancel = true; Hide(); } else Application.ExitThread(); };
        DragEnter += (_, e) => { if (e.Data?.GetData(DataFormats.FileDrop) is string[] files && files.Any(IsPreset)) e.Effect = DragDropEffects.Copy; };
        DragDrop += (_, e) => { if (e.Data?.GetData(DataFormats.FileDrop) is string[] files) foreach (var file in files.Where(IsPreset)) Import(file); };
    }
    public void Start(bool background)
    {
        var handle = Handle;
        double dpi = DeviceDpi / 96d;
        var work = Screen.FromHandle(handle).WorkingArea;
        MinimumSize = new((int)(Min(920 * dpi, work.Width)), (int)(Min(550 * dpi, work.Height)));
        ClientSize = new((int)(1100 * dpi), (int)(740 * dpi));
        Size = new(Min(Width, work.Width), Min(Height, work.Height)); CenterToScreen();
        tray.Visible = true;
        Native.Subscribe(handle); bound = Native.Bind(handle, settings.Shortcut);
        drawerFamily = (int)PetNow.family; if (!background) Show();
        Native.timeBeginPeriod(1);
        ready = true;
        timer = new System.Threading.Timer(_ =>
        {
            if (Interlocked.Exchange(ref queued, 1) != 0) return;
            try { BeginInvoke((Action)(() => { Interlocked.Exchange(ref queued, 0); if (ready) Frame(); })); }
            catch (InvalidOperationException) { }
        }, null, 0, 8);
    }
    public void Stop()
    {
        ready = false; timer?.Dispose(); Native.timeEndPeriod(1);
        pointer.Dispose(); sprite.Dispose(); gauge.Dispose(); audio.Dispose();
        if (IsHandleCreated) Native.UnregisterHotKey(Handle, 1); tray.Visible = false; tray.Dispose(); menu.Dispose();
        if (dirty) settings.Save();
    }
    void Open() { if (!Visible) Show(); WindowState = FormWindowState.Normal; Activate(); Invalidate(); }
    void Quit() { exiting = true; Application.ExitThread(); }
    void Pause() { paused = !paused; if (paused) HidePet(); Invalidate(); }
    void Change() { dirty = true; saveAt = Now + .35; Invalidate(); }
    double saveAt;
    void Choose(Pet pet) { settings.Pet = pet; drawerFamily = (int)pet.family; petPage = Array.IndexOf(AllPets.Where(p => p.family == pet.family).ToArray(), pet) / 3; Change(); }
    void UpdateMenu()
    {
        foreach (var item in menu.Items.Cast<ToolStripItem>().ToArray()) item.Dispose();
        menu.Items.Clear();
        void Add(string name, Action action, bool? check = null)
        {
            var i = new ToolStripMenuItem(name, null, (_, _) => { action(); Invalidate(); }); if (check.HasValue) i.Checked = check.Value; menu.Items.Add(i);
        }
        Add("Mở PetMouse", Open); Add(paused ? "Tiếp tục" : "Tạm dừng", Pause);
        var pets = new ToolStripMenuItem("Thú cưng · " + PetNow.profile.name);
        foreach (var p in AllPets) pets.DropDownItems.Add(new ToolStripMenuItem(p.profile.name, null, (_, _) => Choose(p)) { Checked = p == PetNow });
        menu.Items.Add(pets);
        Add("Âm thanh", ToggleSound, settings.Sound);
        Add("Theo chuột ngoài sân chơi", () => { settings.Desktop = !settings.Desktop; Change(); }, settings.Desktop);
        Add("Dùng con trỏ PetMouse", () => { settings.Pointer = settings.Pointer == Marker.Native ? Marker.Dot : Marker.Native; Change(); }, settings.Pointer != Marker.Native);
        menu.Items.Add(new ToolStripSeparator()); Add("Thoát PetMouse", Quit);
    }
    void ToggleSound() { settings.Sound = !settings.Sound; if (!settings.Sound) audio.Stop(); Change(); }
    protected override void WndProc(ref Message m)
    {
        if (ready && m.Msg == 0x7e) monitor = 0;
        if (ready && m.Msg == 0x312 && m.WParam == 1) Pause();
        if (ready && active && m.Msg == 0xff)
        {
            var e = Native.Input(m.LParam);
            if (e.press != 0) pending = e.press;
            if (e.x != 0 || e.y != 0) wheel = e.y != 0 ? e.y : e.x;
        }
        base.WndProc(ref m);
    }
    void HidePet()
    {
        pointer.Restore();
        if (sprite.Visible) sprite.Hide(); if (gauge.Visible) gauge.Hide();
        if (active) { volume.Hide(); audio.Stop(); }
        motion = null; active = false; pending = buttons = 0; wheel = 0; previousFront = null;
    }
    void Call(bool demo)
    {
        if (motion != null && !motion.move.walking && motion.move != M.idle) motion.play(M.idle);
        if (settings.Sound) audio.Call(PetNow, settings.Level * (demo || volume.Level == 0 ? volume.Level : 1), Now);
    }
    void Preview(Move action)
    {
        selected = action; frame = 0;
        if (page != Page.Play || settings.Off(action)) return;
        if (paused) Pause();
        pending = 0;
        if (action == M.call) { volume.Preview(Now); Call(true); return; }
        volume.Hide();
        var next = action == M.walk ? M.run : action;
        if (action == M.load && (motion?.move == M.load || loadingAtClick)) next = M.idle;
        loadingAtClick = false; motion?.play(next, next != M.idle);
    }
    void Demo(double level, bool dragging)
    {
        pending = 0;
        volume.Demo = Clamp(level, 0, 1); volume.Set(Now, volume.Demo, false, dragging); Call(true); Invalidate();
    }
    void Frame()
    {
        double now = Now, dt = Clamp(now - last, .001, .08); last = now;
        if (dirty && now > saveAt) { dirty = false; settings.Save(); }
        if (Visible && WindowState != FormWindowState.Minimized && now - lastUI > 1d / 40)
        {
            lastUI = now; AnimateUI(dt);
        }
        if (!Native.GetCursorPos(out Point pos)) { HidePet(); return; }
        bool inside = Visible && WindowState != FormWindowState.Minimized && Native.GetForegroundWindow() == Handle && RectangleToScreen(ClientRectangle).Contains(pos);
        if (dialog || paused || (inside ? page != Page.Play : !settings.Desktop)) { HidePet(); return; }
        active = true;
        nint screen = Native.MonitorFromPoint(pos, 2);
        if (monitor != screen || motion == null)
        {
            monitor = screen; scale = Native.Dpi(screen);
            var area = Screen.FromPoint(pos).Bounds;
            bounds = new(area.Left / scale, area.Top / scale, area.Right / scale, area.Bottom / scale);
            motion = new Motion(new Vec(pos.X / scale, pos.Y / scale));
        }
        Vec pt = new(pos.X / scale, pos.Y / scale);
        var mouse = Control.MouseButtons;
        int down = ((mouse & MouseButtons.Left) != 0 ? 1 : 0) | ((mouse & MouseButtons.Right) != 0 ? 2 : 0) | ((mouse & MouseButtons.Middle) != 0 ? 4 : 0);
        if ((down & 1) != 0 && (buttons & 1) == 0) pressedAt = pt;
        buttons = down;
        pointer.Follow(pos, scale, down != 0, settings);
        if (wheel != 0 && !settings.Off(M.roll) && (down & 3) == 0) motion.scroll(0, wheel);
        wheel = 0;
        bool shown = volume.Visible(now);
        var change = audio.Change(now);
        if (settings.Off(M.call)) { volume.Hide(); }
        else if (change != null) { volume.Set(now, change.Value, !inside); Call(false); }
        else if (volume.Tick(now)) Call(true);
        var voice = volume.Reaction(now);
        if (volume.Visible(now) && volume.Desktop)
        {
            var fade = volume.Fade(now);
            gauge.Render(new((int)((bounds.minX + 28 - 16 * (1 - fade)) * scale), (int)(((bounds.minY + bounds.maxY) / 2 - 115) * scale)),
            new((int)Ceiling(40 * scale), (int)Ceiling(230 * scale)), settings.Capture, g => { g.ScaleTransform((float)scale, (float)scale); DrawGauge(g, 0, 0, volume.Level); }, (byte)(fade * 255));
        }
        else if (gauge.Visible) gauge.Hide();
        if (Visible && page == Page.Play && (shown || volume.Visible(now) || gaugeShown) && now - lastGauge > 1d / 60) { Invalidate(); lastGauge = now; }
        gaugeShown = volume.Visible(now);
        bool drag = inside ? movingObject : (pt - pressedAt).length > 5;
        motion.update(dt, pt, volume.Held ? 0 : down, bounds, settings.Size, PetNow, volume.Held ? 0 : pending, drag, voice != null, settings);
        pending = 0;
        var action = voice == null ? motion.move : M.call;
        if (current != action) { current = action; if (Visible && page == Page.Play) Invalidate(); }
        if (now - lastFront > .25 || previousFront != settings.Above)
        {
            previousFront = settings.Above; lastFront = now;
            if (!settings.Above) pointer.Front(); sprite.Front(); if (settings.Above) pointer.Front();
        }
        if (now - lastFrame < 1d / 30 && !motion.moving && voice == null && (motion.move is M.sleep or M.idle or M.sit) && sprite.Visible) return;
        lastFrame = now;
        double size = settings.Size * scale;
        int w = (int)Ceiling(size * 1.4), h = voice == null ? w : (int)Ceiling(size * 1.76);
        double x = motion.position.x * scale, y = motion.position.y * scale;
        Point origin = new((int)Round(x - w / 2d), (int)Round(y - h / 2d));
        bool first = !sprite.Visible;
        sprite.Render(origin, new(w, h), settings.Capture, g =>
        {
            var a = new Art(g, PetNow, settings.Style(PetNow)) { voice = voice };
            a.draw(new(x - origin.X, y - origin.Y), size, motion.displayMove, motion.phase, motion.travelDirection, roll: motion.rollPose, stepAmount: motion.stepAmount);
        });
        if (first && settings.Above) pointer.Front();
    }
    double lastGauge;
    bool gaugeShown, loadingAtClick, movingObject;
}
