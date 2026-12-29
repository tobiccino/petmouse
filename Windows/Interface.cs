namespace PetMouse;

partial class MainWindow
{
    const int Ink = 0x30292a, Muted = 0x655f60, Honey = 0xefb738, Paper = 0xedeceb, Card = 0xfafafa, Soft = 0xf0f0ef, White = 0xffffff;
    const float W = 1100, H = 740;
    Graphics g = null!;
    record Hit(RectangleF Area, Action Click, Action<float, float>? Drag = null);
    readonly List<Hit> hits = [];
    Hit? pressed;
    float mx = -1, my = -1, zoom = 1, ox, oy;
    int frame, filter = -1, drawerFamily, petPage;
    double started = -100;
    M demo = M.sit;
    bool playing = true;
    static string[] tabs = ["Tổng quan", "Thú cưng", "Sân chơi", "Khung hình", "Tỉ lệ 1:1"];
    static string[] examples = ["Di chuyển", "Nhấp chuột", "Cuộn", "Lắc chuột", "Nghỉ ngơi", "Âm lượng"];
    static M[] moves = [M.walk, M.left, M.roll, M.dizzy, M.sleep, M.call];
    static GraphicsPath Rounded(float x, float y, float w, float h, float radius)
    {
        var path = new GraphicsPath();
        var d = Min(Min(w, h), 2 * radius);
        if (d <= 0) { path.AddRectangle(new RectangleF(x, y, w, h)); return path; }
        path.AddArc(x, y, d, d, 180, 90); path.AddArc(x + w - d, y, d, d, 270, 90);
        path.AddArc(x + w - d, y + h - d, d, d, 0, 90); path.AddArc(x, y + h - d, d, d, 90, 90);
        path.CloseFigure(); return path;
    }
    void Box(float x, float y, float w, float h, int color, float radius = 16, int? border = null)
    {
        using var path = Rounded(x, y, w, h, radius);
        using var b = new SolidBrush(RGB(color)); g.FillPath(b, path);
        if (border != null) { using var pen = new Pen(RGB(border.Value), 2); g.DrawPath(pen, path); }
    }
    void Circle(float x, float y, float r, int color) { using var b = new SolidBrush(RGB(color)); g.FillEllipse(b, x - r, y - r, 2 * r, 2 * r); }
    void Txt(string text, float x, float y, float w, float h, float size = 14, bool bold = false, int color = Ink, bool left = false, string family = "Segoe UI")
    {
        using var font = new Font(family, size, bold ? FontStyle.Bold : FontStyle.Regular, GraphicsUnit.Pixel);
        using var brush = new SolidBrush(RGB(color));
        using var sf = new StringFormat { Alignment = left ? StringAlignment.Near : StringAlignment.Center, LineAlignment = StringAlignment.Center, Trimming = StringTrimming.EllipsisCharacter };
        g.DrawString(text, font, brush, new RectangleF(x, y, w, h), sf);
    }
    void Glyph(int code, float x, float y, float w, float h, float size = 18) => Txt(char.ConvertFromUtf32(code), x, y, w, h, size, family: "Segoe MDL2 Assets");
    bool Hover(float x, float y, float w, float h) => mx >= x && mx < x + w && my >= y && my < y + h;
    void Area(float x, float y, float w, float h, Action action, Action<float, float>? drag = null) => hits.Add(new(new(x, y, w, h), action, drag));
    void Btn(string label, float x, float y, float w, float h, Action click, int? bg = null, bool bold = false, float size = 13)
    {
        if (Hover(x, y, w, h) || bg != null) Box(x, y, w, h, Hover(x, y, w, h) ? (bg == Honey ? 0xffcf60 : White) : bg!.Value, h / 2);
        Txt(label, x, y, w, h, size, bold); Area(x, y, w, h, click);
    }
    void Switch(string title, float x, float y, float w, bool on, Action click, float h = 36)
    {
        Txt(title, x, y, w - 49, h, 14, true, left: true);
        var cy = y + h / 2;
        Box(x + w - 41, cy - 12, 41, 24, on ? Honey : 0xd3d2d2, 12);
        var cx = x + w - (on ? 12 : 29);
        Circle(cx, cy, 10, White); Circle(cx, cy, 8, Ink);
        Area(x, y, w, h, () => { click(); Change(); });
    }
    void Slider(float x, float y, float w, double value, double min, double max, Action<double> set)
    {
        float len = (float)((value - min) / (max - min)) * w;
        Box(x, y + 10, w, 4, 0xd2d1d0, 2); if (len > 0) Box(x, y + 10, len, 4, Honey, 2);
        Circle(x + len, y + 12, 9, 0xdbdbdb); Circle(x + len, y + 12, 8, White); Circle(x + len, y + 12, 5, Ink);
        Area(x - 6, y, w + 12, 24, () => { }, (a, b) => { set(min + Clamp((a - x) / w, 0, 1) * (max - min)); Change(); });
    }
    void Picture(Pet p, double x, double y, double size, M m, double phase, bool active = false)
    {
        new Art(g, p, settings.Style(p)).draw(new(x, y), size, m, phase, m.walking ? new(-1, 0) : new(-.5, .25), active);
    }
    void MarkerAt(float x, float y, float scale, Marker kind)
    {
        if (kind == Marker.Native) { Glyph(0xe8b0, x - 20, y - 20, 40, 40, 25); return; }
        var state = g.Save(); g.TranslateTransform(x, y); g.ScaleTransform(scale, scale);
        DesktopPointer.Draw(g, kind, settings.Diameter, settings.Color, false); g.Restore(state);
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        g = e.Graphics; hits.Clear();
        zoom = Min(ClientSize.Width / W, ClientSize.Height / H);
        if (zoom <= 0) return;
        ox = (ClientSize.Width - W * zoom) / 2; oy = (ClientSize.Height - H * zoom) / 2;
        g.Clear(RGB(Paper)); g.TranslateTransform(ox, oy); g.ScaleTransform(zoom, zoom);
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
        Header();
        if (page == Page.Home) HomePage();
        else if (page == Page.Pets) Gallery();
        else { if (page == Page.Play) Playground(); else Inspector(); ActionBar(); }
    }
    void Go(Page next) { if (page == Page.Play && motion?.move == M.load) motion.play(M.idle); page = next; drawer = 0; started = -100; volume.Hide(); loadingAtClick = false; note = false; Invalidate(); }
    void Drawer(int which)
    {
        int d = page == Page.Home && drawer == which ? 0 : which; Go(Page.Home); drawer = d;
        drawerFamily = (int)PetNow.family; petPage = Array.IndexOf(AllPets.Where(p => p.family == PetNow.family).ToArray(), PetNow) / 3;
    }
    void Header()
    {
        new Art(g, Pet.cat, new()).portrait(50, 29, 36);
        Txt("PetMouse", 74, 6, 180, 43, 20, true, left: true);
        for (int i = 0; i < 5; i++) { var p = (Page)i; Btn(tabs[i], 401 + i * 100, 11, 98, 35, () => Go(p), page == p ? White : null, true); }
        Box(914, 17, 1, 21, 0xcccacc, 0);
        Glyph(settings.Sound ? 0xe995 : 0xe74f, 923, 8, 40, 40);
        Area(923, 8, 40, 40, ToggleSound);
        Box(969, 9, 72, 37, White, 18, Honey);
        new Art(g, PetNow, settings.Style(PetNow)).portrait(990, 27, 31);
        Glyph(0xe70d, 1009, 9, 23, 37, 12); Area(969, 9, 72, 37, () => Drawer(1));
        if (drawer == 2) Circle(1066, 27, 19, White);
        Glyph(0xe713, 1046, 7, 40, 40, 20); Area(1046, 7, 40, 40, () => Drawer(2));
    }
    void HomePage()
    {
        float left = drawer == 0 ? 340 : 28, width = drawer == 0 ? 732 : 668, cx = left + width / 2;
        if (drawer == 0)
        {
            Circle(44, 189, 4, paused ? Muted : 0x319961);
            Txt(paused ? "Tạm dừng" : settings.Desktop ? "Đang theo chuột" : "Chỉ trong sân chơi", 55, 174, 255, 30, 14, false, Muted, true);
            Txt(PetNow.profile.name, 36, 213, 291, 56, PetNow.profile.name.Length > 13 ? 27 : 37, true, left: true);
            Txt("Chọn một động tác để xem thử, hoặc vào Sân chơi để tương tác trực tiếp.", 38, 271, 274, 60, 15, false, Muted, true);
            Box(38, 338, 268, 54, Card);
            Switch("Bật PetMouse", 54, 347, 235, !paused, Pause);
            Btn("Tùy chỉnh thú cưng", 38, 409, 268, 47, () => Drawer(1), Honey, true, 16);
            Glyph(0xe790, 52, 408, 38, 48);
            Btn("Cài đặt con trỏ và hành động", 38, 468, 268, 42, () => Drawer(2), null, true);
            Box(38, 634, 268, 1, 0xd0cece, 0);
            Txt("Đóng cửa sổ để chạy nền. Mở lại từ biểu tượng bên cạnh đồng hồ.", 38, 642, 265, 52, 13, false, Muted, true);
            Btn("Thoát PetMouse", 30, 694, 130, 30, Quit, null, true);
        }
        else SidePanel();
        using (var b = new SolidBrush(RGB(Honey))) g.FillEllipse(b, cx - 211, 283, 422, 136);
        double age = Now - started;
        M pose = age < demo.duration * (demo.walking ? 3 : 1) ? demo : M.sit;
        double size = 320 * (.65 + settings.Size * .0035);
        if (pose == M.call) size = Min(size, 275);
        Picture(PetNow, cx, pose == M.call ? 310 : 267, size, pose, (pose == M.sit ? Now : age) / pose.duration);
        MarkerAt(cx - 97, 377, 1.55f, settings.Pointer);
        for (int i = 0; i < 6; i++)
        {
            var act = moves[i]; float w = (width - 24) / 3, x = left + (i % 3) * (w + 12), y = 480 + i / 3 * 124;
            Box(x, y, w, 112, Hover(x, y, w, 112) ? White : 0xf7f7f7, 20);
            Picture(PetNow, x + w / 2, y + 42, act == M.call ? 58 : 76, act, act.pose);
            Txt(examples[i], x, y + 78, w, 28, 14, true);
            if (settings.Off(act)) Glyph(0xe769, x + w - 35, y + 9, 25, 25, 12);
            Area(x, y, w, 112, () => { demo = act; started = Now; if (act == M.call && settings.Sound) audio.Call(PetNow, settings.Level, Now); });
        }
    }
    void Gallery()
    {
        for (int i = -1; i < Families.Length; i++)
        {
            int item = i;
            Btn(i < 0 ? "Tất cả · " + AllPets.Length : Families[i], 147 + (i + 1) * 117, 77, 113, 36, () => filter = item, filter == item ? White : null, true);
        }
        var pets = AllPets.Where(p => filter < 0 || (int)p.family == filter).ToArray();
        int n = 0, pitch = Min(144, 600 / Max(1, (pets.Length + 6) / 7)), h = pitch - 10;
        foreach (var p in pets)
        {
            int x = 28 + (n % 7) * 151, y = 134 + (n / 7) * pitch; n++;
            bool hover = Hover(x, y, 141, h);
            Box(x, y, 141, h, p == PetNow ? 0xffebbe : hover ? White : 0xf9f9f9, 18, p == PetNow ? Honey : null);
            Picture(p, x + 70, y + (h - 26) / 2, Min(h - 24, hover ? 88 : 102), hover ? M.walk : p.galleryPose, hover ? Now / M.walk.duration : 0);
            Txt(p.profile.name, x + 3, y + h - 35, 135, 28, p.profile.name.Length > 15 ? 12 : 13, true);
            if (p == PetNow) Glyph(0xe73e, x + 111, y + 5, 22, 22, 14);
            Area(x, y, 141, h, () => { Choose(p); Drawer(1); });
        }
    }
}
