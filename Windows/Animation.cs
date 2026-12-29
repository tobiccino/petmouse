namespace PetMouse;

partial class Art
{
    public void draw(
      Vec p, double size, Move move, double phase,
      Vec look, bool selected = false,
      RollPose? roll = null, double stepAmount = 1
    )
    {
        var cycle = phase - Floor(phase);
        if (move == Move.call)
        {
            var actor = new Art(c, pet, style);
            actor.voice = new VolumeCall(
              elapsed: cycle * move.duration, remaining: (1 - cycle) * move.duration, level: 0.7);
            actor.draw(p, size: size, move: Move.idle, phase: phase, look: look, selected: selected);
            return;
        }
        var t = cycle * 2 * PI;
        double mirror = look.x > 0.08 ? -1 : 1;
        var hit = new Strike(progress: cycle, move: move);
        var swat = move.isStrike;
        var drag = move == Move.drag;
        var curl = move == Move.lie ? cycle : (move == Move.wake ? 1 - cycle : 0);
        var lift = swat ? hit.lift : 0;
        var land = swat ? hit.land : 0;
        double jump = hit.both ? 12 * lift : 3 * lift;
        double breath = move == Move.sleep ? 0.045 * Sin(t) : 0.015 * Cos(t);
        double squash = (drag ? 0.32 : 0) + 0.27 * land + 0.46 * curl;
        double lean = swat && !hit.both ? (move == Move.left ? -1 : 1) * 0.16 * lift : 0;
        double shake = move == Move.dance ? 2.4 * Sin(t * 10) : 0;
        double height = (drag ? 9 : 0) + 8 * land - jump + 13 * curl;
        using (group(p.x, p.y, sx: size / 100, sy: size / 100))
        {
            try
            {
                if (selected) { oval(0, 27, 78, 23, 0xffca49); }
                if (move == Move.roll)
                {
                    rolling(roll ?? new RollPose(phase: cycle), mirror: mirror, look: look);
                    return;
                }
                if (move.walking)
                {
                    using (group(sx: mirror)) { locomotion(move, t: t, heading: look, effort: stepAmount); }
                    return;
                }
                using (group(
                  shake, height, angle: mirror * lean,
                  sx: mirror * (1 + squash * 0.21),
                  sy: 1 - squash + breath
                ))
                {
                    if (pet.slender)
                    {
                        silhouette(move, t: t, moving: false, look: look);
                    }
                    else
                    {
                        var spin = move == Move.dance;
                        double hop = spin ? 13 * Abs(Sin(t)) : 0;
                        double turn = spin ? Cos(t) : 1;
                        var fallen = move == Move.dizzy;
                        if (style.shaded)
                        {
                            oval(2, 30, 60 - hop, 11, 0x493427, alpha: 0.12);
                            oval(0, 29, 41 - hop, 6, 0x493427, alpha: 0.09);
                        }
                        using (group(
                          0, -hop + (fallen ? 5 : 0), angle: fallen ? Min(1, cycle * 2.7) * PI * 3 : 0,
                          sx: (turn < 0 ? -1 : 1) * Max(0.64, Abs(turn))
                        ))
                        {
                            body(move, t: t, look: look, moving: false);
                        }
                    }
                }
                if (swat || drag)
                {
                    using (group(sx: mirror)) { paws(hit, drag: drag, jump: jump); }
                }
                if (move == Move.load)
                {
                    for (int i = 0; i < 8; i++)
                    {
                        var angle = (double)(i) * PI / 4 + t;
                        oval(
                          24 * mirror + 9 * Cos(angle), -27 + 9 * Sin(angle), 4.8, 4.8, ink, border: 0xffffff,
                          width: 0.65, alpha: (double)(i + 1) / 8);
                    }
                }
                if (move == Move.sleep)
                {
                    label("z", at: 6, -10 - 6 * cycle, size: 12, fill: ink);
                    label("Z", at: 15, -21 - 6 * cycle, size: 15, fill: ink);
                }
                if (move == Move.dance)
                {
                    foreach (var s in new double[] { -1, 1 })
                    {
                        using (group(sx: s))
                        {
                            foreach (var x in new double[] { 36, 40 })
                            {
                                line([x, -6, x + 4 + Sin(t * 8), 2, x, 10], ink, 1.4, curve: true);
                            }
                        }
                    }
                    label("♥", at: 20 * Cos(t), -36 + 3 * Sin(t), size: 12, fill: 0xf09e2f);
                }
                if (move == Move.dizzy)
                {
                    for (int i = 0; i < 3; i++)
                    {
                        var b = t + (double)(i) * 2.094;
                        label("✦", at: 28 * Cos(b), -32 + 6 * Sin(b), size: 14, fill: 0xf4ab00);
                    }
                }
            }
            finally { if (voice != null) { speechBubble(voice, mirror: mirror); } }
        }
    }

