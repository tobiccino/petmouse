using System.Diagnostics;

namespace PetMouse;

static class Native
{
    [StructLayout(LayoutKind.Sequential)]
    struct RawDevice { public ushort page, usage; public uint flags; public nint target; }
    [StructLayout(LayoutKind.Explicit, Size = 48)]
    struct MousePacket
    {
        [FieldOffset(0)] public uint type;
        [FieldOffset(28)] public ushort flags;
        [FieldOffset(30)] public short delta;
    }
    [DllImport("user32")] static extern bool RegisterRawInputDevices(ref RawDevice device, uint count, uint size);
    [DllImport("user32")] static extern uint GetRawInputData(nint raw, uint command, out MousePacket data, ref uint size, uint header);
    [DllImport("user32")] public static extern bool RegisterHotKey(nint hwnd, int id, uint mods, uint key);
    [DllImport("user32")] public static extern bool UnregisterHotKey(nint hwnd, int id);
    [DllImport("user32")] public static extern bool SetWindowDisplayAffinity(nint hwnd, uint mode);
    [DllImport("user32")] public static extern bool SetWindowPos(nint hwnd, nint after, int x, int y, int w, int h, uint flags);
    [DllImport("user32")] public static extern bool GetCursorPos(out Point p);
    [DllImport("user32")] public static extern nint MonitorFromPoint(Point p, uint flags);
    [DllImport("shcore")] static extern int GetDpiForMonitor(nint monitor, int type, out uint x, out uint y);
    [DllImport("user32")] public static extern nint GetForegroundWindow();
    [DllImport("winmm")] public static extern uint timeBeginPeriod(uint ms);
    [DllImport("winmm")] public static extern uint timeEndPeriod(uint ms);
    public static double Dpi(nint monitor) => GetDpiForMonitor(monitor, 0, out uint x, out _) == 0 ? x / 96d : 1;
    public static void Subscribe(nint target)
    {
        var device = new RawDevice { page = 1, usage = 2, flags = 0x100, target = target };
        RegisterRawInputDevices(ref device, 1, (uint)Marshal.SizeOf<RawDevice>());
    }
    // Only button and wheel transitions. Never block other applications' input.
    public static (int press, int x, int y) Input(nint raw)
    {
        uint size = 48;
        if (GetRawInputData(raw, 0x10000003, out var data, ref size, 24) != 48 || data.type != 0) return default;
        int f = data.flags;
        return ((f & 16) != 0 ? 4 : (f & 4) != 0 ? 2 : f & 1, (f & 0x800) != 0 ? data.delta : 0, (f & 0x400) != 0 ? -data.delta : 0);
    }
    public static readonly string[] Hotkeys = ["Alt + Shift + P", "Alt + Shift + C", "Ctrl + Alt + P", "Tắt"];
    public static bool Bind(nint hwnd, int index)
    {
        UnregisterHotKey(hwnd, 1);
        return index == 3 || RegisterHotKey(hwnd, 1, index == 2 ? 0x4003u : 0x4005u, index == 1 ? 67u : 80u);
    }
}

