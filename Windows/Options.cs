using System.Text.Json;
namespace PetMouse;

partial class MainWindow
{
    static readonly int[] colors = [0x171619, 0xf5eee2, 0x898ca1, 0xa66344, 0xed923a, 0xe987a8, 0x4fa5a3];
    static readonly string[] markers = ["Chấm tròn", "Dấu chân", "Windows"];
    static readonly string[] sections = ["Con trỏ", "Hành động", "Chung"];

    const int X = 740, B = 312;
    PetStyle Look => settings.Style(PetNow);
    void Apply(PetStyle style) { settings.Styles[PetNow] = style; Change(); }
    void SidePanel()
    {
        Box(720, 68, 352, 648, Card, 26);
        Txt(drawer == 1 ? "Thú cưng" : "Cài đặt", X, 82, 220, 37, 22, true, left: true);
        Btn("×", 1025, 86, 29, 29, () => Drawer(drawer), Soft, true, 19);
        if (drawer == 1) { Looks(); return; }
        Box(X, 131, B, 40, Soft, 20);
        for (int i = 0; i < 3; i++)
        {
            int index = i;
            Btn(sections[i], X + 4 + 101 * i, 135, 101, 32, () => { options = index; }, i == options ? White : null, true, 13);
        }
        if (options == 0) CursorOptions();
        else if (options == 1) ActionsPage();
        else General();
    }
    void Popup(IEnumerable<string> names, int index, Action<int> select)
    {
        var popup = new ContextMenuStrip();
        int n = 0;
        foreach (var label in names)
        {
            int idx = n++;
            var entry = new ToolStripMenuItem(label, null, (_, _) => { select(idx); Invalidate(); }) { Checked = idx == index };
            popup.Items.Add(entry);
        }
        popup.Closed += (_, _) => BeginInvoke((Action)popup.Dispose);
        popup.Show(this, PointToClient(Control.MousePosition));
    }
    void ColorRow(string title, float y, int color, Action<int> set)
    {
        Txt(title, X + 15, y, 193, 32, 14, true, left: true);
        Box(X + 252, y + 5, 44, 22, color, 10, 0xdad9d9);
        Area(X + 251, y, 50, 32, () => Dialog(() =>
        {
            using var picker = new ColorDialog { FullOpen = true, Color = RGB(color) };
            if (picker.ShowDialog(this) == DialogResult.OK) { set(picker.Color.ToArgb() & 0xffffff); Change(); }
        }));
    }
    void Looks()
    {
        Btn(Families[drawerFamily] + "  ▾", X, 130, 116, 29, () => Popup(Families, drawerFamily, i => { drawerFamily = i; petPage = 0; }), Soft, true);
        Btn("Xem tất cả · " + AllPets.Length, X + 181, 130, 131, 29, () => { filter = -1; Go(Page.Pets); }, null, true);
        var list = AllPets.Where(p => (int)p.family == drawerFamily).ToArray();
        int pageCount = (list.Length + 2) / 3;
        if (pageCount > 1)
        {
            Btn("‹", X + 120, 130, 25, 29, () => petPage = (petPage + pageCount - 1) % pageCount, Soft, true, 18);
            Btn("›", X + 149, 130, 25, 29, () => petPage = (petPage + 1) % pageCount, Soft, true, 18);
        }
        int j = 0;
        foreach (var p in list.Skip(petPage * 3).Take(3))
        {
            int x = X + 106 * j++;
            Box(x, 168, 100, 98, PetNow == p ? 0xffe7b4 : Soft);
            Picture(p, x + 50, 205, 74, p.galleryPose, 0);
            Txt(p.profile.name, x + 2, 237, 96, 23, p.profile.name.Length > 14 ? 10 : 12, true);
            Area(x, 168, 100, 98, () => Choose(p));
        }
        Box(X, 278, B, 110, Soft);
        Txt("Kích thước", X + 15, 285, 180, 27, 14, true, left: true);
        Txt(settings.Size + " pt", X + 222, 285, 82, 27);
        Slider(X + 18, 314, 275, settings.Size, 44, 144, v => settings.Size = (int)Round(v));
        Switch("Đổ bóng", X + 15, 343, 282, Look.shaded, () => Apply(Look with { shaded = !Look.shaded }));
        Box(X, 400, B, 166, Soft);
        ColorRow("Màu lông", 407, Look.fur ?? PetNow.profile.coat, v => Apply(Look with { fur = v }));
        for (int i = 0; i < colors.Length; i++)
        {
            var n = colors[i]; int x = X + 30 + i * 42;
            Circle(x, 460, 16, Look.fur == n ? Honey : 0xdddddd);
            Circle(x, 460, 13, n);
            Area(x - 16, 444, 32, 32, () => Apply(Look with { fur = n }));
        }
        ColorRow("Viền mắt", 483, Look.eyeColor(PetNow), v => Apply(Look with { eye = v }));
        ColorRow("", 522, Look.border, v => Apply(Look with { border = v }));
        Switch("Viền ngoài", X + 15, 520, 223, Look.outlined, () => Apply(Look with { outlined = !Look.outlined }));
        Btn("Màu mặc định", X, 577, 133, 32, () => Apply(new()), Soft, true);
        Btn("Xuất mẫu…", X + 190, 577, 122, 32, Export, Soft, true);
        Btn("⊕  Thêm hoặc thả tệp .petmouse", X, 621, B, 41, PickFile, 0xffedc8, true);
        if (settings.Presets.Count > 0)
        {
            Btn("Mẫu đã nhập · " + settings.Presets.Count + "  ▾", X, 670, 196, 32, () => Popup(settings.Presets.Select(p => p.name), -1, i => Use(settings.Presets[i])), Soft, true);
            Btn("Bỏ mẫu…", X + 203, 670, 109, 32, () => Popup(settings.Presets.Select(p => p.name), -1, i => { settings.Presets.RemoveAt(i); Change(); }), Soft);
        }
    }
    void CursorOptions()
    {
        for (int i = 0; i < 3; i++)
        {
            var m = (Marker)i; int x = X + 106 * i;
            Box(x, 190, 100, 96, settings.Pointer == m ? Honey : Soft);
            MarkerAt(x + 50, 223, m == Marker.Native ? 1 : 16f / settings.Diameter, m);
            Txt(markers[i], x, 250, 100, 24, 13, true);
            Area(x, 190, 100, 96, () => { settings.Pointer = m; Change(); });
        }
        if (settings.Pointer != Marker.Native)
        {
            Box(X, 300, B, 201, Soft);
            ColorRow("Màu con trỏ", 310, settings.Color, v => settings.Color = v);
            Txt("Kích thước", X + 15, 351, 180, 26, 14, true, left: true);
            Txt(settings.Diameter + " pt", X + 230, 351, 73, 26);
            Slider(X + 18, 378, 275, settings.Diameter, 5, 30, v => settings.Diameter = (int)Round(v));
            Switch("Luôn nằm trên thú cưng", X + 15, 411, 282, settings.Above, () => settings.Above = !settings.Above);
            Switch("Dùng con trỏ chữ I trên văn bản", X + 15, 454, 282, !settings.OverText, () => settings.OverText = !settings.OverText);
        }
        else Txt("Giữ con trỏ Windows và để thú cưng đi bên cạnh.", X, 304, B, 78, 15, false, Muted, true);
        Box(X, 517, B, 119, Soft);
        Switch("Hiện trong ảnh chụp", X + 15, 526, 282, settings.Capture, () => settings.Capture = !settings.Capture);
        Txt("Khi tắt, Windows sẽ ẩn các lớp nổi nếu công cụ chụp hoặc chia sẻ màn hình hỗ trợ.", X + 15, 565, 282, 63, 13, false, Muted, true);
        Btn("Đặt lại con trỏ", X, 651, 151, 34, () => { settings.Pointer = Marker.Dot; settings.Above = true; settings.Diameter = 8; settings.Color = 0; settings.Capture = settings.OverText = false; Change(); }, Soft, true);
    }
    void ActionsPage()
    {
        Txt("Tắt các phản ứng tự động không cần dùng. Bạn vẫn có thể xem thử ở Tổng quan.", X, 184, B, 50, 14, false, Muted, true);
        Box(X, 241, B, 406, Soft);
        for (int i = 0; i < Gestures.Length; i++)
        {
            M action = Gestures[i]; float y = 246 + i * 36;
            Picture(PetNow, X + 32, y + 18, 33, action, action.pose);
            Switch(Actions[i], X + 58, y, 238, !settings.Off(action), () =>
            {
                if (!settings.Disabled.Remove(action)) { settings.Disabled.Add(action); if (action == M.call) { audio.Stop(); volume.Hide(); } motion = null; }
            });
        }
        Btn("Bật tất cả", X, 664, 135, 31, () => { settings.Disabled.Clear(); Change(); }, Soft, true);
    }
    void General()
    {
        Box(X, 193, B, 134, Soft);
        Switch("Tiếng kêu", X + 15, 205, 282, settings.Sound, ToggleSound);
        Txt("Âm lượng", X + 15, 245, 150, 31, 14, true, left: true);
        Txt(Round(settings.Level * 100) + "%", X + 224, 245, 76, 31);
        Slider(X + 17, 282, 222, settings.Level, 0, 1, v => settings.Level = v);
        Glyph(0xe995, X + 252, 276, 45, 35);
        Area(X + 252, 276, 45, 35, () => { if (settings.Sound) audio.Call(PetNow, settings.Level, Now); });
        Box(X, 341, B, 226, Soft);
        Switch("Theo chuột ngoài sân chơi", X + 15, 353, 282, settings.Desktop, () => settings.Desktop = !settings.Desktop);
        Switch("Tạm dừng", X + 15, 401, 282, paused, Pause);
        Switch("Mở khi đăng nhập", X + 15, 453, 282, Settings.AutoStart, () => Dialog(() => Settings.AutoStart = !Settings.AutoStart));
        Txt("Phím tạm dừng", X + 15, 508, 130, 37, 14, true, left: true);
        Btn(Native.Hotkeys[settings.Shortcut] + "  ▾", X + 144, 511, 153, 31, () => Popup(Native.Hotkeys, settings.Shortcut, i =>
        {
            settings.Shortcut = i; bound = Native.Bind(Handle, i); Change();
        }), White, true);
        if (!bound) Txt("Phím tắt đang bận. Chọn tổ hợp khác.", X, 573, B, 34, color: 0xb73527);
        Txt("PetMouse · 2.1.1", X, 613, B, 35, 13, false, Muted, true);
    }
    void Dialog(Action action)
    {
        dialog = true; HidePet();
        try { action(); }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or InvalidDataException or JsonException or System.Security.SecurityException)
        {
            MessageBox.Show(this, "Không thể hoàn tất thao tác. Kiểm tra tệp và quyền truy cập.\n" + ex.Message, "PetMouse");
        }
        finally { dialog = false; Invalidate(); }
    }
    static bool IsPreset(string path) => path.EndsWith(".petmouse", StringComparison.OrdinalIgnoreCase);
    void Use(Preset p) { settings.Apply(p); Choose(p.species); page = Page.Home; drawer = 1; }
    void Import(string file) => Dialog(() =>
    {
        var p = Preset.Read(file); if (!settings.Presets.Contains(p)) settings.Presets.Add(p); Use(p);
    });
    void PickFile() => Dialog(() =>
    {
        using var open = new OpenFileDialog { Filter = "PetMouse|*.petmouse" };
        if (open.ShowDialog(this) == DialogResult.OK) Import(open.FileName);
    });
    void Export() => Dialog(() =>
    {
        using var save = new SaveFileDialog { Filter = "PetMouse|*.petmouse", DefaultExt = "petmouse", FileName = PetNow.profile.name + ".petmouse", OverwritePrompt = true };
        if (save.ShowDialog(this) != DialogResult.OK) return;
        var name = Path.GetFileNameWithoutExtension(save.FileName);
        if (!IsPreset(save.FileName) || name.Length > 48 || name.Trim() == "") throw new InvalidDataException();
        File.WriteAllBytes(save.FileName, JsonSerializer.SerializeToUtf8Bytes(new Preset(name, PetNow, Look, settings.Size)));
    });
}