    public void speechBubble(VolumeCall voice, double mirror)
    {
        var scale = voice.bubbleScale;
        if (scale <= 0.02) { return; }
        double y = pet.slender || pet == Pet.bunny ? -69 : -57;
        double x = (pet.bird || pet == Pet.burger ? -8 : -24) * mirror;
        var text = pet.family == Family.cats ? "MEOW!" : pet.profile.call.ToUpperInvariant();
        using (group(x, y + Sin(voice.elapsed * 9), angle: 0.035 * mirror))
        {
            using (group(sx: scale, sy: scale))
            {
                oval(0, 0, 76, 28, 0xffffff, border: 0, width: 2.1);
                label(text, at: 0, 0, size: 16, fill: 0, weight: true);
            }
            var bottom = 14 * scale;
            oval(14 * mirror, bottom + 4, 8 * scale, 5.5 * scale, 0xffffff, border: 0, width: 1.3);
            oval(17 * mirror, bottom + 10, 4 * scale, 3.6 * scale, 0xffffff, border: 0, width: 1.2);
        }
    }

    public void callMouth(VolumeCall voice, double x, double y)
    {
        var h = 2 + 6 * voice.opening;
        oval(x, y, 10, h, 0x86172e, border: 0x37121d, width: 0.8);
        oval(x, y + h * 0.23, 6, h * 0.42, 0xff8993);
        if (voice.opening > 0.4 && !pet.bird)
        {
            foreach (var side in new double[] { -1, 1 })
            {
                var dx = x + side * 3;
                var top = y - h * 0.34;
                polygon([dx - 1, top, dx + 1, top, dx, top + 1.8], fill: 0xffffff);
            }
        }
    }

    public void paws(Strike hit, bool drag, double jump)
    {
        double center = pet.slender ? -13 : 0;
        double target = pet.slender ? -25 : -35;
        var arm = pet == Pet.redPanda ? accent : pet == Pet.hamster ? 0xf5b2bc : sheep ? 0x211d23 : (pet.bird ? shade : coat);
        foreach (var s in new double[] { -1, 1 }) if (drag || hit.uses(s))
        {
            var x = center + (pet.slender ? 11 : 13) * s;
            double y = (drag ? 17 : 12) - jump;
            double lift = drag ? 0 : hit.lift;
            double contact = drag ? 1 : hit.land;
            double tx = drag ? -17 + s * 9 : target + (hit.both ? s * 7 : 0);
            var endX = x + s * (pet.slender ? 20 : 22) * lift + (tx - x) * contact;
            var endY = 26 - (pet.slender ? 33 : 30) * lift - jump + (drag ? 4 : 14) * contact;
            double[] path = [x, y, endX, endY];
            if (style.outlined) { line(path, style.border, 13); }
            line(path, arm, 10);
            oval(x, y, 13, 13, arm);
            if (pet == Pet.hermit)
            {
                oval(endX, endY, 15, 14, coat, border: style.outlined ? style.border : null);
                line([endX - 4, endY - 5, endX, endY], shade, 1.8);
            }
        }
        if (!drag && hit.land > 0.7)
        {
            using (group(target, 40, sx: hit.land, sy: hit.land))
            {
                oval(0, 1, 41, 11, 0xffffff, border: 0xffffff, width: 1, alpha: 0.18);
                foreach (var x in new double[] { -1, 1 }) { line([x * 11, 3, x * 15, 6], ink, 1.6); }
                line([0, 6, 0, 9], ink, 1.6);
            }
        }
    }

    public void rolling(RollPose pose, double mirror, Vec look)
    {
        // Leave the contact shadow on the ground. Transform the actual body,
        // including its markings, rather than rotating a portrait in a disc.
        var tuck = pose.tuck;
        if (style.shaded) for (int i = 0; i < 5; i++)
        {
            oval(3, 31, 56 - (double)(i) * 6, 12 - (double)(i), ink, alpha: 0.031);
        }
        using (group(0, 5 + 2 * tuck, sx: mirror))
        {
            using (group(angle: pose.angle))
            {
                using (group(0, -5))
                {
                    if (pet.slender)
                    {
                        silhouette(Move.roll, t: pose.angle, moving: false, look: look, roll: pose);
                    }
                    else
                    {
                        body(Move.roll, t: pose.angle, look: look, moving: false, roll: pose);
                    }
                }
            }
        }
    }

}