// Click-through, per-pixel premultiplied overlay. Positions are physical
// pixels even on secondary monitors with a negative desktop origin.
sealed class Layer : Form
{
    protected override CreateParams CreateParams
    {
        get { var p = base.CreateParams; p.ExStyle |= 0x80000 | 0x20 | 0x08000000 | 0x80 | 8; return p; }
    }
    protected override bool ShowWithoutActivation => true;
    [DllImport("user32")] static extern bool UpdateLayeredWindow(nint window, nint dest, ref Point at, ref Size size, nint src, ref Point zero, uint key, ref uint blend, uint flags);
    [DllImport("gdi32")] static extern nint CreateCompatibleDC(nint hdc);
    [DllImport("gdi32")] static extern nint SelectObject(nint hdc, nint obj);
    [DllImport("gdi32")] static extern bool DeleteObject(nint obj);
    [DllImport("gdi32")] static extern bool DeleteDC(nint dc);
    [DllImport("gdi32")] static extern nint CreateDIBSection(nint dc, int[] info, uint usage, out nint pixels, nint section, uint offset);
    readonly nint dc = CreateCompatibleDC(0);
    nint dib, old;
    Bitmap? image;
    bool? capture;
    public Layer()
    {
        FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual; TopMost = true; AutoScaleMode = AutoScaleMode.None;
    }
    void Free()
    {
        image?.Dispose(); image = null;
        if (dib != 0) { SelectObject(dc, old); DeleteObject(dib); dib = 0; }
    }
    public bool Render(Point at, Size pixels, bool share, Action<Graphics> paint, byte alpha = 255)
    {
        if (image == null || image.Size != pixels)
        {
            Free();
            int w = pixels.Width, h = pixels.Height;
            dib = CreateDIBSection(dc, [40, w, -h, 0x200001, 0, 0, 0, 0, 0, 0, 0], 0, out nint bits, 0, 0);
            if (dib == 0) return false;
            old = SelectObject(dc, dib);
            image = new Bitmap(w, h, 4 * w, PixelFormat.Format32bppPArgb, bits);
        }
        using (var g = Graphics.FromImage(image))
        {
            g.Clear(Color.Transparent); g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
            paint(g);
        }
        var zero = Point.Empty;
        uint blend = 0x01000000u | ((uint)alpha << 16);
        if (!UpdateLayeredWindow(Handle, 0, ref at, ref pixels, dc, ref zero, 0, ref blend, 2)) return false;
        if (!Visible) { Show(); capture = null; }
        if (capture != share) { Native.SetWindowDisplayAffinity(Handle, share ? 0u : 0x11u); capture = share; }
        return Visible;
    }
    public void Front() => Native.SetWindowPos(Handle, -1, 0, 0, 0, 0, 0x13);
    protected override void Dispose(bool disposing)
    {
        if (disposing && dc != 0 && !IsDisposed) { Free(); DeleteDC(dc); }
        base.Dispose(disposing);
    }
}

sealed class DesktopPointer : IDisposable
{
    // Magnification API avoids writing a cursor scheme or modifying any cursor files.
    [DllImport("Magnification")] static extern bool MagInitialize();
    [DllImport("Magnification")] static extern bool MagUninitialize();
    [DllImport("Magnification")] static extern bool MagShowSystemCursor(bool show);
    [StructLayout(LayoutKind.Sequential)] struct Info { public int size, flags; public nint handle; public Point position; }
    [DllImport("user32")] static extern bool GetCursorInfo(ref Info info);
    [DllImport("user32")] static extern nint LoadCursorW(nint instance, nint id);
    [DllImport("user32")] static extern bool DrawIconEx(nint dc, int x, int y, nint icon,
        int width, int height, uint step, nint brush, uint flags);
    readonly nint text = LoadCursorW(0, 32513);
    nint lastCursor;
    bool isText;
    byte[]? beamPixels;

    // Some editors use a private copy of IDC_IBEAM instead of its shared handle.
    // Only render a cursor when its handle changes. No screen pixels are read.
    static byte[]? CursorPixels(nint handle)
    {
        const int side = 24;
        using var bitmap = new Bitmap(side, side, PixelFormat.Format32bppRgb);
        using (var graphics = Graphics.FromImage(bitmap))
        {
            graphics.Clear(Color.LightGray);
            var dc = graphics.GetHdc();
            try
            {
                if (!DrawIconEx(dc, 0, 0, handle, side, side, 0, 0, 3)) return null;
            }
            finally { graphics.ReleaseHdc(dc); }
        }
        var pixels = new byte[side * side * 4];
        var data = bitmap.LockBits(new Rectangle(0, 0, side, side), ImageLockMode.ReadOnly, bitmap.PixelFormat);
        try { Marshal.Copy(data.Scan0, pixels, 0, pixels.Length); }
        finally { bitmap.UnlockBits(data); }
        return pixels;
    }

