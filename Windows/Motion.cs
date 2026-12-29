namespace PetMouse;

record struct Vec(double x, double y)
{
    public double length => Sqrt(x * x + y * y);
    public static Vec operator +(Vec a, Vec b) => new(a.x + b.x, a.y + b.y);
    public static Vec operator -(Vec a, Vec b) => new(a.x - b.x, a.y - b.y);
    public static Vec operator *(Vec a, double b) => new(a.x * b, a.y * b);
    public Vec clamped(Bounds to) => new(Min(Max(x, to.minX), to.maxX), Min(Max(y, to.minY), to.maxY));
}
record struct Bounds(double minX, double minY, double maxX, double maxY)
{
    public double width => maxX - minX;
    public double midX => (minX + maxX) / 2;
    public Bounds inset(double d) => new(minX + d, minY + d, maxX - d, maxY - d);
}
class RollPose
{
    public readonly double angle, tuck, back;
    public RollPose(double phase, bool reverse = false, double? ramp = null)
    {
        double u = phase - Floor(phase), travel = u - .5 * Sin(2 * PI * u) / (2 * PI);
        angle = (reverse ? 1 : -1) * 2 * PI * travel;
        double amount = Clamp((ramp ?? Min(u, 1 - u)) / .32, 0, 1);
        tuck = amount * amount * (3 - 2 * amount);
        back = Min(1, (1 - Cos(angle)) * .5 * (1 - .66 * Sin(angle)));
    }
}
struct ShakeDetector
{
    Vec stroke;
    double quiet, time, distance;
    int turns;
    public Move? sample(Vec delta, double dt)
    {
        quiet = delta.length < 1 ? quiet + dt : 0;
        time += dt;
        if (quiet > .2 || time > .95) this = default;
        if (delta.length < 1) return null;
        if (stroke.x * delta.x + stroke.y * delta.y < -.65 * stroke.length * delta.length && stroke.length >= 14)
        {
            distance += stroke.length; turns++; stroke = default;
        }
        stroke += delta;
        if (turns < 4) return null;
        bool hard = distance >= 330 || distance > 180 && distance / Max(time, .01) > 1000;
        this = default;
        return hard ? Move.dizzy : Move.dance;
    }
}

class Motion(Vec start)
{
    public Vec position = start, look;
    Vec target = start, heading, recentTravel;
    int buttons;
    double elapsed, still, rollUntil, rollRamp, speed, previousStep, walkSpeed, runRemaining, stridePhase;
    public double stepAmount = 1;
    public bool moving;
    bool reverseRoll, standingAfterWalk, previewing;
    ShakeDetector shake;
    public Move move;
    public Move displayMove => standingAfterWalk && move == Move.idle ? Move.walk : move;
    public double phase => displayMove.walking ? stridePhase : elapsed / move.duration;
    public Vec travelDirection => !displayMove.walking ? look : previewing || heading.length < .1 ? new(-1, 0) : heading;
    public RollPose? rollPose => move == Move.roll ? new(phase, reverseRoll, rollRamp / Move.roll.duration) : null;
    public void play(Move next, bool preview = false)
    {
        standingAfterWalk = false;
        stepAmount = 1;
        if (next != move || next != Move.roll || preview || previewing) { elapsed = 0; }
        if (!next.walking) { runRemaining = 0; }
        if (next.walking && !move.walking) { stridePhase = 0; }
        if (next == Move.roll)
        {
            if (elapsed == 0)
            {
                reverseRoll = false;
                rollRamp = 0;
            }
            rollUntil = Ceiling(elapsed / next.duration + 0.30) * next.duration;
        }
        move = next;
        previewing = preview;
        shake = new ShakeDetector();
        still = preview && next == Move.sleep ? 3.6 : 0;
    }

    public void scroll(double dx, double dy)
    {
        var delta = Abs(dy) >= Abs(dx) ? dy : dx;
        if (Abs(delta) <= 0.1) { return; }
        var reverse = delta > 0;
        if (move == Move.roll && !previewing && reverse != reverseRoll)
        {
            // Traverse the current pose backwards instead of snapping to frame zero.
            elapsed = Max(0, rollUntil - elapsed);
        }
        play(Move.roll);
        reverseRoll = reverse;
    }

    public void transition(Move next)
    {
        if (move != next)
        {
            if (next.walking && !displayMove.walking) { stridePhase = 0; }
            standingAfterWalk = next == Move.idle && move.walking;
            if (standingAfterWalk) { stepAmount = 0; }
            move = next;
            elapsed = 0;
        }
    }

