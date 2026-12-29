using System.Diagnostics;
using System.Text.Json;
namespace PetMouse;

record CursorConfig(string kind, int color, int diameter, bool inFront, bool overText, bool capture);
record Command(bool active, CursorConfig marker);
sealed class Input : Form
{
    [STAThread]
    static void Main(string[] args)
    {
        if (args is ["--watch", var pid] && int.TryParse(pid, out int id)) { DesktopPointer.Watch(id); return; }
        ApplicationConfiguration.Initialize();
        using var input = new Input();
        try { input.Start(); Application.Run(); }
        finally { input.Stop(); }
    }
    readonly DesktopPointer pointer = new();
    readonly Audio audio = new();
    readonly Settings settings = new();
    readonly Stopwatch clock = Stopwatch.StartNew();
    readonly System.Windows.Forms.Timer timer = new();
    bool active, ready;
    int press, wheel, lastButtons;
    Point? last;
    Point origin;
    nint screen;
    double scale = 1, awakeUntil, lastFrame, lastFront;
    void Start()
    {
        Native.Subscribe(Handle);
        timer.Interval = 60; timer.Tick += (_, _) => Sample();
        ready = true; timer.Start(); Sample();
        Task.Run(() =>
        {
            try
            {
                while (Console.ReadLine() is string line)
                {
                    var command = JsonSerializer.Deserialize<Command>(line);
                    if (command != null) BeginInvoke((Action)(() => Configure(command)));
                }
            }
            finally { BeginInvoke((Action)Application.ExitThread); }
        });
    }
    void Stop() { ready = false; timer.Dispose(); pointer.Dispose(); audio.Dispose(); }
    void Configure(Command command)
    {
        active = command.active;
        var m = command.marker;
        settings.Pointer = m.kind switch { "Dấu chân" => Marker.Paw, "Chấm tròn" => Marker.Dot, _ => Marker.Native };
        settings.Color = m.color; settings.Diameter = m.diameter; settings.Capture = m.capture;
        settings.OverText = m.overText; settings.Above = m.inFront;
        last = null; Sample();
    }
    protected override void WndProc(ref Message m)
    {
        if (ready && m.Msg == 0xff)
        {
            var e = Native.Input(m.LParam);
            press |= e.press; wheel += e.y != 0 ? e.y : e.x;
            if (press != 0 || wheel != 0 || clock.Elapsed.TotalSeconds - lastFrame > .007) Sample();
        }
        base.WndProc(ref m);
    }
    void Sample()
    {
        if (!Native.GetCursorPos(out var pos)) { pointer.Restore(); return; }
        double now = clock.Elapsed.TotalSeconds; lastFrame = now;
        nint next = Native.MonitorFromPoint(pos, 2);
        if (next != screen) { screen = next; scale = Native.Dpi(screen); }
        var mouse = Control.MouseButtons;
        int buttons = ((mouse & MouseButtons.Left) != 0 ? 1 : 0) | ((mouse & MouseButtons.Right) != 0 ? 2 : 0) | ((mouse & MouseButtons.Middle) != 0 ? 4 : 0);
        if ((buttons & 1) != 0 && (lastButtons & 1) == 0) origin = pos;
        if (active)
        {
            pointer.Follow(pos, scale, buttons != 0, settings);
            if (settings.Above && now - lastFront > .25) { pointer.Front(); lastFront = now; }
        }
        else pointer.Restore();
        var level = audio.Change(now);
        if (pos != last || buttons != lastButtons || level != null || wheel != 0 || press != 0)
        {
            bool drag = (buttons & 1) != 0 && double.Hypot(pos.X - origin.X, pos.Y - origin.Y) > 5 * scale;
            Console.WriteLine(JsonSerializer.Serialize(new object[] { pos.X, pos.Y, buttons, press, wheel, drag, level ?? -1 }));
            press = wheel = 0; last = pos; lastButtons = buttons; awakeUntil = now + .25;
        }
        timer.Interval = now < awakeUntil ? 12 : 72;
    }
}
