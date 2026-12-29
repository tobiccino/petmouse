namespace PetMouse;

// Coordinates in the supplied 322 × 281 reference, translated by (-209, -135).
// A white underpaint pass follows the moving parts without outlining their seams.
partial class Art
{
    public void silhouette(Move move, double t, bool moving, Vec look, RollPose? roll = null)
    {
        var lift = voice?.intensity ?? 0;
        var sit = move.seated;
        var curled = move == Move.sleep;
        var dance = move == Move.dance;
        var leap = dance ? Abs(Sin(t)) * 14 : 0;
        var stride = moving ? Sin(t) * (move == Move.run ? 1.45 : 1) : 0;
        var step = moving ? Abs(stride) * 5 : 0;
        var turn = dance ? Cos(t) : 1;
        double face =
          move.isStrike ? 1 : (sit || dance ? 0.75 : Max(0, Min(1, (0.52 - Abs(look.x)) * 1.8)));
        double rot = move == Move.dizzy ? Min(1, t * 0.44) * PI * 3 : 0;
        var tuck = roll?.tuck ?? 0;
        var back = roll?.back ?? 0;
        if (roll == null && style.shaded)
        {
            for (int i = 0; i < 9; i++)
            {
                var d = (double)(i);
                using (group(9, 32, angle: -0.27))
                {
                    oval(-4, 0, 60 - 4 * d, 24 - 1.6 * d, 0, alpha: 0.011);
                    oval(24, 0, 38 - 2 * d, 11 - d, 0, alpha: 0.007);
                    oval(-10, 4, 40 - 2 * d, 14 - d, 0, alpha: 0.006);
                }
            }
        }
        if (pet.meow) { foreach (var outline in passes) meowQuad(move, t, outline, look, tuck); return; }
        using (group(
          0, -leap - step + (curled ? 12 : 0), angle: rot + stride * 0.08,
          sx: (turn < 0 ? -1 : 1) * Max(0.55, Abs(turn)),
          sy: pet == Pet.munchkin ? 0.83 : 1
        ))
        {
            foreach (var outline in passes)
            {
                if (sit || curled)
                {
                    using var b = bezier(
                      new Vec(x: -20, y: -10),
                      [
                        [-18, -24, 9, -21, 15, 0],
              [23, 17, 23, 24, 11, 30],
              [5, 34, -10, 34, -21, 31],
              [-30, 27, -23, 14, -20, -10],
                      ]);
                    using (group(sx: curled ? 1.3 : 1, sy: curled ? 0.62 : 1))
                    {
                        double end = pet.shortTail ? 17 : (curled ? 31 : 40);
                        double[] tailPoints = [12, 23, 30, 26, end, 19 + Sin(t) * 3];
                        double tailWeight = pet == Pet.ragdoll || pet == Pet.persian || pet == Pet.wolf ? 15 : 7;
                        line(
                          tailPoints, outline ? style.border : (pet == Pet.possum ? accent : coat),
                          tailWeight + (outline ? 5 : 0), curve: true);
                        if (!outline && pet == Pet.tiger)
                        {
                            foreach (var x in new double[] { 20, 27, 34 }) { line([x, 20, x, 25], ink, 3); }
                        }
                        if (pet == Pet.lion)
                        {
                            oval(
                              end, 19 + Sin(t) * 3, outline ? 17 : 12, outline ? 15 : 10,
                              outline ? style.border : accent);
                        }
                        paint(b, outline: outline, fill: coat);
                        if (!outline && !curled)
                        {
                            if (pet == Pet.collie || pet == Pet.munchkin || pet == Pet.otter || pet == Pet.tiger || pet == Pet.wolf)
                            {
                                oval(-10, 9, 17, 28, cream);
                            }
                            if (pet == Pet.panda)
                            {
                                line([-18, 4, -15, 21], ink, 12);
                                line([1, 2, -3, 19], ink, 12);
                                oval(-17, 26, 15, 13, ink);
                                oval(6, 26, 15, 13, ink);
                            }
                            if (pet == Pet.tiger)
                            {
                                foreach (var y in new double[] { 6, 12, 18 }) { line([8, y, 16, y - 3], ink, 2.5); }
                            }
                            line([-14, 13, -14, 24, -17, 31], pet == Pet.cat ? 0x282828 : shade, 0.95, curve: true);
                            line([-2, 13, -3, 24, -6, 32], pet == Pet.cat ? 0x282828 : shade, 0.95, curve: true);
                            if (pet == Pet.bengal || pet == Pet.fold)
                            {
                                foreach (var x in new double[] { 4, 11, 18 }) { line([x, 18, x + 4, 26], accent, 3); }
                            }
                        }
                    }
                }
                else if (back <= 0.68)
                {
                    silhouetteBody(move, t: t, moving: moving, outline: outline, tuck: tuck);
                }
                double crouch = move == Move.drag ? 5 : -3 * lift;
                using (group(
                  sit ? 4 : 0, (curled ? 13 : crouch) + stride * 1.4,
                  angle: curled ? -0.24 : (sit ? 0.08 * Sin(t) : 0)
                ))
                {
                    var scale = 1 - 0.11 * tuck - 0.27 * back;
                    using (group(
                      -12 + 5 * back, -16 + 16 * tuck + 4 * back, angle: 0.27 * lift - tuck * 0.6, sx: scale,
                      sy: scale
                    ))
                    {
                        using (group(12, 16))
                        {
                            silhouetteFace(
                              move, t: t, outline: outline, front: face * (1 - tuck),
                              rear: (moving && look.y < -0.65) || back > 0.54);
                        }
                    }
                }
                if (back > 0.68)
                {
                    silhouetteBody(move, t: t, moving: false, outline: outline, tuck: tuck);
                }
            }
        }
    }
    public void silhouetteFace(
      Move move, double t, bool outline, double front = 0, bool rear = false
    )
    {
        using var shape = faceOutline();
        if (pet.round)
        {
            if (pet == Pet.lion)
            {
                using (group(-11, -11))
                {
                    frill(
                      radius: 19, fill: outline ? style.border : accent, count: 13, width: outline ? 20 : 15);
                }
            }
            if (pet == Pet.capybara)
            {
                oval(-12, -35, outline ? 22 : 17, outline ? 22 : 17, outline ? style.border : 0xff9914);
                if (!outline) { oval(-8, -42, 7, 4, 0x699638); }
            }
            foreach (var x in new double[] { -25, 3 })
            {
                double earSize = (pet == Pet.possum || pet == Pet.panda ? 16 : 11) + (outline ? 5 : 0);
                oval(
                  x, -26, earSize, earSize,
                  outline ? style.border : (pet == Pet.possum || pet == Pet.panda ? ink : shade));
            }
        }
        paint(shape, outline: outline, fill: coat);
        if (outline) { return; }
        if (pet == Pet.cat)
        {
            line([6, -16, 12, 1, -4, 6], 0x292929, 0.85, curve: true);
        }
        else
        {
            var state = c.Save(); c.SetClip(shape, CombineMode.Intersect);
            if (pet == Pet.fold || pet == Pet.bengal || pet == Pet.tiger)
            {
                var stripe = pet == Pet.tiger ? ink : accent;
                foreach (var x in new double[] { -19, -14, -9 }) { line([x, -27, x - 1, -21], stripe, 2.3); }
                line([1, -12, 7, -16], stripe, 1.9);
                line([1, -8, 7, -11], stripe, 1.9);
            }
            if (pet == Pet.bobtail || pet == Pet.jack)
            {
                oval(-25, -26, 16, 29, pet == Pet.jack ? accent : ink);
                oval(0, -20, 17, 35, accent);
            }
            if (pet == Pet.ragdoll || pet == Pet.wolf)
            {
                oval(-24, -12, 21, 25, pet == Pet.wolf ? shade : accent);
                oval(-7, -10, 17, 25, pet == Pet.wolf ? shade : accent);
            }
            if (pet == Pet.collie || pet == Pet.spitz || pet == Pet.munchkin || pet == Pet.wolf)
            {
                oval(-19, -1, 20, 11, cream);
                if (pet == Pet.collie) { polygon([-23, -25, -19, -25, -16, 0, -24, 0], fill: cream); }
            }
            if (pet == Pet.panda)
            {
                foreach (var x in new double[] { -21, -4 }) { oval(x, -8, 15, 18, 0x222029); }
            }
            if (pet == Pet.possum) { oval(-15, -8, 34, 36, 0xfff6ec); }
            if (pet is Pet.tiger or Pet.lion or Pet.otter or Pet.capybara)
            {
                oval(-21 + 9 * front, 0, 24, 13, pet == Pet.capybara ? accent : cream);
            }
            if (!pet.round && pet != Pet.fold && pet != Pet.jack)
            {
                polygon([-27, -24, -19, -37, -17, -25], fill: 0xefaca2);
                polygon([-5, -23, 0, -32, 4, -19], fill: 0xefaca2);
            }
            c.Restore(state);
        }
        if (rear && voice == null) { return; }
        front = front + (1 - front) * (voice?.intensity ?? 0);
        var ring = style.eyeColor(pet);
        foreach (var near in new bool[] { false, true })
        {
            if (move.walking && !near && front < 0.35) { continue; }
            double x =
              near ? -14.9 + front * 10 - (move.walking ? 8 * (1 - front) : 0) : -26.6 + front * 8;
            double y = near ? -4.8 - front * 2 : -8.6 + front * 1.8;
            double w = near ? 8.0 : 4.1 + front * 3.9;
            using (group(x, y, angle: (1 - front) * (near ? 0.21 : -0.1)))
            {
                if (voice != null)
                {
                    line(
                      [-3.6, 0, 0, -4.5, 3.6, 0],
                      new Pet[] { Pet.persian, Pet.bobtail, Pet.possum, Pet.tiger, Pet.lion, Pet.spitz, Pet.bengal, Pet.sphynx, Pet.fold, Pet.jack }.Contains(pet) ? ink : ring, 1.7, curve: true);
                }
                else if (move == Move.sleep || move == Move.dance)
                {
                    line([-w / 2, 0, 0, move == Move.sleep ? 3 : -3, w / 2, 0], ring, 1.4, curve: true);
                }
                else if (move == Move.dizzy)
                {
                    line([-2, -2, 2, 2], ring, 1.5);
                    line([-2, 2, 2, -2], ring, 1.5);
                }
                else
                {
                    oval(0, 0, w, 8.3, 0, border: ring, width: 1.35);
                    if (pet != Pet.cat) { oval(0.6, -1.6, 1.8, 1.8, 0xffffff); }
                }
            }
        }
        double muzzle = -21 + 9 * front;
        if (voice != null)
        {
            callMouth(voice, x: muzzle, y: -1);
        }
        else if (pet != Pet.cat)
        {
            var snout = pet.family == Family.dogs || pet.family == Family.wild;
            oval(muzzle, -1, snout ? 6 : 3, snout ? 4 : 2.1, snout && pet != Pet.possum ? ink : 0xff9294);
        }
    }

