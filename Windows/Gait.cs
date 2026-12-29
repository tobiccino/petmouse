namespace PetMouse;

class Gait
{
    public bool running;
    public double time, lift, effort;
    public Vec direction, hip, shoulder;
    public Gait(bool running, double time, Vec heading, double effort)
    {
        double t = time;
        this.effort = running ? 1 : effort;
        this.running = running;
        this.time = t;
        var unit = heading.length < 0.1 ? new Vec(x: -1, y: 0) : heading * (1 / heading.length);
        direction = new Vec(x: -Abs(unit.x), y: unit.y * 0.61);
        double reach = running ? 15 + 6 * Sin(t) : 13 + effort * 0.7 * Cos(2 * t);
        lift = running ? 8 * Pow(Sin(t), 2) : effort * (1 - Cos(2 * t));
        var bounce = running ? 3 * Cos(t) : effort * 1.2 * Sin(t * 2);
        var middle = new Vec(x: 0, y: 6 - lift);
        shoulder = middle + direction * reach + new Vec(x: 0, y: -bounce);
        hip = middle - direction * reach + new Vec(x: 0, y: bounce);
    }


    public record Leg(Vec joint, Vec knee, Vec paw);
    public Leg leg(bool front, bool near)
    {
        double side = near ? 1 : -1;
        double axis = front ? 1 : -1;
        var joint = (front ? shoulder : hip) + new Vec(x: direction.y * side * 9, y: side * 1.6);
        if (!running)
        {
            // Alternate the planted paw and the lifted paw. Stagger the hind
            // foot slightly behind its diagonal partner for a four-beat walk.
            var beat = time / (2 * PI) + (near == front ? 0 : 0.5) + (front ? 0 : 0.12);
            var u = beat - Floor(beat);
            double planted = 0.59;
            var swing = Max(0, (u - planted) / (1 - planted));
            var step = u < planted ? 1 - 2 * u / planted : 2 * swing * swing * (3 - 2 * swing) - 1;
            var raise = Pow(Sin(PI * swing), 2) * effort;
            var forward = direction * (11 * effort * step);
            var paw = new Vec(
              x: joint.x + forward.x,
              y: 26 + side * 1.5 + direction.y * axis * 10 + forward.y - raise * 7);
            var knee = (joint + paw) * 0.5 - direction * (axis * (2 + 5 * raise));
            return new Leg(joint: joint, knee: knee, paw: paw);
        }
        else
        {
            var angle = time + 0.26 * side - 0.23 * axis;
            var swing = axis * (4 + 20 * Sin(angle));
            var fold = Max(0, -Cos(angle) * axis);
            var ground = 25 + side * 2 - lift - fold * 9;
            var forward = direction * swing;
            var paw = new Vec(
              x: joint.x + forward.x,
              y: ground + direction.y * axis * 13 + forward.y * 0.68);
            var knee = (joint + paw) * 0.5 - direction * (axis * (4 + 4 * fold));
            return new Leg(joint: joint, knee: knee, paw: paw);
        }
    }
}


