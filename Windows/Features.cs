namespace PetMouse;

partial class Art
{
    public void smallFace(Move move, double t, bool outline, bool rear)
    {
        rear = rear && voice == null;
        var edge = style.border;
        double white = outline ? 4 : 0;
        var face = sheep ? 0x211d23 : coat;
        if (pet == Pet.axolotl)
        {
            foreach (var s in new double[] { -1, 1 })
            {
                foreach (var a in new double[] { -0.8, -0.25, 0.3 })
                {
                    using (group(13 * s, 0, sx: s))
                    {
                        using (group(angle: a + Sin(t) * 0.10))
                        {
                            line([0, 0, 9, 0, 15, -4], outline ? edge : accent, 5 + white, curve: true);
                        }
                    }
                }
            }
        }
        if (sheep)
        {
            foreach (var s in new double[] { -1, 1 }) { oval(18 * s, -3, 14 + white, 9 + white, outline ? edge : face); }
        }
        if (pet == Pet.duck) { oval(-2, -15, 10 + white, 7 + white, outline ? edge : coat); }
        oval(0, 0, 37 + white, (pet == Pet.axolotl ? 25 : 33) + white, outline ? edge : face);
        if (pet == Pet.frog || pet == Pet.hermit)
        {
            foreach (var x in new double[] { -11, 6 }) { oval(x, -10, 16 + white, 17 + white, outline ? edge : coat); }
        }
        if (sheep)
        {
            foreach (var x in new double[] { -12, 0, 12 }) { oval(x, -12, 18 + white, 14 + white, outline ? edge : coat); }
            foreach (var s in new double[] { -1, 1 })
            {
                line(
                  [15 * s, -7, 24 * s, -22, 11 * s, -17], outline ? edge : 0xe0ae54, 6 + white, curve: true);
            }
        }
        if (pet.bird && !rear)
        {
            oval(-16, 4, (pet == Pet.duck ? 17 : 12) + white, 8 + white, outline ? edge : accent);
        }
        if (outline || rear) { return; }
        if (pet == Pet.penguin) { oval(-4, 4, 27, 24, cream); }
        if (pet == Pet.burger)
        {
            foreach (var x in new double[] { -9, 0, 7 }) { oval(x, -10 + Sin(x), 3, 1.6, cream); }
        }
        var raised = pet == Pet.frog || pet == Pet.hermit;
        double y = raised ? -10 : 0;
        foreach (var x in new double[] { -12, 4 })
        {
            if (pet.bird && x < 0) { continue; }
            double px = pet.bird ? -7 : x;
            if (voice != null)
            {
                line([px - 3, y, px, y - 4, px + 3, y], sheep ? gold : ink, 1.7, curve: true);
            }
            else if (move == Move.sleep || move == Move.dance)
            {
                line([px - 3, y, px, y + 3, px + 3, y], sheep ? gold : ink, 1.6, curve: true);
            }
            else if (move == Move.dizzy)
            {
                line([px - 2, y - 2, px + 2, y + 2], sheep ? gold : ink, 1.4);
                line([px + 2, y - 2, px - 2, y + 2], sheep ? gold : ink, 1.4);
            }
            else
            {
                oval(px, y, 8, 9, 0x0e0c12, border: style.eyeColor(pet), width: 1.4);
                oval(px + 1, y - 2, 2, 2, 0xffffff);
            }
        }
        if (voice != null)
        {
            if (pet.bird) { oval(-16, 5, pet == Pet.duck ? 17 : 13, 11, accent); }
            callMouth(voice, x: pet.bird ? -16 : -4, y: raised ? 0 : 5);
        }
        else if (pet.bird)
        {
            oval(-16, 5, pet == Pet.duck ? 17 : 12, 7, accent);
            line([-20, 5, -12, 5], 0xb66217, 1);
        }
        else
        {
            double h = raised ? 0 : 6;
            line([-10, h, -5, h + 5, 1, h], sheep ? gold : ink, 1.1, curve: true);
        }
    }