    public void silhouetteBody(Move move, double t, bool moving, bool outline, double tuck)
    {
        var stride = moving ? Sin(t) * (move == Move.run ? 1.6 : 1) : 0;
        double left = move == Move.right || move == Move.both ? -1.3 : 0;
        double right = move == Move.left || move == Move.both ? -1.3 : 0;
        double sway = moving ? Sin(t) * 4 : 1.4 * Sin(t);
        double tip = pet.shortTail ? -16 : -46;
        double x = 29 + sway;
        double[][] segments = [
          [-18, -10, -5, -16, 10, -14],
      [19, -12, 20, -14, 22, -20],
      [26, -28, x + 1, -30, x - 2, tip + 3],
      [x - 3, tip, x + 1, tip - 2, x + 2, tip + 3],
      [x + 7, tip + 17, 24, -13, 26, -4],
      [28, 7, 24, 10, 19, 16 - stride * 3],
      [10, 28 - stride * 3, 9, 18, 4, 21],
      [-5, 28 + stride * 3, -5, 33 + right * 6, -13 + stride * 3, 31 + right * 6],
      [-17, 29, -20 - stride * 3, 36 + left * 7, -25 - stride * 3, 32 + left * 7],
      [-30 - stride * 3, 29 + left * 7, -21, 22, -22, 1],
    ];
        if (tuck > 0)
        {
            // Pull the tail down the right flank, arch the spine and fold the
            // feet under the chest. Each curve corresponds to the standing pose.
            double[][] folded = [
              [-19, -12, -6, -21, 8, -17],
        [15, -15, 21, -9, 23, -3],
        [27, 4, 26, 12, 21, 19],
        [19, 21, 17, 20, 18, 18],
        [20, 14, 21, 9, 20, 4],
        [23, 10, 22, 18, 16, 22],
        [9, 27, 4, 30, -3, 28],
        [-8, 27, -11, 26, -16, 22],
        [-19, 20, -22, 18, -23, 14],
        [-25, 9, -24, 5, -22, 1],
      ];
            for (int i = 0; i < segments.Length; i++)
            {
                for (int j = 0; j < segments[i].Length; j++)
                {
                    segments[i][j] += (folded[i][j] - segments[i][j]) * tuck;
                }
            }
            if (!pet.shortTail)
            {
                var sweep = 23 * Sin(PI * tuck);
                // The tip trails the pelvis before wrapping against the flank.
                segments[2][2] += sweep;
                segments[2][4] += sweep;
                foreach (var j in new int[] { 0, 2, 4 }) { segments[3][j] += sweep; }
                segments[4][0] += sweep;
            }
        }
        using var path = bezier(new Vec(x: -22, y: 1), segments);
        paint(path, outline: outline, fill: coat);
        if (outline) { return; }
        using (group())
        {
            c.SetClip(path, CombineMode.Intersect);
            if (pet == Pet.fold || pet == Pet.bengal || pet == Pet.tiger)
            {
                var stripe = pet == Pet.tiger ? ink : accent;
                foreach (var i in new double[] { 0, 1, 2, 3 })
                {
                    line([18, -18 - i * 6, 36, -14 - i * 6], stripe, 2.4);
                    if (pet == Pet.bengal)
                    {
                        oval(11 + i * 2, 4 - i * 5, 4, 4, accent);
                    }
                    else
                    {
                        line([8, i * 5 - 8, 22, i * 5 - 5], stripe, 2.5);
                    }
                }
            }
            if (pet == Pet.bobtail || pet == Pet.jack) { oval(14, -9, 24, 20, accent); }
            if (pet == Pet.ragdoll) { line([24, -5, 28, -44], accent, 14); }
            if (pet == Pet.possum) { line([24, -5, 28, -44], accent, 14); }
            if (pet == Pet.panda)
            {
                oval(16, 18, 21, 24, ink);
                oval(-17, 28, 34, 32, ink);
            }
            if (pet == Pet.munchkin || pet == Pet.collie) { oval(-20, 20, 24, 35, cream); }
        }
        if (pet == Pet.lion) { oval(segments[3][4], segments[3][5] + 2, 11, 13, accent); }
    }
}
