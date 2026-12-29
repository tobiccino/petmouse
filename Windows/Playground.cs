namespace PetMouse;

partial class MainWindow
{
    Vec ball = new(590, 260), velocity, file = new(1040, 108), paper = new(330, 170);
    bool note, volumeFocus, throwing;
    double angle, dragTime, uiTime;
    Vec dragOrigin, objectStart;
    static void DrawGauge(Graphics g, float x, float y, double value)
    {
        using var path = Rounded(x, y, 40, 230, 20);
        var state = g.Save(); g.SetClip(path, CombineMode.Intersect); g.FillPath(Brushes.WhiteSmoke, path);
        using var b = new SolidBrush(RGB(0xebb536));
        g.FillRectangle(b, x, y + 230 * (1 - (float)value), 40, 230 * (float)value);
        using var font = new Font("Segoe MDL2 Assets", 16, GraphicsUnit.Pixel);
        g.DrawString(char.ConvertFromUtf32(value == 0 ? 0xe74f : value < .33 ? 0xe993 : value < .75 ? 0xe994 : 0xe995), font, Brushes.Black, new PointF(x + 20, y + 210), Art.Center); g.Restore(state);
    }
    void AnimateUI(double dt)
    {
        if (page == Page.Play)
        {
            double elapsed = Min(.08, Now - uiTime); uiTime = Now;
            if (!throwing && velocity.length > 0)
            {
                Vec next = ball + velocity * elapsed; ball = next.clamped(new(30, 82, W - 30, 585));
                if (ball.x != next.x) velocity.x *= -.68; if (ball.y != next.y) velocity.y *= -.68;
                angle += velocity.x * elapsed / 17; velocity *= Exp(-3.2 * elapsed); if (velocity.length < 2) velocity = default;
                Invalidate();
            }
        }
        else if (page == Page.Home || page == Page.Pets && mx >= 28 && my >= 134 || page == Page.Actual && playing) Invalidate();
    }
    void ActionBar()
    {
        for (int i = 0; i < Gestures.Length; i++)
        {
            int ix = i; var m = Gestures[i]; float x = 20 + i * (1060f / 11), w = 1060f / 11;
            bool enabled = page != Page.Play || !settings.Off(m), highlight = (page == Page.Play ? current : selected).gesture == m;
            if (Hover(x, 622, w, 110)) Box(x, 622, w, 109, Card);
            Picture(PetNow, x + w / 2, m == M.call ? 676 : 667, m == M.call ? 57 : 74, m, m.pose, highlight);
            Txt(current == M.run && page == Page.Play && i == 0 ? "Chạy" : Actions[i], x, 699, w, 26, 13, highlight, enabled ? Ink : Muted);
            if (enabled) Area(x, 623, w, 110, () => Preview(Gestures[ix]));
            else Glyph(0xe769, x + w - 22, 628, 16, 16, 12);
        }
    }
    void Inspector()
    {
        string title = selected == M.call ? PetNow.profile.call : Names[(int)selected];
        Btn("Hoạt ảnh   ·   " + title + "   ▾", 415, 69, 270, 36, () => Popup(Names, (int)selected, i => { selected = (M)i; frame = 0; }), White, true, 14);
        if (page == Page.Frames)
        {
            Txt(PetNow.profile.name + "  /  " + title, 0, 138, W, 43, 21, true);
            for (int i = 0; i < 12; i++)
            {
                int n = i, x = 46 + (i % 6) * 170, y = 215 + (i / 6) * 152;
                Box(x, y, 158, 138, Hover(x, y, 158, 138) ? White : Card, 18);
                Txt((i + 1).ToString("00"), x + 7, y + 6, 23, 22, 12, true, Muted);
                Picture(PetNow, x + 79, selected == M.call ? y + 90 : y + 69, selected == M.call ? 96 : 120, selected, i / 12d);
                Area(x, y, 158, 138, () => { frame = n; playing = false; Go(Page.Actual); });
            }
            Txt("Chọn một khung để xem ở kích thước thật", 0, 531, W, 34, 15, false, Muted);
        }
        else
        {
            var state = g.Save();
            g.TranslateTransform(W / 2, 323); float ratio = (float)(DeviceDpi / 96d / zoom);
            g.ScaleTransform(ratio, ratio);
            Picture(PetNow, 0, 0, settings.Size, selected, playing ? Now / selected.duration : frame / 12d);
            g.Restore(state);
            Box(326, 472, 448, 56, White, 28);
            Glyph(playing ? 0xe769 : 0xe768, 335, 480, 44, 40);
            Area(335, 480, 44, 40, () => { if (playing) frame = (int)(Now / selected.duration * 12) % 12; playing = !playing; });
            Txt(title, 383, 480, 112, 40, 14, true);
            Slider(515, 488, 162, settings.Size, 44, 144, v => settings.Size = (int)Round(v));
            Txt(settings.Size + " pt", 689, 480, 70, 40);
        }
    }
    void Playground()
    {
        var a = new Art(g, PetNow, Look);
        var state = g.Save();
        g.TranslateTransform((float)ball.x, (float)ball.y);
        a.oval(3, 17, 40, 8, 0x382329, alpha: .12);
        a.line([-40, 25, -36, 17, -29, 20], 0xe7a020, 2, true);
        a.line([-29, 20, -20, 24, -9, 13], 0xe7a020, 2, true);
        g.RotateTransform((float)(angle * 180 / PI));
        a.oval(0, 0, 36, 36, 0xffc636, 0xfff3cc, 2);
        using (var path = new GraphicsPath())
        {
            path.AddEllipse(-17, -17, 34, 34); g.SetClip(path, CombineMode.Intersect);
            for (double i = -18; i <= 18; i += 4) a.line([i, -18, i - 9, 0, i, 18], 0xd88910, 1.6, true);
            for (double i = -5; i <= 8; i += 4) { a.line([-18, i - 7, 0, i + 13, 18, i + 1], 0xffcd40, 4, true); a.line([-18, i - 7, 0, i + 13, 18, i + 1], 0xd88910, 1.5, true); }
        }
        g.Restore(state);
        Area((float)ball.x - 26, (float)ball.y - 26, 52, 52, () => { }, (x, y) =>
        {
            if (!throwing) { dragTime = Now; throwing = true; velocity = default; }
            ball = (objectStart + new Vec(x, y) - dragOrigin).clamped(new(30, 82, W - 30, 585));
            movingObject = true;
        });
        float fx = (float)file.x, fy = (float)file.y;
        Box(fx - 20, fy - 24, 40, 48, White, 3, 0xd3d3d3);
        for (int i = 0; i < 4; i++) Box(fx - 13, fy - 16 + i * 5, 26, 1, 0xcdd1d5, 0);
        Txt("TXT", fx - 18, fy + 4, 36, 18, 10, true, Muted);
        Txt("2027.txt", fx - 47, fy + 24, 94, 28, 13);
        Area(fx - 44, fy - 26, 88, 78, () => { }, (x, y) =>
        {
            if ((new Vec(x, y) - dragOrigin).length > 4) movingObject = true;
            file = (objectStart + new Vec(x, y) - dragOrigin).clamped(new(45, 83, W - 45, 565));
        });
        if (note)
        {
            float x = (float)paper.x, y = (float)paper.y;
            Box(x, y, 450, 260, White); Box(x, y, 450, 39, Soft, 12);
            Txt("2027.txt", x, y, 450, 39, 14, true);
            Txt("PetMouse · Sân chơi\n\nRê chuột để đi hoặc chạy. Nhấp trái, phải hoặc nút giữa để vồ. Cuộn để lăn, kéo và thả cuộn len để ném.\n\nLắc chuột để xoay hoặc ngã. Nhấn L để bật/tắt tư thế chờ tải. Đổi âm lượng để nghe tiếng kêu.", x + 23, y + 48, 404, 194, 16, left: true);
            Area(x, y, 450, 260, () => { });
            Area(x, y, 450, 39, () => { }, (a, b) => { paper = (objectStart + new Vec(a, b) - dragOrigin).clamped(new(5, 55, W - 455, 355)); movingObject = true; });
            Btn("×", x + 412, y + 5, 28, 28, () => note = false, null, true, 18);
        }
        if (volume.Visible(Now) && !volume.Desktop)
        {
            var x = 28 - 16 * (float)(1 - volume.Fade(Now));
            DrawGauge(g, x, 224, volume.Level);
            Area(x, 224, 40, 230, () => { }, (_, y) => { volumeFocus = true; Demo(1 - (y - 224) / 230d, true); });
        }
        if (paused) Btn("Tiếp tục theo chuột", 430, 305, 240, 50, Pause, Honey, true, 16);
    }
    void Locate(MouseEventArgs e) { mx = (e.X - ox) / zoom; my = (e.Y - oy) / zoom; }
    Hit? Target() => hits.LastOrDefault(a => a.Area.Contains(mx, my));
    protected override void OnMouseDown(MouseEventArgs e)
    {
        base.OnMouseDown(e); Locate(e); volumeFocus = false;
        if (page == Page.Play && Abs(mx - file.x) < 44 && Abs(my - file.y) < 50)
        {
            if (e.Button == MouseButtons.Right) { Popup(["Mở", "Đưa về vị trí ban đầu"], -1, i => { if (i == 0) note = true; else file = new(1040, 108); }); return; }
            if (e.Clicks >= 2) { note = true; Invalidate(); return; }
        }
        if (e.Button != MouseButtons.Left) return;
        loadingAtClick = motion?.move == M.load; pressed = Target(); dragOrigin = new(mx, my);
        objectStart = note && mx >= paper.x && mx < paper.x + 450 && my >= paper.y && my <= paper.y + 40 ? paper :
        Abs(mx - file.x) < 44 && Abs(my - file.y) < 53 ? file : ball;
        Capture = true; pressed?.Drag?.Invoke(mx, my);
    }
    protected override void OnMouseMove(MouseEventArgs e)
    {
        base.OnMouseMove(e); Locate(e);
        pressed?.Drag?.Invoke(mx, my);
        Cursor = Target() == null ? Cursors.Default : Cursors.Hand; Invalidate();
    }
    protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); mx = my = -1; Invalidate(); }
    void Release()
    {
        if (throwing) { velocity = (ball - objectStart) * (1 / Max(.08, Now - dragTime)); if (velocity.length < 20) velocity = new(-410, 230); throwing = false; }
        volume.Release(Now); pressed = null; movingObject = false;
    }
    protected override void OnMouseCaptureChanged(EventArgs e) { base.OnMouseCaptureChanged(e); if (!Capture) Release(); }
    protected override void OnMouseUp(MouseEventArgs e)
    {
        var target = pressed; Locate(e); Release(); Capture = false; base.OnMouseUp(e);
        if (target?.Area.Contains(mx, my) == true) target.Click();
        loadingAtClick = false; Invalidate();
    }
    protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
    {
        if (keyData == Keys.Escape) { if (drawer != 0) drawer = 0; else if (note) note = false; else Go(Page.Home); Invalidate(); return true; }
        if (page == Page.Play && keyData == Keys.L) { if (((long)msg.LParam & 0x40000000) == 0) Preview(M.load); return true; }
        if (page == Page.Play && volumeFocus && volume.Visible(Now) && keyData is Keys.Up or Keys.Right or Keys.Down or Keys.Left)
        {
            Demo(volume.Level + (keyData is Keys.Up or Keys.Right ? .02 : -.02), false); return true;
        }
        return base.ProcessCmdKey(ref msg, keyData);
    }
}