partial class Art
{
    public void drawStride(Gait gait, bool outline)
    {
        var head =
          gait.shoulder + new Vec(x: 5 * gait.direction.x, y: (gait.running ? -15 : -18) + 5 * gait.direction.y);
        var away = gait.direction.y < -0.40;
        var fill = outline ? style.border : coat;
        double extra = outline ? 4.6 : 0;
        var axis = gait.direction;
        var hip = gait.hip;
        var shoulder = gait.shoulder;
        var longFur = pet == Pet.wolf || pet == Pet.persian || pet == Pet.ragdoll;
        double tailLength = pet.shortTail ? 8 : (gait.running ? 33 : 16);
        double tailLift = pet.shortTail ? 5 : (gait.running ? 12 : 39);
        var sway = Sin(gait.time - 0.9) * gait.effort;
        var tip =
          hip - axis * tailLength + new Vec(
            x: (gait.running ? axis.y * 7 : 4) * sway, y: -tailLift + (gait.running ? 7 : 2) * sway);

        void tail()
        {
            if (pet.meow)
            {
                using (group(hip.x, hip.y, angle: Atan2(-axis.y, -axis.x) - 0.3, sx: 1 - Abs(axis.y) * 0.55)) meowTail(6.5 * sway, outline);
                return;
            }
            var color = pet == Pet.possum || pet == Pet.ragdoll ? accent : coat;
            double width = longFur ? 12 : (pet.shortTail ? 10 : 5);
            var bend =
              (hip + tip) * 0.5 + new Vec(x: -axis.x * (gait.running ? 4 : 11), y: 5 * Cos(gait.time) * gait.effort);
            double[] path = [hip.x, hip.y, bend.x, bend.y, tip.x, tip.y];
            if (away && !outline)
            {
                line(path, pet == Pet.cat ? 0x252525 : shade, width + 1.4, curve: true);
            }
            line(path, outline ? style.border : color, width + extra, curve: true);
            if (pet == Pet.lion) { oval(tip.x, tip.y, 10 + extra, 12 + extra, outline ? fill : accent); }
            if (!outline && (pet == Pet.tiger || pet == Pet.fold || pet == Pet.bengal))
            {
                foreach (var u in new double[] { 0.44, 0.65, 0.86 })
                {
                    var p = hip * ((1 - u) * (1 - u)) + bend * (2 * u * (1 - u)) + tip * (u * u);
                    oval(p.x, p.y, 5, 5, ink);
                }
            }
        }

        void legs(bool near)
        {
            foreach (var front in new bool[] { false, true })
            {
                var leg = gait.leg(front: front, near: near);
                var footColor = pet == Pet.redPanda ? accent : pet == Pet.panda ? ink : (near ? coat : shade);
                var color = outline ? fill : footColor;
                line([leg.joint.x, leg.joint.y, leg.knee.x, leg.knee.y], color, 14 + extra);
                line([leg.knee.x, leg.knee.y, leg.paw.x, leg.paw.y], color, 10 + extra);
                oval(leg.paw.x, leg.paw.y, 12 + extra, 10 + extra, pet.meow && !outline ? (pet == Pet.fox ? 0x42281f : accent) : color);
            }
        }

        if (!away) { tail(); }
        legs(near: false);
        double width = (pet.round || longFur) ? 31 : 25;
        var arch =
          (shoulder + hip) * 0.5 + new Vec(x: 0, y: gait.running ? -4 + 5 * Sin(gait.time) : -2);
        line([shoulder.x, shoulder.y, arch.x, arch.y, hip.x, hip.y], fill, width + extra, curve: true);
        oval(hip.x, hip.y, width + extra, width + extra, fill);
        if (!outline)
        {
            using (group(arch.x, arch.y))
            {
                switch (pet)
                {
                    case Pet.redPanda: oval(0, 6, 26, 11, accent); break;
                    case Pet.corgi: case Pet.shiba: case Pet.fox: oval(-5, 4, 17, 16, accent); break;
                    case Pet.tiger:
                    case Pet.bengal:
                    case Pet.fold:
                        foreach (var x in new double[] { -6, 0, 6 }) { line([x, -8, x + 2, 0], pet == Pet.tiger ? ink : accent, 3); }
                        break;
                    case Pet.bobtail: case Pet.jack: oval(2, -3, 13, 13, accent); break;
                    case Pet.collie: case Pet.munchkin: oval(-3, 6, 18, 9, cream); break;
                    default: break;
                }
            }
        }
        legs(near: true);
        if (away) { tail(); }
        var profile = Min(1, Abs(axis.x) * 1.25);
        var widthScale = 1 - 0.16 * profile;
        var lift = voice?.intensity ?? 0;
        using (group(
          head.x, head.y - 3 * lift, angle: 0.28 * lift - gait.direction.y * 0.22, sx: widthScale,
          sy: 0.9
        ))
        {
            if (pet.meow) { meowHead(gait.running ? Move.run : Move.walk, gait.time, outline, away && voice == null); return; }
            using (group(12, 16))
            {
                silhouetteFace(
                  gait.running ? Move.run : Move.walk, t: gait.time, outline: outline,
                  front: 1 - profile, rear: away);
            }
        }
    }

    public void locomotion(Move move, double t, Vec heading, double effort)
    {
        var gait = new Gait(running: move == Move.run, time: t, heading: heading, effort: effort);
        var breadth = 36 + Abs(gait.direction.x) * (gait.running ? 45 : 24);
        if (style.shaded) for (int i = 0; i < 5; i++)
        {
            var v = (double)(i);
            oval(0, 31, breadth - v * 5, 13 - v * 2, 0, alpha: 0.033 - gait.lift * 0.0017);
        }
        if (pet.meow && !pet.slender) body(move, t, heading, true, effort: effort);
        else if (pet.slender)
        {
            using (group(0, (pet == Pet.munchkin || pet == Pet.corgi) ? 5 : 0, sy: (pet == Pet.munchkin || pet == Pet.corgi) ? 0.83 : 1))
            {
                foreach (var outline in passes) { drawStride(gait, outline: outline); }
            }
        }
        else
        {
            double tilt = gait.running ? 0.10 * Cos(t) : 0.04 * Cos(t) * effort;
            using (group(0, -gait.lift, angle: tilt, sx: 1 + (gait.running ? 0.13 * Sin(t) : 0)))
            {
                body(move, t: t, look: heading, moving: true, effort: effort);
            }
        }
    }
}