    bool IsTextCursor(nint handle)
    {
        if (handle == 0 || text == 0) return false;
        if (handle == lastCursor) return isText;
        lastCursor = handle;
        if (handle == text) return isText = true;
        beamPixels ??= CursorPixels(text);
        return isText = beamPixels != null && CursorPixels(handle) is { } pixels
            && pixels.AsSpan().SequenceEqual(beamPixels);
    }
    readonly Layer layer = new();
    readonly bool ready = MagInitialize();
    bool hidden;
    Process? guardian;
    EventWaitHandle? active, acknowledged;
    Point? lastPoint;
    (Marker, int, int, bool, bool, double) appearance;
    static string EventName(int id) => @"Local\PetMouse.Cursor." + id;
    // A second copy waits for this process, without any hooks. If the parent
    // crashes while the cursor is hidden, restore visibility once.
    public static void Watch(int id)
    {
        try
        {
            using var parent = Process.GetProcessById(id);
            using var signal = EventWaitHandle.OpenExisting(EventName(id));
            using var ack = EventWaitHandle.OpenExisting(EventName(id) + ".Ready");
            ack.Set(); parent.WaitForExit();
            if (signal.WaitOne(0) && MagInitialize()) { MagShowSystemCursor(true); MagUninitialize(); }
        }
        catch (ArgumentException) { }
        catch (WaitHandleCannotBeOpenedException) { }
    }
    bool Protect()
    {
        if (guardian is { HasExited: false }) return acknowledged!.WaitOne(0);
        try
        {
            active ??= new EventWaitHandle(false, EventResetMode.ManualReset, EventName(Environment.ProcessId));
            acknowledged ??= new EventWaitHandle(false, EventResetMode.ManualReset, EventName(Environment.ProcessId) + ".Ready");
            acknowledged.Reset(); guardian?.Dispose();
            guardian = Process.Start(new ProcessStartInfo(Environment.ProcessPath!, "--watch " + Environment.ProcessId) { UseShellExecute = false });
            return false;
        }
        catch (System.ComponentModel.Win32Exception) { return false; }
    }
    public void Restore()
    {
        if (hidden && MagShowSystemCursor(true)) { hidden = false; active?.Reset(); }
        lastPoint = null;
        if (layer.Visible) layer.Hide();
    }
    public void Follow(Point pos, double scale, bool down, Settings s)
    {
        var info = new Info { size = Marshal.SizeOf<Info>() };
        if (!ready || s.Pointer == Marker.Native || !GetCursorInfo(ref info) || (!s.OverText && IsTextCursor(info.handle))
          || (info.flags & 2) != 0) { Restore(); return; }
        if (!Protect()) { Restore(); return; }
        var key = (s.Pointer, s.Diameter, s.Color, s.Capture, down, scale);
        if (hidden && lastPoint == pos && appearance == key && layer.Visible) return;
        lastPoint = pos; appearance = key;
        int r = (int)Ceiling(24 * scale);
        bool drawn = layer.Render(new(pos.X - r, pos.Y - r), new(2 * r, 2 * r), s.Capture, g =>
        {
            g.TranslateTransform(r, r); g.ScaleTransform((float)scale, (float)scale);
            Draw(g, s.Pointer, s.Diameter, s.Color, down);
        });
        if (!drawn) { Restore(); return; }
        if (!hidden)
        {
            active!.Set(); hidden = MagShowSystemCursor(false); if (!hidden) active.Reset();
        }
        if (!hidden) layer.Hide();
    }
    public void Front() { if (layer.Visible) layer.Front(); }
    public void Dispose() { Restore(); layer.Dispose(); active?.Dispose(); acknowledged?.Dispose(); guardian?.Dispose(); if (ready) MagUninitialize(); }
    public static void Draw(Graphics g, Marker kind, double size, int color, bool down)
    {
        using var path = new GraphicsPath(FillMode.Winding);
        double r = size / 2;
        void Pad(double x, double y, double w, double h) => path.AddEllipse((float)((x - w / 2) * r), (float)((y - h / 2) * r), (float)(w * r), (float)(h * r));
        if (kind == Marker.Paw)
        {
            Pad(0, .18, 1.32, 1.18);
            foreach (double side in new[] { -1, 1 }) { Pad(.45 * side, .52, .72, .72); Pad(.89 * side, -.23, .51, .66); Pad(.34 * side, -.77, .54, .74); }
        }
        else Pad(0, 0, 2, 2);
        using var pen = new Pen(Color.White, 4);
        g.DrawPath(pen, path); g.FillPath(Brushes.White, path);
        using var brush = new SolidBrush(RGB(color));
        var state = g.Save(); if (down) g.ScaleTransform(.75f, .75f);
        g.FillPath(brush, path); g.Restore(state);
    }
}
