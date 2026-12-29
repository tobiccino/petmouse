import { Move as M } from "./catalog.js";
import { rollPose } from "./art.js";
const { PI, abs, atan2, cos, sin, hypot, min, max, exp } = Math;
const clamp = (v, lo = 0, hi = 1) => max(lo, min(hi, v));
const mix = (a, b, t) => a + (b - a) * t;

// Time is in seconds and all distances are in logical display pixels.
export class Motion {
  move = M.idle;
  elapsed = 0;
  still = 0;
  speed = 0;
  runLeft = 0;
  stride = 0;
  effort = 0;
  planted = false;
  tx = 0;
  ty = 0;
  hx = 0;
  hy = 0;
  vx = 0;
  vy = 0;
  lx = -0.5;
  ly = 0.25;
  preview = false;
  previous = 0;
  rollEnd = 0;
  reverse = false;
  ramp = 0;
  strokeX = 0;
  strokeY = 0;
  shakeAge = 0;
  quiet = 0;
  turns = 0;
  distance = 0;
  constructor(x, y) {
    this.x = this.tx = x;
    this.y = this.ty = y;
  }
  get pose() {
    return this.planted && this.move === M.idle ? M.walk : this.move;
  }
  get phase() {
    return this.pose.walking ? this.stride : this.elapsed / this.move.duration;
  }
  get look() {
    return this.pose.walking
      ? this.preview || !this.hasHeading
        ? { x: -1, y: 0 }
        : { x: this.hx, y: this.hy }
      : { x: this.lx, y: this.ly };
  }
  get roll() {
    return this.move === M.roll
      ? rollPose(this.phase, this.reverse, this.ramp / M.roll.duration)
      : null;
  }
  get hasHeading() {
    return hypot(this.hx, this.hy) > 0.1;
  }
  change(next, force = false) {
    if (this.move === next && !force) return;
    if (next.walking && !this.pose.walking) this.stride = 0;
    this.planted = !force && next === M.idle && this.move.walking;
    this.effort = this.planted ? 0 : 1;
    this.elapsed = 0;
    this.move = next;
    this.preview = false;
  }
  play(move, preview = false) {
    this.change(move, true);
    this.preview = preview;
    this.still = preview && move === M.sleep ? 3.6 : 0;
    this.runLeft = 0;
    this.resetShake();
    if (move === M.roll) {
      this.reverse = false;
      this.ramp = 0;
      this.rollEnd = move.duration;
    }
  }
  scroll(delta) {
    if (!delta) return;
    if (this.move !== M.roll || this.preview) this.play(M.roll);
    else if (this.reverse !== delta > 0)
      this.elapsed = max(0, this.rollEnd - this.elapsed);
    this.reverse = delta > 0;
    this.rollEnd = Math.ceil(this.phase + 0.3) * M.roll.duration;
  }
  resetShake() {
    this.strokeX =
      this.strokeY =
      this.shakeAge =
      this.quiet =
      this.turns =
      this.distance =
        0;
  }
  shake(dx, dy, dt) {
    const len = hypot(dx, dy);
    this.quiet = len < 1 ? this.quiet + dt : 0;
    this.shakeAge += dt;
    if (this.quiet > 0.2 || this.shakeAge > 0.95) this.resetShake();
    if (len < 1) return;
    const stroke = hypot(this.strokeX, this.strokeY);
    if (
      stroke >= 14 &&
      dx * this.strokeX + dy * this.strokeY < -0.65 * len * stroke
    ) {
      this.distance += stroke;
      this.turns++;
      this.strokeX = this.strokeY = 0;
    }
    this.strokeX += dx;
    this.strokeY += dy;
    if (this.turns < 4) return;
    const hard =
      this.distance >= 330 ||
      (this.distance > 180 && this.distance / max(0.01, this.shakeAge) > 1000);
    this.resetShake();
    return hard ? M.dizzy : M.dance;
  }
  react(dt, dx, dy, pressed, down, drag, off) {
    const m = this.move;
    if (drag && down & 1 && !off(M.drag)) {
      if (m !== M.drag) this.play(M.drag);
      return;
    }
    if (pressed) {
      const hit = pressed & 4 ? M.both : pressed & 1 ? M.left : M.right;
      if (!off(hit)) {
        this.play(hit);
        return;
      }
    }
    if (m === M.load) return;
    if (
      this.preview &&
      this.elapsed < m.duration * (m === M.run ? 3 : 1) &&
      !((m === M.sleep || m.walking) && (dx || dy))
    )
      return;
    this.preview = false;
    if (m === M.roll && this.elapsed < this.rollEnd) return;
    if (
      this.phase < 1 &&
      (m.isStrike ||
        m === M.dance ||
        m === M.dizzy ||
        (m === M.wake && !this.runLeft))
    )
      return;
    const reaction = !down && this.shake(dx, dy, dt);
    if (reaction && !off(reaction)) {
      this.play(reaction);
      return;
    }
    if (!this.still && (m === M.sleep || m === M.lie) && !this.runLeft)
      this.play(M.wake);
    else if (this.still >= 3.6) this.change(M.sleep);
    else if (this.still >= 3.6 - M.lie.duration) this.change(M.lie);
    else if (this.still >= 1.2) this.change(M.sit);
    else if (off(M.walk)) {
      this.change(M.idle);
      this.planted = false;
    } else if (this.runLeft > 0) this.change(M.run);
    else if (
      dx ||
      dy ||
      (m === M.walk && this.still < 0.36) ||
      (m === M.run && this.moving && this.still < 0.4)
    )
      this.change(M.walk);
    else this.change(M.idle);
  }
  step(dt, input, pet, config, w, h, calling = false) {
    const { x, y, buttons = 0, press = 0, wheel = 0, drag = false } = input;
    const size = config.size,
      off = (m) => config.disabled.includes(m.gesture);
    const dx = x - this.tx,
      dy = y - this.ty,
      len = hypot(dx, dy);
    this.tx = x;
    this.ty = y;
    if (off(this.move) && this.move !== M.idle) this.play(M.idle);
    if (wheel && !(buttons & 3) && !off(M.roll)) this.scroll(wheel);
    this.elapsed += dt;
    if (this.move === M.roll)
      this.ramp = min(this.ramp + dt, max(0, this.rollEnd - this.elapsed));
    this.speed = mix(this.speed, len / max(dt, 0.001), 1 - exp(-dt * 17));
    this.still = len || buttons ? 0 : this.still + dt;
    if (calling || off(M.sleep)) this.still = min(0.4, this.still);
    this.runLeft = max(0, this.runLeft - dt);
    if (
      len &&
      (this.speed > (this.move === M.run ? 185 : 260) || len > size * 0.5)
    )
      this.runLeft = M.run.duration;
    // Average quantized trackpad steps, but respond immediately to a fast reversal.
    this.vx = this.vx * exp(-dt / 0.085) + dx;
    this.vy = this.vy * exp(-dt / 0.085) + dy;
    const ax = this.runLeft ? dx : this.vx,
      ay = this.runLeft ? dy : this.vy;
    if (hypot(ax, ay) > 0.4) {
      const angle = atan2(ay, ax),
        old = atan2(this.hy, this.hx);
      const arc = atan2(sin(angle - old), cos(angle - old));
      const turn =
        !this.hasHeading ||
        !this.pose.walking ||
        (this.runLeft && abs(arc) > PI / 2)
          ? angle
          : old +
            clamp(
              arc * (1 - exp(-dt * (this.runLeft ? 24 : 16))),
              -dt * 11,
              dt * 11,
            );
      this.hx = cos(turn);
      this.hy = sin(turn);
    }
    this.react(dt, dx, dy, press, buttons, drag, off);
    const side = x < w / 2 ? 1 : -1,
      offX = size * (this.move === M.drag ? 0.17 : pet.slender ? 0.25 : 0.43),
      rise = size * (this.move === M.drag ? 0.28 : pet.slender ? 0.41 : 0.43);
    let gx = x + side * offX,
      gy = y + (y < size ? rise : -rise);
    if (this.pose === M.walk && this.hasHeading) {
      const edge = clamp(1.35 - min(x, w - x) / size);
      gx = x + mix(-this.hx, side, edge) * offX;
      gy = y + (2 * clamp(1.5 - y / size) - 1) * rise;
    } else if (
      this.move === M.run &&
      this.hasHeading &&
      abs(x - w / 2) < w * 0.44
    )
      gx = x - this.hx * size * 0.35;
    else if (abs(x - w / 2) < w * 0.39) gx = x + (this.x < x ? -1 : 1) * offX;
    const gapX = clamp(gx, 0.49 * size, w - 0.49 * size) - this.x,
      gapY =
        clamp(gy, (calling ? 0.86 : 0.49) * size, h - 0.49 * size) - this.y;
    const gap = hypot(gapX, gapY);
    if (
      this.move.walking &&
      gap > size * 0.85 &&
      this.speed > 130 &&
      !this.preview
    ) {
      this.runLeft = max(this.runLeft, 0.14);
      this.change(M.run);
    }
    this.moving = gap > 3;
    let step =
      gap *
      (1 -
        exp(-dt * (this.move === M.drag ? 55 : this.move.isStrike ? 31 : 13)));
    if (this.move === M.run) {
      const limit = max(2300, size * 23) * dt,
        carry = min(len, this.previous * 2);
      step = carry
        ? min(limit + 2 * carry, max((gap * dt) / (dt + 0.026), gap - 55))
        : min(limit, gap * (1 - exp(-dt * 20)));
    }
    if (gap) {
      this.x += (gapX * step) / gap;
      this.y += (gapY * step) / gap;
    }
    if (this.move.walking) {
      const run = this.move === M.run,
        fade = clamp((this.still - 0.16) / 0.2);
      this.effort =
        this.preview || run
          ? 1
          : mix(
              this.effort,
              (0.55 + 0.45 * min(1, this.speed / 180)) *
                (1 - fade * fade * (3 - 2 * fade)),
              1 - exp(-dt * 28),
            );
      const stride = this.preview
        ? dt / this.move.duration
        : min(dt * (run ? 5.2 : 3.05), step / (size * (run ? 0.88 : 0.55)));
      this.stride = (this.stride + stride) % 1;
    }
    if (len) this.previous = len;
    else if (this.still >= 0.05 || buttons) this.previous = 0;
    const gaze = max(8, hypot(x - this.x, y - this.y));
    this.lx = mix(this.lx, (x - this.x) / gaze, 1 - exp(-dt * 20));
    this.ly = mix(this.ly, (y - this.y) / gaze, 1 - exp(-dt * 20));
  }
}