    public void body(
      Move move, double t, Vec look, bool moving, RollPose? roll = null,
      double effort = 1
    )
    {
        var tuck = roll?.tuck ?? 0;
        if (pet.meow) { foreach (var outline in passes) meowSmall(move, t, outline, false, effort, tuck); return; }
        var back = roll?.back ?? 0;
        var sit = move.seated;
        var sleep = move == Move.sleep;
        var upright = pet.bird || pet == Pet.burger;
        var swing = moving ? Sin(t) * (move == Move.run ? 7 : 5 * effort) : 0;
        var press = Sin(t / 2);
        var flat = pet == Pet.axolotl || pet == Pet.hermit;
        using (group(0, sleep ? 12 : (flat ? 6 : 0), sy: sleep ? 0.6 : 1))
        {
            foreach (var outline in passes)
            {
                double extra = outline ? 4 : 0;
                var fill = outline ? style.border : coat;
                var leg = outline ? style.border : (sheep ? 0x211d23 : (pet.bird ? accent : shade));
                if (pet == Pet.axolotl)
                {
                    double[] tail = [5, 8, 20, -6 * tuck, 38 - 19 * tuck, 13 + swing + 3 * tuck];
                    line(tail, fill, 9 + extra, curve: true);
                    if (!outline) { line(tail, accent, 1.5, curve: true); }
                }
                if (pet == Pet.spider && !sleep)
                {
                    for (int i = 0; i < 4; i++)
                    {
                        foreach (var s in new double[] { -1, 1 })
                        {
                            var step = swing * (i % 2 == 0 ? s : -s);
                            var knee = (double)(28 + i * 3) * s * (1 - tuck * 0.5);
                            var y = (double)(i * 7 - 12);
                            line([9 * s, 5, knee, y + step, knee + 5 * s, y + 13 + step], leg, 4.6 + extra);
                        }
                    }
                }
                else if (!sleep)
                {
                    foreach (var s in new double[] { -1, 1 })
                    {
                        double x = (upright ? 8 : 15) * s * (1 - 0.35 * tuck);
                        double y = (flat ? 18 : 26) - 11 * tuck;
                        var footY = move == Move.walk ? y - 5 * effort * Pow(Max(0, s * Cos(t)), 2) : y + swing * s;
                        line([x, 12, x + swing * s, footY], leg, 8 + extra);
                        oval(x + swing * s - 2, footY, 13 + extra, 8 + extra, leg);
                    }
                }
                double height = (flat ? 22 : (upright ? 41 : 34)) + (flat ? 9 : 2) * tuck;
                oval(3, 7, (upright ? 36 : 46) + extra, height + extra, fill);
                if (!outline)
                {
                    if (pet == Pet.penguin || pet == Pet.frog) { oval(-3, 10, 28, 31, pet == Pet.frog ? accent : cream); }
                    if (pet == Pet.spider) { foreach (var x in new double[] { 9, 16 }) { oval(x, 6, 5, 7, accent); } }
                    if (pet == Pet.burger)
                    {
                        line([-18, 13, 19, 13], 0x7c4429, 9);
                        line([-18, 8, 19, 8], 0xe34628, 5);
                        line([-19, 5, -11, 8, 0, 5, 11, 8, 19, 5], accent, 4);
                    }
                    if (pet == Pet.frog)
                    {
                        oval(16, 12, 20, 21, shade);
                        oval(15, 11, 18, 20, coat);
                    }
                }
                if (sheep) { using (group(4, 6)) { frill(radius: 17, fill: fill, count: 10, width: 16 + extra); } }
                if (pet == Pet.hermit)
                {
                    oval(12, -5, 41 + extra, 42 + extra, outline ? style.border : accent);
                    if (!outline)
                    {
                        var points = new List<double>();
                        for (int i = 0; i < 55; i++)
                        {
                            var a = (double)(i) * 0.19;
                            points.AddRange([12 + Cos(a) * a * 1.62, -5 + Sin(a) * a * 1.62]);
                        }
                        line(points.ToArray(), cream, 3.6);
                    }
                }
                if (!sleep && pet != Pet.spider)
                {
                    foreach (var s in new double[] { -1, 1 })
                    {
                        if (move == Move.drag || (move.isStrike && new Strike(progress: 0, move: move).uses(s)))
                        {
                            continue;
                        }
                        double lift = move == Move.dance ? 16 * press : 9 * tuck;
                        double x = (upright ? 17 * s : -13 + 9 * s) * (1 - 0.4 * tuck);
                        double y = flat ? 17 : 23;
                        var arm = outline ? style.border : (sheep ? leg : (pet.bird ? shade : coat));
                        double end = x - lift * 0.65 + s * swing;
                        line([x, 5, end, y - lift], arm, 10 + extra);
                        if (pet == Pet.hermit)
                        {
                            oval(end, y - lift - 3, 16 + extra, 19 + extra, fill);
                            if (!outline) { line([end - 5, y - lift - 11, end, y - lift - 5], shade, 2.4); }
                        }
                    }
                }
                var raise = voice?.intensity ?? 0;
                double headY = upright ? -12 : (flat ? 2 : -6);
                double push = move.isStrike || move == Move.drag ? (flat ? -11 : -7) : 0;
                using (group(
                  (upright || sit || move.isStrike ? -6 * tuck : -13 + 3 * tuck) + 5 * back,
                  headY - 3 * raise + push + swing * 0.2 + (upright ? 10 : 6) * tuck,
                  angle: 0.23 * raise + (sleep ? -0.2 : (sit ? Sin(t) * 0.13 : -0.55 * tuck)),
                  sx: 1 - 0.18 * tuck - 0.19 * back, sy: 1 - 0.18 * tuck - 0.19 * back
                ))
                {
                    smallFace(move, t: t, outline: outline, rear: (moving && look.y < -0.68) || back > 0.54);
                }
            }
        }
    }
}