    public void steer(Vec delta, double dt)
    {
        // Quantized diagonal travel often arrives as alternating one-point
        // horizontal and vertical events. Steer by their resultant, not each one.
        recentTravel = recentTravel * Exp(-dt / 0.085) + delta;
        if (runRemaining > 0)
        {
            if (delta.length <= 0) { return; }
            var unit = delta * (1 / delta.length);
            var turn = heading.x * unit.x + heading.y * unit.y;
            heading = turn <= 0 ? unit : heading + (unit - heading) * (1 - Exp(-dt * 24));
            heading = heading * (1 / Max(0.001, heading.length));
            return;
        }
        if (recentTravel.length <= 0.4) { return; }
        var desired = recentTravel * (1 / recentTravel.length);
        if (heading.length < 0.1 || !displayMove.walking)
        {
            heading = desired;
            return;
        }
        var dot = heading.x * desired.x + heading.y * desired.y;
        var cross = heading.x * desired.y - heading.y * desired.x;
        var arc = Atan2(cross, dot);
        var limit = dt * 11;
        var rotation = Min(limit, Max(-limit, arc * (1 - Exp(-dt * 16))));
        var angle = Atan2(heading.y, heading.x) + rotation;
        heading = new Vec(x: Cos(angle), y: Sin(angle));
    }

    /// Allow a moving target to carry the pet with it. A single jump still
    /// gets a bounded chase; two consecutive samples establish a sweep.
    public double runStep(double gap, double travel, double dt, double size)
    {
        var chase = Max(2300, size * 23) * dt;
        var carry = Min(travel, previousStep * 2);
        if (carry == 0)
        {
            return Min(chase, gap * (1 - Exp(-dt * 20)));
        }
        // At constant velocity this filter trails by 26 ms regardless of FPS.
        // Bound the extra distance beyond the pet's normal hotspot offset.
        var follow = gap * dt / (dt + 0.026);
        return Min(chase + 2 * carry, Max(follow, gap - 55));
    }

    public void react(
      Vec delta, double dt, int pressed, int down, bool dragging, Settings disabled
    )
    {
        // A click interrupts any animation. Repeating it repeats that paw, not both.
        if (dragging && (down & 1) != 0 && !disabled.Off(Move.drag))
        {
            if (move != Move.drag || previewing) { play(Move.drag); }
            return;
        }
        if (pressed != 0)
        {
            Move strike = (pressed & 4) != 0 ? Move.both : ((pressed & 1) != 0 ? Move.left : Move.right);
            if (!disabled.Off(strike))
            {
                play(strike);
                return;
            }
        }
        if (move == Move.load) { return; }
        if (previewing)
        {
            var duration = move == Move.run ? 3 * move.duration : move.duration;
            if (elapsed < duration && !((move == Move.sleep || move.walking) && delta.length > 0)) { return; }
            previewing = false;
        }
        if (move.isStrike && phase < 1) { return; }
        if (move == Move.roll && elapsed < rollUntil) { return; }
        if ((move == Move.call || move == Move.dance || move == Move.dizzy) && phase < 1) { return; }
        if (move == Move.wake && phase < 1 && runRemaining == 0) { return; }
        if (down == 0 && shake.sample(delta, dt) is Move reaction && !disabled.Off(reaction))
        {
            play(reaction);
            return;
        }
        if (still == 0 && (move == Move.sleep || move == Move.lie) && runRemaining == 0)
        {
            play(Move.wake);
        }
        else if (still >= 3.6)
        {
            transition(Move.sleep);
        }
        else if (still >= 3.6 - Move.lie.duration)
        {
            transition(Move.lie);
        }
        else if (still >= 1.2)
        {
            transition(Move.sit);
        }
        else if (disabled.Off(Move.walk))
        {
            transition(Move.idle);
            standingAfterWalk = false;
        }
        else if (runRemaining > 0)
        {
            transition(Move.run);
        }
        else if (delta.length > 0 || (move == Move.walk && still < 0.36) || (moving && move == Move.run && still < 0.4))
        {
            transition(Move.walk);
        }
        else
        {
            transition(Move.idle);
        }
    }

