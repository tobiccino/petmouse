namespace PetMouse;

// The same 100-unit local coordinate system and layered outline passes as Art.swift.
partial class Art(Graphics c, Pet pet, PetStyle style)
{
    public VolumeCall? voice;
    static readonly bool[] Both = [true, false], Single = [false];
    bool[] passes => style.outlined ? Both : Single;
    bool sheep => pet == Pet.sheep;
    int coat => style.fur ?? pet.profile.coat;
    int shade => !style.shaded ? coat : style.fur == null ? pet.profile.shade : ((coat & 0xfcfcfc) >> 2) * 3;
    int accent => pet.profile.accent;
    const int ink = 0x382329, cream = 0xfff4d9, gold = 0xffc24a;
    readonly struct Scope(Graphics c, GraphicsState state) : IDisposable { public void Dispose() => c.Restore(state); }
    Scope group(double x = 0, double y = 0, double angle = 0, double sx = 1, double sy = 1)
    {
        var save = new Scope(c, c.Save());
        c.TranslateTransform((float)x, (float)y);
        if (angle != 0) c.RotateTransform((float)(angle * 180 / PI));
        c.ScaleTransform((float)sx, (float)sy);
        return save;
    }
    public void oval(double x, double y, double w, double h, int fill, int? border = null, double width = 1.2, double alpha = 1)
    {
        if (w <= 0 || h <= 0) return;
        RectangleF box = new((float)(x - w / 2), (float)(y - h / 2), (float)w, (float)h);
        using var b = new SolidBrush(RGB(fill, alpha));
        c.FillEllipse(b, box);
        if (border.HasValue)
        {
            using var p = new Pen(RGB(border.Value), (float)width); c.DrawEllipse(p, box);
        }
    }
    static PointF[] Points(double[] xy)
    {
        var arr = new PointF[xy.Length / 2];
        for (int i = 0; i < arr.Length; i++) arr[i] = new((float)xy[i * 2], (float)xy[i * 2 + 1]);
        return arr;
    }
    public void line(double[] xy, int fill, double width, bool curve = false)
    {
        using var p = new Pen(RGB(fill), (float)width) { StartCap = LineCap.Round, EndCap = LineCap.Round, LineJoin = LineJoin.Round };
        if (curve)
        {
            c.DrawBezier(p, (float)xy[0], (float)xy[1], (float)((xy[0] + 2 * xy[2]) / 3), (float)((xy[1] + 2 * xy[3]) / 3),
              (float)((xy[4] + 2 * xy[2]) / 3), (float)((xy[5] + 2 * xy[3]) / 3), (float)xy[4], (float)xy[5]);
        }
        else c.DrawLines(p, Points(xy));
    }
    void polygon(double[] xy, int fill)
    {
        using var b = new SolidBrush(RGB(fill)); c.FillPolygon(b, Points(xy));
    }
    void label(string text, double at, double y, double size, int fill, bool weight = false)
    {
        using var font = new Font(weight ? "Segoe UI" : "Segoe UI Black", (float)size, FontStyle.Bold, GraphicsUnit.Pixel);
        using var b = new SolidBrush(RGB(fill));
        c.DrawString(text, font, b, new PointF((float)at, (float)y), Center);
    }
    public static readonly StringFormat Center = new() { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
    void frill(double radius, int fill, int count, double width)
    {
        for (int i = 0; i < count; i++)
        {
            var a = i * 2 * PI / count; oval(Cos(a) * radius, Sin(a) * radius * .85, width, width, fill);
        }
    }
    public void portrait(double x, double y, double size)
    {
        using (group(x, y + size * .04, sx: size / 54, sy: size / 54))
            foreach (var outline in passes)
            {
                if (pet.meow && pet.slender) { using (group(0, 6, sx: .92, sy: .92)) meowHead(Move.walk, 0, outline, false); }
                else if (pet.meow) { using (group(0, pet == Pet.bunny ? 4 : 0, sx: .68, sy: .68)) meowSmall(Move.walk, 0, outline, true, 0, 0); }
                else if (pet.slender) { using (group(12, 18)) silhouetteFace(Move.walk, 0, outline, .7); }
                else smallFace(Move.walk, 0, outline, false);
            }
    }
    static GraphicsPath bezier(Vec start, double[][] segments)
    {
        var path = new GraphicsPath();
        foreach (var s in segments)
        {
            path.AddBezier((float)start.x, (float)start.y, (float)s[0], (float)s[1], (float)s[2], (float)s[3], (float)s[4], (float)s[5]);
            start = new(s[4], s[5]);
        }
        path.CloseFigure(); return path;
    }
    void paint(GraphicsPath path, bool outline, int fill)
    {
        if (outline)
        {
            using var p = new Pen(RGB(style.border, .94), 5.6f) { LineJoin = LineJoin.Round };
            c.DrawPath(p, path);
        }
        else if (!style.shaded || shade == fill)
        {
            using var b = new SolidBrush(RGB(fill)); c.FillPath(b, path);
        }
        else
        {
            var r = path.GetBounds();
            using var grad = new LinearGradientBrush(new PointF(r.Left + r.Width / 2, r.Top), new PointF(r.Right, r.Bottom), RGB(fill), RGB(shade)) { WrapMode = WrapMode.TileFlipXY };
            c.FillPath(grad, path);
        }
    }
    GraphicsPath faceOutline()
    {
        if (pet.round)
        {
            var shape = new GraphicsPath();
            shape.AddEllipse(-31, -30, 40, 37);
            return shape;
        }
        var fold = pet == Pet.fold || pet == Pet.jack;
        double extra = pet == Pet.sphynx ? 5 : 0;
        return bezier(
          new Vec(x: -30, y: -10),
          [
            [-30, -18, -25 - extra, fold ? -30 : -42 - extra, -19 - extra, fold ? -30 : -41 - extra],
        [-15, fold ? -31 : -41, -14, -25, -10, -26],
        [-6, -26, -5, fold ? -30 : -36, extra, fold ? -30 : -35 - extra],
        [3 + extra, fold ? -30 : -34 - extra, 5 + extra, -20, 7, -12],
        [10, -1, 3, 6, -6, 6],
        [-18, 6, -30, 2, -30, -10],
          ]);
    }


}
readonly record struct Strike(double progress, Move move)
{
    public bool both => move == Move.both;
    public double lift => smooth(0, .22) * (1 - smooth(.27, .52));
    public double land => smooth(.27, .53) * (1 - smooth(.7, 1));
    double smooth(double a, double b) { double u = Clamp((progress - a) / (b - a), 0, 1); return u * u * (3 - 2 * u); }
    public bool uses(double side) => both || move == Move.left && side > 0 || move == Move.right && side < 0;
}
record VolumeCall(double elapsed, double remaining, double level)
{
    public double intensity => Min(1, Min(elapsed / .09, remaining / .16));
    public double opening => intensity * (.76 + .24 * Sin(elapsed * 14));
    public double bubbleScale => Min(1.12, .72 + .62 * level) * intensity;
}