    public void update(
      double dt, Vec pointer, int down, Bounds bounds, double size,
      Pet pet, int press, bool dragging, bool vocalizing,
      Settings disabled
    )
    {
        var delta = pointer - target;
        target = pointer;
        elapsed += dt;
        if (move == Move.roll)
        {
            rollRamp = Min(rollRamp + dt, Max(0, rollUntil - elapsed));
        }
        speed += (delta.length / Max(dt, 0.001) - speed) * (1 - Exp(-dt * 17));
        still = delta.length > 0 || down != 0 ? 0 : still + dt;
        // Let the feet settle normally during a call, but don't sit or fall asleep.
        if (vocalizing || disabled.Off(Move.sleep)) { still = Min(0.4, still); }
        // Follow the path of motion, not the diagonal from the pet to its hotspot.
        // Keep a fast flick visible for at least one complete gallop.
        runRemaining = Max(0, runRemaining - dt);
        if (delta.length > 0)
        {
            if (speed > (move == Move.run ? 185 : 260) || delta.length > size * 0.5)
            {
                runRemaining = Move.run.duration;
            }
        }
        steer(delta: delta, dt: dt);
        walkSpeed += (Min(speed, 220) - walkSpeed) * (1 - Exp(-dt * 10));
        var pressed = press != 0 ? press : (down & ~buttons);
        buttons = down;
        react(
          delta: delta, dt: dt, pressed: pressed, down: down, dragging: dragging, disabled: disabled);

        double side = pointer.x < bounds.midX ? 1 : -1;
        double vertical = pointer.y < bounds.minY + size ? 1 : -1;
        double offset = move == Move.drag ? 0.17 : (pet.slender ? 0.25 : 0.43);
        double rise = move == Move.drag ? 0.28 : (pet.slender ? 0.41 : offset);
        var goal = pointer + new Vec(x: side * size * offset, y: vertical * size * rise);
        // Retain the current side of the pointer until it approaches an edge.
        if (displayMove == Move.walk && heading.length > 0.1)
        {
            // Blend around the pointer near an edge instead of jumping from one
            // side to the other when a single pixel crosses a threshold.
            var clearance = Min(pointer.x - bounds.minX, bounds.maxX - pointer.x);
            var edge = Min(1, Max(0, 1.35 - clearance / size));
            var top = Min(1, Max(0, 1.5 - (pointer.y - bounds.minY) / size));
            goal.x = pointer.x + (side * edge - heading.x * (1 - edge)) * size * offset;
            goal.y = pointer.y + (2 * top - 1) * size * rise;
        }
        else if (move == Move.run && heading.length > 0.1 && Abs(pointer.x - bounds.midX) < bounds.width * 0.44)
        {
            goal.x = pointer.x - heading.x * size * 0.35;
        }
        else if (Abs(pointer.x - bounds.midX) < bounds.width * 0.39)
        {
            goal.x = pointer.x + (position.x < pointer.x ? -1 : 1) * size * offset;
        }
        var safeArea = bounds.inset(size * 0.49);
        if (vocalizing)
        {
            safeArea.minY += size * 0.36;

        }
        var gap = goal.clamped(to: safeArea) - position;
        // Bound catch-up speed so a long sweep is a chase, not a teleport.
        var chasing = move.walking && gap.length > size * 0.85 && speed > 130;
        if (chasing && !previewing)
        {
            runRemaining = Max(runRemaining, 0.14);
            transition(Move.run);
        }
        if (move.walking)
        {
            var pace = Min(1, walkSpeed / 180);
            var cadence = move == Move.run ? Min(1.24, 1 + speed / 7200) : 0.78 + 0.62 * pace;
            if (move == Move.walk && !previewing)
            {
                var fade = Min(1, Max(0, (still - 0.16) / 0.20));
                var effort = (0.55 + 0.45 * pace) * (1 - fade * fade * (3 - 2 * fade));
                stepAmount += (effort - stepAmount) * (1 - Exp(-dt * 28));
            }
            else
            {
                stepAmount = 1;
            }
            stridePhase = (stridePhase + dt * cadence / move.duration) % 1;
        }
        moving = gap.length > 3;
        if (move == Move.run && gap.length > 0)
        {
            var step = runStep(gap: gap.length, travel: delta.length, dt: dt, size: size);
            position = position + gap * (step / gap.length);
        }
        else
        {
            double response = move == Move.drag ? 55 : (move.isStrike ? 31 : 13);
            position = position + gap * (1 - Exp(-dt * response));
        }
        // A trackpad can report less often than the render loop.
        if (delta.length > 0)
        {
            previousStep = delta.length;
        }
        else if (still >= 0.05 || down != 0)
        {
            previousStep = 0;
        }
        var gaze = pointer - position;
        look = look + (gaze * (1 / Max(8, gaze.length)) - look) * (1 - Exp(-dt * 20));
    }
}
