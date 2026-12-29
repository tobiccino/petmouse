// PetMouse vector poses. Six designs adapted from Lergo55/meow-cursor (MIT).
import { Pet, Move, styleFor, hex } from "./catalog.js";
const { PI, abs, min, max, atan2, sin, cos, floor, pow, hypot } = Math;
const vec = (x, y) => ({ x, y }),
  plus = (a, b) => vec(a.x + b.x, a.y + b.y),
  offset = (a, b, n) => vec(a.x + n * b.x, a.y + n * b.y),
  mid = (a, b) => vec((a.x + b.x) / 2, (a.y + b.y) / 2);
const blend = (a, b, c, u) =>
  offset(
    offset(offset(vec(0, 0), a, (1 - u) ** 2), b, 2 * u * (1 - u)),
    c,
    u * u,
  );
function gaitFor(running, time, heading, effort) {
  const t = time,
    len = hypot(heading.x, heading.y);
  const direction =
    len < 0.1
      ? vec(-1, 0)
      : vec(-abs(heading.x) / len, (0.61 * heading.y) / len);
  if (running) effort = 1;
  const reach = running ? 15 + 6 * sin(t) : 13 + effort * 0.7 * cos(2 * t);
  const lift = running ? 8 * sin(t) ** 2 : effort * (1 - cos(2 * t));
  const bounce = running ? 3 * cos(t) : effort * 1.2 * sin(t * 2);
  const shoulder = offset(vec(0, 6 - lift - bounce), direction, reach),
    hip = offset(vec(0, 6 - lift + bounce), direction, -reach);
  function leg(front, near) {
    const side = near ? 1 : -1,
      axis = front ? 1 : -1,
      joint = plus(
        front ? shoulder : hip,
        vec(direction.y * side * 9, side * 1.6),
      );
    const angle = time + 0.26 * side - 0.23 * axis,
      beat = time / (2 * PI) + (near === front ? 0 : 0.5) + (front ? 0 : 0.12);
    const u = beat - floor(beat),
      swing = max(0, (u - 0.59) / 0.41),
      step =
        u < 0.59 ? 1 - (2 * u) / 0.59 : 2 * swing * swing * (3 - 2 * swing) - 1;
    const raise = running
      ? max(0, -cos(angle) * axis)
      : sin(PI * swing) ** 2 * effort;
    const stride = running ? axis * (4 + 20 * sin(angle)) : 11 * effort * step;
    const paw = vec(
      joint.x + direction.x * stride,
      running
        ? 25 +
            side * 2 -
            lift -
            raise * 9 +
            direction.y * (axis * 13 + stride * 0.68)
        : 26 + side * 1.5 + direction.y * (axis * 10 + stride) - raise * 7,
    );
    const knee = offset(
      mid(joint, paw),
      direction,
      -axis * (running ? 4 + 4 * raise : 2 + 5 * raise),
    );
    return { joint, knee, paw };
  }
  return { running, time, direction, lift, effort, shoulder, hip, leg };
}
function strike(progress, move) {
  const smooth = (a, b) => {
    const u = max(0, min(1, (progress - a) / (b - a)));
    return u * u * (3 - 2 * u);
  };
  const both = move === Move.both;
  return {
    both,
    lift: smooth(0, 0.22) * (1 - smooth(0.27, 0.52)),
    land: smooth(0.27, 0.53) * (1 - smooth(0.7, 1)),
    uses: (s) =>
      both || (move === Move.left && s > 0) || (move === Move.right && s < 0),
  };
}
export function volumeCall(elapsed, remaining, level) {
  const intensity = min(1, elapsed / 0.09, remaining / 0.16);
  return {
    elapsed,
    intensity,
    opening: intensity * (0.76 + 0.24 * sin(elapsed * 14)),
    bubbleScale: min(1.12, 0.72 + 0.62 * level) * intensity,
  };
}
export function rollPose(phase, reverse = false, ramp) {
  const u = phase - floor(phase),
    angle = (reverse ? 1 : -1) * (2 * PI * u - 0.5 * sin(2 * PI * u));
  const a = max(0, min(1, (ramp ?? min(u, 1 - u)) / 0.32));
  return {
    angle,
    tuck: a * a * (3 - 2 * a),
    back: min(1, (1 - cos(angle)) * 0.5 * (1 - 0.66 * sin(angle))),
  };
}
export function artist(c, pet, custom) {
  const style = styleFor(pet, custom),
    { coat, shade } = style,
    accent = pet.accent,
    ink = 0x382329,
    cream = 0xfff4d9,
    gold = 0xffc24a,
    sheep = pet === Pet.sheep;
  const passes = style.outlined ? [true, false] : [false];
  let voice;
  function group(x, y, angle, sx, sy, fn) {
    c.save();
    c.translate(x, y);
    if (angle) c.rotate(angle);
    c.scale(sx, sy);
    try {
      fn();
    } finally {
      c.restore();
    }
  }
  function oval(x, y, w, h, fill, border = null, width = 1.2, alpha = 1) {
    if (w <= 0 || h <= 0) return;
    c.beginPath();
    c.ellipse(x, y, w / 2, h / 2, 0, 0, 2 * PI);
    c.fillStyle = hex(fill);
    c.globalAlpha = alpha;
    c.fill();
    c.globalAlpha = 1;
    if (border != null) {
      c.lineWidth = width;
      c.strokeStyle = hex(border);
      c.stroke();
    }
  }
  function lines(p, curve) {
    c.beginPath();
    c.moveTo(p[0], p[1]);
    if (curve) c.quadraticCurveTo(p[2], p[3], p[4], p[5]);
    else for (let i = 2; i < p.length; i += 2) c.lineTo(p[i], p[i + 1]);
  }
  function line(p, fill, width, curve = false) {
    lines(p, curve);
    c.lineWidth = width;
    c.strokeStyle = hex(fill);
    c.stroke();
  }
  function polygon(p, fill) {
    lines(p, false);
    c.closePath();
    c.fillStyle = hex(fill);
    c.fill();
  }
  function label(text, x, y, size, fill) {
    c.font = "bold " + size + "px system-ui";
    c.fillStyle = hex(fill);
    c.textAlign = "center";
    c.textBaseline = "middle";
    c.fillText(text, x, y);
  }
  function bezier(start, segments) {
    const path = new Path2D();
    path.moveTo(start.x, start.y);
    for (const row of segments) path.bezierCurveTo(...row);
    path.closePath();
    return path;
  }
  function solid(path, color) {
    c.fillStyle = hex(color);
    c.fill(path);
  }
  function paint(path, outline, fill) {
    if (outline) {
      c.strokeStyle = hex(style.border);
      c.lineWidth = 5.6;
      c.stroke(path);
    } else if (shade === fill || !style.shaded) solid(path, fill);
    else {
      const gradient = c.createLinearGradient(-8, -18, 16, 28);
      gradient.addColorStop(0, hex(fill));
      gradient.addColorStop(1, hex(shade));
      c.fillStyle = gradient;
      c.fill(path);
    }
  }
  function frill(radius, fill, count, width) {
    for (let i = 0; i < count; i++) {
      let a = (i * 2 * PI) / count;
      oval(cos(a) * radius, sin(a) * radius * 0.85, width, width, fill);
    }
  }
  function faceOutline() {
    if (pet.round) {
      const p = new Path2D();
      p.ellipse(-11, -11.5, 20, 18.5, 0, 0, PI * 2);
      return p;
    }
    const fold = pet == Pet.fold || pet == Pet.jack;
    let extra = pet == Pet.sphynx ? 5 : 0;
    return bezier(vec(-30, -10), [
      [
        -30,
        -18,
        -25 - extra,
        fold ? -30 : -42 - extra,
        -19 - extra,
        fold ? -30 : -41 - extra,
      ],
      [-15, fold ? -31 : -41, -14, -25, -10, -26],
      [-6, -26, -5, fold ? -30 : -36, extra, fold ? -30 : -35 - extra],
      [3 + extra, fold ? -30 : -34 - extra, 5 + extra, -20, 7, -12],
      [10, -1, 3, 6, -6, 6],
      [-18, 6, -30, 2, -30, -10],
    ]);
  }

  function silhouette(move, t, moving, look, roll = null) {
    let lift = voice?.intensity ?? 0;
    let sit = move.seated;
    let curled = move == Move.sleep;
    let dance = move == Move.dance;
    let leap = dance ? abs(sin(t)) * 14 : 0;
    let stride = moving ? sin(t) * (move == Move.run ? 1.45 : 1) : 0;
    let step = moving ? abs(stride) * 5 : 0;
    let turn = dance ? cos(t) : 1;
    let face = move.isStrike
      ? 1
      : sit || dance
        ? 0.75
        : max(0, min(1, (0.52 - abs(look.x)) * 1.8));
    let rot = move == Move.dizzy ? min(1, t * 0.44) * PI * 3 : 0;
    let tuck = roll?.tuck ?? 0;
    let back = roll?.back ?? 0;
    if (roll == null && style.shaded) {
      for (let i = 0; i < 9; i++) {
        let d = i;
        group(9, 32, -0.27, 1, 1, () => {
          oval(-4, 0, 60 - 4 * d, 24 - 1.6 * d, 0, null, 1.2, 0.011);
          oval(24, 0, 38 - 2 * d, 11 - d, 0, null, 1.2, 0.007);
          oval(-10, 4, 40 - 2 * d, 14 - d, 0, null, 1.2, 0.006);
        });
      }
    }
    if (pet.meow) {
      for (const outline of passes) meowQuad(move, t, outline, look, tuck);
      return;
    }
    group(
      0,
      -leap - step + (curled ? 12 : 0),
      rot + stride * 0.08,
      (turn < 0 ? -1 : 1) * max(0.55, abs(turn)),
      pet == Pet.munchkin ? 0.83 : 1,
      () => {
        for (const outline of passes) {
          if (sit || curled) {
            let b = bezier(vec(-20, -10), [
              [-18, -24, 9, -21, 15, 0],
              [23, 17, 23, 24, 11, 30],
              [5, 34, -10, 34, -21, 31],
              [-30, 27, -23, 14, -20, -10],
            ]);
            group(0, 0, 0, curled ? 1.3 : 1, curled ? 0.62 : 1, () => {
              let end = pet.shortTail ? 17 : curled ? 31 : 40;
              let tailPoints = [12, 23, 30, 26, end, 19 + sin(t) * 3];
              let tailWeight =
                pet == Pet.ragdoll || pet == Pet.persian || pet == Pet.wolf
                  ? 15
                  : 7;
              line(
                tailPoints,
                outline ? style.border : pet == Pet.possum ? accent : coat,
                tailWeight + (outline ? 5 : 0),
                true,
              );
              if (!outline && pet == Pet.tiger) {
                for (const x of [20, 27, 34]) {
                  line([x, 20, x, 25], ink, 3);
                }
              }
              if (pet == Pet.lion) {
                oval(
                  end,
                  19 + sin(t) * 3,
                  outline ? 17 : 12,
                  outline ? 15 : 10,
                  outline ? style.border : accent,
                );
              }
              paint(b, outline, coat);
              if (!outline && !curled) {
                if (
                  pet == Pet.collie ||
                  pet == Pet.munchkin ||
                  pet == Pet.otter ||
                  pet == Pet.tiger ||
                  pet == Pet.wolf
                ) {
                  oval(-10, 9, 17, 28, cream);
                }
                if (pet == Pet.panda) {
                  line([-18, 4, -15, 21], ink, 12);
                  line([1, 2, -3, 19], ink, 12);
                  oval(-17, 26, 15, 13, ink);
                  oval(6, 26, 15, 13, ink);
                }
                if (pet == Pet.tiger) {
                  for (const y of [6, 12, 18]) {
                    line([8, y, 16, y - 3], ink, 2.5);
                  }
                }
                line(
                  [-14, 13, -14, 24, -17, 31],
                  pet == Pet.cat ? 0x282828 : shade,
                  0.95,
                  true,
                );
                line(
                  [-2, 13, -3, 24, -6, 32],
                  pet == Pet.cat ? 0x282828 : shade,
                  0.95,
                  true,
                );
                if (pet == Pet.bengal || pet == Pet.fold) {
                  for (const x of [4, 11, 18]) {
                    line([x, 18, x + 4, 26], accent, 3);
                  }
                }
              }
            });
          } else if (back <= 0.68) {
            silhouetteBody(move, t, moving, outline, tuck);
          }
          let crouch = move == Move.drag ? 5 : -3 * lift;
          group(
            sit ? 4 : 0,
            (curled ? 13 : crouch) + stride * 1.4,
            curled ? -0.24 : sit ? 0.08 * sin(t) : 0,
            1,
            1,
            () => {
              let scale = 1 - 0.11 * tuck - 0.27 * back;
              group(
                -12 + 5 * back,
                -16 + 16 * tuck + 4 * back,
                0.27 * lift - tuck * 0.6,
                scale,
                scale,
                () => {
                  group(12, 16, 0, 1, 1, () => {
                    silhouetteFace(
                      move,
                      t,
                      outline,
                      face * (1 - tuck),
                      (moving && look.y < -0.65) || back > 0.54,
                    );
                  });
                },
              );
            },
          );
          if (back > 0.68) {
            silhouetteBody(move, t, false, outline, tuck);
          }
        }
      },
    );
  }
  function silhouetteFace(move, t, outline, front = 0, rear = false) {
    let shape = faceOutline();
    if (pet.round) {
      if (pet == Pet.lion) {
        group(-11, -11, 0, 1, 1, () => {
          frill(19, outline ? style.border : accent, 13, outline ? 20 : 15);
        });
      }
      if (pet == Pet.capybara) {
        oval(
          -12,
          -35,
          outline ? 22 : 17,
          outline ? 22 : 17,
          outline ? style.border : 0xff9914,
        );
        if (!outline) {
          oval(-8, -42, 7, 4, 0x699638);
        }
      }
      for (const x of [-25, 3]) {
        let earSize =
          (pet == Pet.possum || pet == Pet.panda ? 16 : 11) + (outline ? 5 : 0);
        oval(
          x,
          -26,
          earSize,
          earSize,
          outline
            ? style.border
            : pet == Pet.possum || pet == Pet.panda
              ? ink
              : shade,
        );
      }
    }
    paint(shape, outline, coat);
    if (outline) {
      return;
    }
    if (pet == Pet.cat) {
      line([6, -16, 12, 1, -4, 6], 0x292929, 0.85, true);
    } else {
      c.save();
      c.clip(shape);
      if (pet == Pet.fold || pet == Pet.bengal || pet == Pet.tiger) {
        let stripe = pet == Pet.tiger ? ink : accent;
        for (const x of [-19, -14, -9]) {
          line([x, -27, x - 1, -21], stripe, 2.3);
        }
        line([1, -12, 7, -16], stripe, 1.9);
        line([1, -8, 7, -11], stripe, 1.9);
      }
      if (pet == Pet.bobtail || pet == Pet.jack) {
        oval(-25, -26, 16, 29, pet == Pet.jack ? accent : ink);
        oval(0, -20, 17, 35, accent);
      }
      if (pet == Pet.ragdoll || pet == Pet.wolf) {
        oval(-24, -12, 21, 25, pet == Pet.wolf ? shade : accent);
        oval(-7, -10, 17, 25, pet == Pet.wolf ? shade : accent);
      }
      if (
        pet == Pet.collie ||
        pet == Pet.spitz ||
        pet == Pet.munchkin ||
        pet == Pet.wolf
      ) {
        oval(-19, -1, 20, 11, cream);
        if (pet == Pet.collie) {
          polygon([-23, -25, -19, -25, -16, 0, -24, 0], cream);
        }
      }
      if (pet == Pet.panda) {
        for (const x of [-21, -4]) {
          oval(x, -8, 15, 18, 0x222029);
        }
      }
      if (pet == Pet.possum) {
        oval(-15, -8, 34, 36, 0xfff6ec);
      }
      if ([Pet.tiger, Pet.lion, Pet.otter, Pet.capybara].includes(pet)) {
        oval(-21 + 9 * front, 0, 24, 13, pet == Pet.capybara ? accent : cream);
      }
      if (!pet.round && pet != Pet.fold && pet != Pet.jack) {
        polygon([-27, -24, -19, -37, -17, -25], 0xefaca2);
        polygon([-5, -23, 0, -32, 4, -19], 0xefaca2);
      }
      c.restore();
    }
    if (rear && voice == null) {
      return;
    }
    front = front + (1 - front) * (voice?.intensity ?? 0);
    let ring = style.eye;
    for (const near of [false, true]) {
      if (move.walking && !near && front < 0.35) {
        continue;
      }
      let x = near
        ? -14.9 + front * 10 - (move.walking ? 8 * (1 - front) : 0)
        : -26.6 + front * 8;
      let y = near ? -4.8 - front * 2 : -8.6 + front * 1.8;
      let w = near ? 8.0 : 4.1 + front * 3.9;
      group(x, y, (1 - front) * (near ? 0.21 : -0.1), 1, 1, () => {
        if (voice != null) {
          line(
            [-3.6, 0, 0, -4.5, 3.6, 0],
            [
              Pet.persian,
              Pet.bobtail,
              Pet.possum,
              Pet.tiger,
              Pet.lion,
              Pet.spitz,
              Pet.bengal,
              Pet.sphynx,
              Pet.fold,
              Pet.jack,
            ].includes(pet)
              ? ink
              : ring,
            1.7,
            true,
          );
        } else if (move == Move.sleep || move == Move.dance) {
          line(
            [-w / 2, 0, 0, move == Move.sleep ? 3 : -3, w / 2, 0],
            ring,
            1.4,
            true,
          );
        } else if (move == Move.dizzy) {
          line([-2, -2, 2, 2], ring, 1.5);
          line([-2, 2, 2, -2], ring, 1.5);
        } else {
          oval(0, 0, w, 8.3, 0, ring, 1.35);
          if (pet != Pet.cat) {
            oval(0.6, -1.6, 1.8, 1.8, 0xffffff);
          }
        }
      });
    }
    let muzzle = -21 + 9 * front;
    if (voice != null) {
      callMouth(voice, muzzle, -1);
    } else if (pet != Pet.cat) {
      let snout = pet.family == "dogs" || pet.family == "wild";
      oval(
        muzzle,
        -1,
        snout ? 6 : 3,
        snout ? 4 : 2.1,
        snout && pet != Pet.possum ? ink : 0xff9294,
      );
    }
  }

  function silhouetteBody(move, t, moving, outline, tuck) {
    let stride = moving ? sin(t) * (move == Move.run ? 1.6 : 1) : 0;
    let left = move == Move.right || move == Move.both ? -1.3 : 0;
    let right = move == Move.left || move == Move.both ? -1.3 : 0;
    let sway = moving ? sin(t) * 4 : 1.4 * sin(t);
    let tip = pet.shortTail ? -16 : -46;
    let x = 29 + sway;
    let segments = [
      [-18, -10, -5, -16, 10, -14],
      [19, -12, 20, -14, 22, -20],
      [26, -28, x + 1, -30, x - 2, tip + 3],
      [x - 3, tip, x + 1, tip - 2, x + 2, tip + 3],
      [x + 7, tip + 17, 24, -13, 26, -4],
      [28, 7, 24, 10, 19, 16 - stride * 3],
      [10, 28 - stride * 3, 9, 18, 4, 21],
      [
        -5,
        28 + stride * 3,
        -5,
        33 + right * 6,
        -13 + stride * 3,
        31 + right * 6,
      ],
      [
        -17,
        29,
        -20 - stride * 3,
        36 + left * 7,
        -25 - stride * 3,
        32 + left * 7,
      ],
      [-30 - stride * 3, 29 + left * 7, -21, 22, -22, 1],
    ];
    if (tuck > 0) {
      // Pull the tail down the right flank, arch the spine and fold the
      // feet under the chest. Each curve corresponds to the standing pose.
      let folded = [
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
      for (let i = 0; i < segments.length; i++) {
        for (let j = 0; j < segments[i].length; j++) {
          segments[i][j] += (folded[i][j] - segments[i][j]) * tuck;
        }
      }
      if (!pet.shortTail) {
        let sweep = 23 * sin(PI * tuck);
        // The tip trails the pelvis before wrapping against the flank.
        segments[2][2] += sweep;
        segments[2][4] += sweep;
        for (const j of [0, 2, 4]) {
          segments[3][j] += sweep;
        }
        segments[4][0] += sweep;
      }
    }
    let path = bezier(vec(-22, 1), segments);
    paint(path, outline, coat);
    if (outline) {
      return;
    }
    group(0, 0, 0, 1, 1, () => {
      c.clip(path);
      if (pet == Pet.fold || pet == Pet.bengal || pet == Pet.tiger) {
        let stripe = pet == Pet.tiger ? ink : accent;
        for (const i of [0, 1, 2, 3]) {
          line([18, -18 - i * 6, 36, -14 - i * 6], stripe, 2.4);
          if (pet == Pet.bengal) {
            oval(11 + i * 2, 4 - i * 5, 4, 4, accent);
          } else {
            line([8, i * 5 - 8, 22, i * 5 - 5], stripe, 2.5);
          }
        }
      }
      if (pet == Pet.bobtail || pet == Pet.jack) {
        oval(14, -9, 24, 20, accent);
      }
      if (pet == Pet.ragdoll) {
        line([24, -5, 28, -44], accent, 14);
      }
      if (pet == Pet.possum) {
        line([24, -5, 28, -44], accent, 14);
      }
      if (pet == Pet.panda) {
        oval(16, 18, 21, 24, ink);
        oval(-17, 28, 34, 32, ink);
      }
      if (pet == Pet.munchkin || pet == Pet.collie) {
        oval(-20, 20, 24, 35, cream);
      }
    });
    if (pet == Pet.lion) {
      oval(segments[3][4], segments[3][5] + 2, 11, 13, accent);
    }
  }

  function smallFace(move, t, outline, rear) {
    rear = rear && voice == null;
    let edge = style.border;
    let white = outline ? 4 : 0;
    let face = sheep ? 0x211d23 : coat;
    if (pet == Pet.axolotl) {
      for (const s of [-1, 1]) {
        for (const a of [-0.8, -0.25, 0.3]) {
          group(13 * s, 0, 0, s, 1, () => {
            group(0, 0, a + sin(t) * 0.1, 1, 1, () => {
              line(
                [0, 0, 9, 0, 15, -4],
                outline ? edge : accent,
                5 + white,
                true,
              );
            });
          });
        }
      }
    }
    if (sheep) {
      for (const s of [-1, 1]) {
        oval(18 * s, -3, 14 + white, 9 + white, outline ? edge : face);
      }
    }
    if (pet == Pet.duck) {
      oval(-2, -15, 10 + white, 7 + white, outline ? edge : coat);
    }
    oval(
      0,
      0,
      37 + white,
      (pet == Pet.axolotl ? 25 : 33) + white,
      outline ? edge : face,
    );
    if (pet == Pet.frog || pet == Pet.hermit) {
      for (const x of [-11, 6]) {
        oval(x, -10, 16 + white, 17 + white, outline ? edge : coat);
      }
    }
    if (sheep) {
      for (const x of [-12, 0, 12]) {
        oval(x, -12, 18 + white, 14 + white, outline ? edge : coat);
      }
      for (const s of [-1, 1]) {
        line(
          [15 * s, -7, 24 * s, -22, 11 * s, -17],
          outline ? edge : 0xe0ae54,
          6 + white,
          true,
        );
      }
    }
    if (pet.bird && !rear) {
      oval(
        -16,
        4,
        (pet == Pet.duck ? 17 : 12) + white,
        8 + white,
        outline ? edge : accent,
      );
    }
    if (outline || rear) {
      return;
    }
    if (pet == Pet.penguin) {
      oval(-4, 4, 27, 24, cream);
    }
    if (pet == Pet.burger) {
      for (const x of [-9, 0, 7]) {
        oval(x, -10 + sin(x), 3, 1.6, cream);
      }
    }
    let raised = pet == Pet.frog || pet == Pet.hermit;
    let y = raised ? -10 : 0;
    for (const x of [-12, 4]) {
      if (pet.bird && x < 0) {
        continue;
      }
      let px = pet.bird ? -7 : x;
      if (voice != null) {
        line([px - 3, y, px, y - 4, px + 3, y], sheep ? gold : ink, 1.7, true);
      } else if (move == Move.sleep || move == Move.dance) {
        line([px - 3, y, px, y + 3, px + 3, y], sheep ? gold : ink, 1.6, true);
      } else if (move == Move.dizzy) {
        line([px - 2, y - 2, px + 2, y + 2], sheep ? gold : ink, 1.4);
        line([px + 2, y - 2, px - 2, y + 2], sheep ? gold : ink, 1.4);
      } else {
        oval(px, y, 8, 9, 0x0e0c12, style.eye, 1.4);
        oval(px + 1, y - 2, 2, 2, 0xffffff);
      }
    }
    if (voice != null) {
      if (pet.bird) {
        oval(-16, 5, pet == Pet.duck ? 17 : 13, 11, accent);
      }
      callMouth(voice, pet.bird ? -16 : -4, raised ? 0 : 5);
    } else if (pet.bird) {
      oval(-16, 5, pet == Pet.duck ? 17 : 12, 7, accent);
      line([-20, 5, -12, 5], 0xb66217, 1);
    } else {
      let h = raised ? 0 : 6;
      line([-10, h, -5, h + 5, 1, h], sheep ? gold : ink, 1.1, true);
    }
  }

  function body(move, t, look, moving, roll = null, effort = 1) {
    let tuck = roll?.tuck ?? 0;
    if (pet.meow) {
      for (const outline of passes)
        meowSmall(move, t, outline, false, effort, tuck);
      return;
    }
    let back = roll?.back ?? 0;
    let sit = move.seated;
    let sleep = move == Move.sleep;
    let upright = pet.bird || pet == Pet.burger;
    let swing = moving ? sin(t) * (move == Move.run ? 7 : 5 * effort) : 0;
    let press = sin(t / 2);
    let flat = pet == Pet.axolotl || pet == Pet.hermit;
    group(0, sleep ? 12 : flat ? 6 : 0, 0, 1, sleep ? 0.6 : 1, () => {
      for (const outline of passes) {
        let extra = outline ? 4 : 0;
        let fill = outline ? style.border : coat;
        let leg = outline
          ? style.border
          : sheep
            ? 0x211d23
            : pet.bird
              ? accent
              : shade;
        if (pet == Pet.axolotl) {
          let tail = [
            5,
            8,
            20,
            -6 * tuck,
            38 - 19 * tuck,
            13 + swing + 3 * tuck,
          ];
          line(tail, fill, 9 + extra, true);
          if (!outline) {
            line(tail, accent, 1.5, true);
          }
        }
        if (pet == Pet.spider && !sleep) {
          for (let i = 0; i < 4; i++) {
            for (const s of [-1, 1]) {
              let step = swing * (i % 2 == 0 ? s : -s);
              let knee = (28 + i * 3) * s * (1 - tuck * 0.5);
              let y = i * 7 - 12;
              line(
                [9 * s, 5, knee, y + step, knee + 5 * s, y + 13 + step],
                leg,
                4.6 + extra,
              );
            }
          }
        } else if (!sleep) {
          for (const s of [-1, 1]) {
            let x = (upright ? 8 : 15) * s * (1 - 0.35 * tuck);
            let y = (flat ? 18 : 26) - 11 * tuck;
            let footY =
              move == Move.walk
                ? y - 5 * effort * pow(max(0, s * cos(t)), 2)
                : y + swing * s;
            line([x, 12, x + swing * s, footY], leg, 8 + extra);
            oval(x + swing * s - 2, footY, 13 + extra, 8 + extra, leg);
          }
        }
        let height = (flat ? 22 : upright ? 41 : 34) + (flat ? 9 : 2) * tuck;
        oval(3, 7, (upright ? 36 : 46) + extra, height + extra, fill);
        if (!outline) {
          if (pet == Pet.penguin || pet == Pet.frog) {
            oval(-3, 10, 28, 31, pet == Pet.frog ? accent : cream);
          }
          if (pet == Pet.spider) {
            for (const x of [9, 16]) {
              oval(x, 6, 5, 7, accent);
            }
          }
          if (pet == Pet.burger) {
            line([-18, 13, 19, 13], 0x7c4429, 9);
            line([-18, 8, 19, 8], 0xe34628, 5);
            line([-19, 5, -11, 8, 0, 5, 11, 8, 19, 5], accent, 4);
          }
          if (pet == Pet.frog) {
            oval(16, 12, 20, 21, shade);
            oval(15, 11, 18, 20, coat);
          }
        }
        if (sheep) {
          group(4, 6, 0, 1, 1, () => {
            frill(17, fill, 10, 16 + extra);
          });
        }
        if (pet == Pet.hermit) {
          oval(12, -5, 41 + extra, 42 + extra, outline ? style.border : accent);
          if (!outline) {
            let points = [];
            for (let i = 0; i < 55; i++) {
              let a = i * 0.19;
              points.push(...[12 + cos(a) * a * 1.62, -5 + sin(a) * a * 1.62]);
            }
            line(points, cream, 3.6);
          }
        }
        if (!sleep && pet != Pet.spider) {
          for (const s of [-1, 1]) {
            if (
              move == Move.drag ||
              (move.isStrike && strike(0, move).uses(s))
            ) {
              continue;
            }
            let lift = move == Move.dance ? 16 * press : 9 * tuck;
            let x = (upright ? 17 * s : -13 + 9 * s) * (1 - 0.4 * tuck);
            let y = flat ? 17 : 23;
            let arm = outline
              ? style.border
              : sheep
                ? leg
                : pet.bird
                  ? shade
                  : coat;
            let end = x - lift * 0.65 + s * swing;
            line([x, 5, end, y - lift], arm, 10 + extra);
            if (pet == Pet.hermit) {
              oval(end, y - lift - 3, 16 + extra, 19 + extra, fill);
              if (!outline) {
                line([end - 5, y - lift - 11, end, y - lift - 5], shade, 2.4);
              }
            }
          }
        }
        let raise = voice?.intensity ?? 0;
        let headY = upright ? -12 : flat ? 2 : -6;
        let push = move.isStrike || move == Move.drag ? (flat ? -11 : -7) : 0;
        group(
          (upright || sit || move.isStrike ? -6 * tuck : -13 + 3 * tuck) +
            5 * back,
          headY - 3 * raise + push + swing * 0.2 + (upright ? 10 : 6) * tuck,
          0.23 * raise + (sleep ? -0.2 : sit ? sin(t) * 0.13 : -0.55 * tuck),
          1 - 0.18 * tuck - 0.19 * back,
          1 - 0.18 * tuck - 0.19 * back,
          () => {
            smallFace(
              move,
              t,
              outline,
              (moving && look.y < -0.68) || back > 0.54,
            );
          },
        );
      }
    });
  }

  function drawStride(gait, outline) {
    let head = plus(
      gait.shoulder,
      vec(
        5 * gait.direction.x,
        (gait.running ? -15 : -18) + 5 * gait.direction.y,
      ),
    );
    let away = gait.direction.y < -0.4;
    let fill = outline ? style.border : coat;
    let extra = outline ? 4.6 : 0;
    let axis = gait.direction;
    let hip = gait.hip;
    let shoulder = gait.shoulder;
    let longFur = pet == Pet.wolf || pet == Pet.persian || pet == Pet.ragdoll;
    let tailLength = pet.shortTail ? 8 : gait.running ? 33 : 16;
    let tailLift = pet.shortTail ? 5 : gait.running ? 12 : 39;
    let sway = sin(gait.time - 0.9) * gait.effort;
    let tip = plus(
      offset(hip, axis, -tailLength),
      vec(
        (gait.running ? axis.y * 7 : 4) * sway,
        -tailLift + (gait.running ? 7 : 2) * sway,
      ),
    );

    function tail() {
      if (pet.meow) {
        group(
          hip.x,
          hip.y,
          atan2(-axis.y, -axis.x) - 0.3,
          1 - abs(axis.y) * 0.55,
          1,
          () => {
            meowTail(6.5 * sway, outline);
          },
        );
        return;
      }
      let color = pet == Pet.possum || pet == Pet.ragdoll ? accent : coat;
      let width = longFur ? 12 : pet.shortTail ? 10 : 5;
      let bend = plus(
        mid(hip, tip),
        vec(
          -axis.x * (gait.running ? 4 : 11),
          5 * cos(gait.time) * gait.effort,
        ),
      );
      let path = [hip.x, hip.y, bend.x, bend.y, tip.x, tip.y];
      if (away && !outline) {
        line(path, pet == Pet.cat ? 0x252525 : shade, width + 1.4, true);
      }
      line(path, outline ? style.border : color, width + extra, true);
      if (pet == Pet.lion) {
        oval(tip.x, tip.y, 10 + extra, 12 + extra, outline ? fill : accent);
      }
      if (
        !outline &&
        (pet == Pet.tiger || pet == Pet.fold || pet == Pet.bengal)
      ) {
        for (const u of [0.44, 0.65, 0.86]) {
          let p = blend(hip, bend, tip, u);
          oval(p.x, p.y, 5, 5, ink);
        }
      }
    }

    function legs(near) {
      for (const front of [false, true]) {
        let leg = gait.leg(front, near);
        let footColor =
          pet == Pet.redPanda
            ? accent
            : pet == Pet.panda
              ? ink
              : near
                ? coat
                : shade;
        let color = outline ? fill : footColor;
        line(
          [leg.joint.x, leg.joint.y, leg.knee.x, leg.knee.y],
          color,
          14 + extra,
        );
        line([leg.knee.x, leg.knee.y, leg.paw.x, leg.paw.y], color, 10 + extra);
        oval(
          leg.paw.x,
          leg.paw.y,
          12 + extra,
          10 + extra,
          pet.meow && !outline ? (pet == Pet.fox ? 0x42281f : accent) : color,
        );
      }
    }

    if (!away) {
      tail();
    }
    legs(false);
    let width = pet.round || longFur ? 31 : 25;
    let arch = plus(
      mid(shoulder, hip),
      vec(0, gait.running ? -4 + 5 * sin(gait.time) : -2),
    );
    line(
      [shoulder.x, shoulder.y, arch.x, arch.y, hip.x, hip.y],
      fill,
      width + extra,
      true,
    );
    oval(hip.x, hip.y, width + extra, width + extra, fill);
    if (!outline) {
      group(arch.x, arch.y, 0, 1, 1, () => {
        switch (pet) {
          case Pet.redPanda:
            oval(0, 6, 26, 11, accent);
            break;
          case Pet.corgi:
          case Pet.shiba:
          case Pet.fox:
            oval(-5, 4, 17, 16, accent);
            break;
          case Pet.tiger:
          case Pet.bengal:
          case Pet.fold:
            for (const x of [-6, 0, 6]) {
              line([x, -8, x + 2, 0], pet == Pet.tiger ? ink : accent, 3);
            }
            break;
          case Pet.bobtail:
          case Pet.jack:
            oval(2, -3, 13, 13, accent);
            break;
          case Pet.collie:
          case Pet.munchkin:
            oval(-3, 6, 18, 9, cream);
            break;
          default:
            break;
        }
      });
    }
    legs(true);
    if (away) {
      tail();
    }
    let profile = min(1, abs(axis.x) * 1.25);
    let widthScale = 1 - 0.16 * profile;
    let lift = voice?.intensity ?? 0;
    group(
      head.x,
      head.y - 3 * lift,
      0.28 * lift - gait.direction.y * 0.22,
      widthScale,
      0.9,
      () => {
        if (pet.meow) {
          meowHead(
            gait.running ? Move.run : Move.walk,
            gait.time,
            outline,
            away && voice == null,
          );
          return;
        }
        group(12, 16, 0, 1, 1, () => {
          silhouetteFace(
            gait.running ? Move.run : Move.walk,
            gait.time,
            outline,
            1 - profile,
            away,
          );
        });
      },
    );
  }

  function locomotion(move, t, heading, effort) {
    let gait = gaitFor(move == Move.run, t, heading, effort);
    let breadth = 36 + abs(gait.direction.x) * (gait.running ? 45 : 24);
    if (style.shaded)
      for (let i = 0; i < 5; i++) {
        let v = i;
        oval(
          0,
          31,
          breadth - v * 5,
          13 - v * 2,
          0,
          null,
          1.2,
          0.033 - gait.lift * 0.0017,
        );
      }
    if (pet.meow && !pet.slender) body(move, t, heading, true, null, effort);
    else if (pet.slender) {
      group(
        0,
        pet == Pet.munchkin || pet == Pet.corgi ? 5 : 0,
        0,
        1,
        pet == Pet.munchkin || pet == Pet.corgi ? 0.83 : 1,
        () => {
          for (const outline of passes) {
            drawStride(gait, outline);
          }
        },
      );
    } else {
      let tilt = gait.running ? 0.1 * cos(t) : 0.04 * cos(t) * effort;
      group(
        0,
        -gait.lift,
        tilt,
        1 + (gait.running ? 0.13 * sin(t) : 0),
        1,
        () => {
          body(move, t, heading, true, null, effort);
        },
      );
    }
  }

  function meowEyes(move, small) {
    let y = small ? -4.2 : -0.6;
    let ring = style.eye;
    for (const s of [-1, 1]) {
      let x = (small ? -2.15 : -2.4) + s * (small ? 7.35 : 6.4);
      if (move == Move.sleep || move == Move.dance || voice != null) {
        line(
          [x - 3.4, y, x, y + (move == Move.sleep ? 4 : -4), x + 3.4, y],
          ink,
          1.65,
          true,
        );
      } else if (move == Move.dizzy) {
        line([x - 2, y - 2, x + 2, y + 2], ink, 1.6);
        line([x + 2, y - 2, x - 2, y + 2], ink, 1.6);
      } else {
        oval(x, y, 7.1, 7.6, 0x21191a, ring, 1.25);
        oval(x - 1, y - 1.4, 2.3, 2.3, 0xffffff);
        oval(x + 1.4, y + 1, 1, 1, 0xffeadb);
      }
      oval(
        -2.2 + s * (small ? 12.35 : 11.4),
        y + 6,
        small ? 9.6 : 7,
        small ? 6 : 4,
        0xf68092,
        null,
        1.2,
        small ? 0.42 : 0.27,
      );
    }
    oval(-2.2, y + 4.6, 5, 3.3, small ? 0xf08298 : 0x261b17);
    if (voice != null) {
      callMouth(voice, -2.2, y + 10);
    } else if (move != Move.sleep) {
      for (const s of [-1, 1]) {
        line(
          [-2.2, y + 6, -2.2 + 2 * s, y + 9.6, -2.2 + 4 * s, y + 7],
          0x332420,
          1.3,
          true,
        );
      }
    }
  }

  function meowHead(move, t, outline, rear) {
    let panda = pet == Pet.redPanda;
    for (const s of [-1, 1]) {
      let size = s < 0 ? 0.94 : 1;
      if (panda) {
        oval(
          12.5 * s,
          -12,
          outline ? 22 : 16.8,
          outline ? 22 : 16.8,
          outline ? style.border : 0xfcf8f2,
        );
        if (!outline) {
          oval(12.5 * s, -10.8, 10.8, 10.8, coat);
          oval(12.5 * s, -9.8, 5.2, 5.2, accent);
        }
      } else {
        let h = pet == Pet.shiba ? 16.5 : 21;
        let w = pet == Pet.corgi ? 9.2 : pet == Pet.shiba ? 8.2 : 8.6;
        let tip = pet == Pet.corgi ? 3.8 : 1.8;
        let tilt = s * (pet == Pet.corgi ? 0.27 : 0.21) + 0.05 * sin(t);
        group(s * 12, -10, tilt, size, size, () => {
          let ear = bezier(vec(-w, 5), [
            [-w * 1.05, -h * 0.35, -w * 0.45, -h, 0, -h - tip],
            [w * 0.48, -h, w * 1.02, -h * 0.32, w, 5],
          ]);
          paint(ear, outline, coat);
          if (!outline) {
            group(0, 0, 0, 1, 1, () => {
              c.clip(ear);
              if (pet == Pet.fox) {
                line([-13, -h, 13, -h], 0x2d201a, 11);
              }
              if (!rear) {
                let inner = bezier(vec(-w * 0.52, 2), [
                  [-w * 0.42, -h * 0.42, -w * 0.18, -h * 0.72, 0, -h * 0.76],
                  [w * 0.18, -h * 0.72, w * 0.44, -h * 0.4, w * 0.5, 2],
                ]);
                solid(inner, pet == Pet.fox ? accent : 0xf5b8bd);
              }
            });
          }
        });
      }
    }
    let path = bezier(vec(0, -16.2), [
      [13, -16.2, 19.8, -8, 19.6, 2.2],
      [19.4, 12.2, 11.2, 16.5, -0.5, 16.5],
      [-12.2, 16.5, -19.8, 12, -19.6, 2.2],
      [-19.4, -8, -13, -16.2, 0, -16.2],
    ]);
    paint(path, outline, coat);
    if (outline || rear) {
      return;
    }
    group(0, 0, 0, 1, 1, () => {
      c.clip(path);
      if (panda) {
        oval(-2.5, 8.2, 23.6, 16.8, 0xfcf8f2);
        for (const side of [-1, 1]) {
          oval(-1.75 + 12.25 * side, 5, 11, 8.4, 0xfcf8f2);
          oval(-2 + 6.5 * side, -6.7, 5.6, 5.6, 0xfcf8f2);
          line([-2 + 6.2 * side, 2.2, -2 + 7.2 * side, 10.5], accent, 2.7);
        }
      } else {
        oval(-2.5, 9.2, 34, 21, accent);
        if (pet == Pet.corgi) {
          oval(-2.5, -2.5, 7, 23, accent);
        }
        if (pet == Pet.shiba) {
          oval(-8.5, -6.5, 4.4, 4.4, accent);
          oval(4.2, -6.5, 4.4, 4.4, accent);
        }
      }
    });
    meowEyes(move, false);
  }

  function meowTail(wave, outline) {
    let extra = outline ? 5 : 0;
    let fill = outline ? style.border : coat;
    if (pet == Pet.corgi) {
      oval(6, wave * 0.22, 14.4 + extra, 11.2 + extra, fill);
      if (!outline) {
        oval(9.5, 1 + wave * 0.22, 6.4, 6.4, accent);
      }
    } else if (pet == Pet.shiba) {
      let y = -6 + wave * 0.2;
      line([9, 2, 19, y - 13, 5, y - 9], fill, 8.4 + extra, true);
      line([5, y - 9, -5, y - 7, 2, y + 1], fill, 8.4 + extra, true);
      if (!outline) {
        line([10, 1, 16, y - 12, 5, y - 9], accent, 3.8, true);
        line([5, y - 9, -4, y - 6, 2, y + 1], accent, 3.8, true);
      }
    } else {
      let path = bezier(vec(0, 1), [
        [10, -13 + wave * 0.4, 28, -10 + wave * 0.9, 34, 1 + wave * 0.7],
        [30, 15 + wave * 0.4, 12, 15, 0, 6],
      ]);
      paint(path, outline, coat);
      if (!outline) {
        group(0, 0, 0, 1, 1, () => {
          c.clip(path);
          if (pet == Pet.redPanda) {
            for (const x of [8, 15.2, 22.4]) {
              line([x, -16, x + 1, 0, x - 2, 18], accent, 4.5, true);
            }
          } else {
            polygon([21, -12, 23, 0, 20, 14, 38, 12, 38, -12], accent);
          }
        });
      }
    }
  }

  function meowSmall(move, t, outline, portrait, effort, tuck) {
    let bunny = pet == Pet.bunny;
    let edge = outline ? 5 : 0;
    let fill = outline ? style.border : coat;
    let paw = outline ? style.border : bunny ? shade : 0xf5b2bc;
    let rest = move == Move.sleep;
    let bounce = move.walking ? abs(sin(t)) * effort : 0;
    let sweep = move.walking
      ? 0.5 + sin(t) * 0.25
      : rest
        ? 0.88
        : sin(t) * 0.05;
    let tilt = move.walking
      ? bunny
        ? -0.18 * cos(t) * effort
        : 0.08 * effort
      : 0;
    let hop = bounce * (bunny ? 12 : 6.5);
    let call = voice?.intensity ?? 0;
    group(
      0,
      (rest ? 10 : 1) - hop - 3 * call,
      tilt + call * 0.12,
      1 + bounce * 0.1,
      1 - bounce * 0.1 - (rest ? 0.3 : 0),
      () => {
        if (bunny) {
          if (!portrait) {
            oval(
              20,
              15.5,
              15.2 + edge,
              15.2 + edge,
              outline ? style.border : cream,
            );
          }
          for (const side of [-1, 1]) {
            let angle = side < 0 ? -0.22 + sweep * 0.75 : 0.38 + sweep;
            group(
              -2 + side * 7.5,
              -16,
              angle + side * 0.8 * tuck,
              1,
              1 - 0.55 * tuck,
              () => {
                oval(0, -12.5, 11.6 + edge, 33 + edge, fill);
                if (!outline) {
                  oval(0, -11.5, 5.6, 22.4, accent);
                }
              },
            );
          }
        } else {
          for (const side of [-1, 1]) {
            oval(-0.5 + side * 13, -17.5, 12.8 + edge, 12.8 + edge, fill);
            if (!outline) {
              oval(-0.5 + side * 13, -17.5, 7.2, 7.2, 0xf5a8b8);
            }
          }
        }
        let path = bezier(vec(0, -19.5), [
          [15, -19.5, 22.5, -7, 23, 7],
          [23.5, 21, 14, 27, 0, 27],
          [-14, 27, -23.5, 21, -23, 7],
          [-22.5, -7, -15, -19.5, 0, -19.5],
        ]);
        paint(path, outline, coat);
        if (!outline) {
          group(0, 0, 0, 1, 1, () => {
            c.clip(path);
            oval(-1.5, 13.5, 31, 29, bunny ? 0xfffefd : accent);
          });
          meowEyes(move, true);
        }
        if (!rest && !portrait && tuck < 0.7) {
          let stride = move.walking ? sin(t) * 5.2 * effort : 0;
          for (const side of [-1, 1]) {
            oval(-0.5 + side * (8 + stride), 25, 10.8 + edge, 7.6 + edge, paw);
            if (!move.isStrike && move != Move.drag) {
              group(
                -1.5 + side * (5 + 10 * call),
                11.5 - 11 * call,
                -0.35 * side,
                1,
                1,
                () => {
                  oval(0, 0, 7.6 + edge, 5.6 + edge + 6 * call, paw);
                },
              );
            }
          }
        }
      },
    );
  }

  function meowQuad(move, t, outline, look, tuck) {
    let seated = move.seated || move == Move.sleep;
    let rest = move == Move.sleep;
    let spin = move == Move.dance;
    let extra = outline ? 5 : 0;
    let fill = outline ? style.border : coat;
    let foot = outline ? style.border : pet == Pet.fox ? 0x42281f : accent;
    let lift = voice?.intensity ?? 0;
    let jump = spin ? 12 * abs(sin(t)) : 0;
    let rotation = move == Move.dizzy ? min(1, t * 0.44) * PI * 3 : 0;
    let turn = spin && cos(t) < 0 ? -1 : 1;
    group(0, (rest ? 10 : 0) - jump, rotation, turn, rest ? 0.68 : 1, () => {
      group(
        pet == Pet.shiba ? 18 : 12,
        (seated ? 20 : 8) - 6 * tuck,
        (seated ? -0.12 : -0.48) + tuck * 1.4,
        1 - 0.65 * tuck,
        1,
        () => {
          meowTail(5 * sin(t), outline);
        },
      );
      oval(2, 9, seated ? 38 + extra : 46 + extra, 38 + extra, fill);
      if (!outline) {
        if (pet == Pet.redPanda) {
          oval(2, 18, 33, 18, accent);
        } else {
          oval(-5, 12, 22, 26, accent);
        }
      }
      for (const s of [-1, 1]) {
        if (!rest && tuck < 0.7) {
          oval(13 + s * 4, 23, 12 + extra, 10 + extra, foot);
          if (
            move != Move.drag &&
            !(
              (move == Move.left && s > 0) ||
              (move == Move.right && s < 0) ||
              move == Move.both
            )
          ) {
            let x = (seated ? -4 : -12) + s * 6;
            line(
              [x, 10, x + s * 10 * lift, 26 - 19 * lift],
              pet == Pet.redPanda ? foot : fill,
              10 + extra,
            );
            oval(
              x + s * 10 * lift,
              27 - 19 * lift,
              11 + extra,
              8 + extra,
              foot,
            );
          }
        }
      }
      let headX = seated ? -3 : -13;
      group(
        headX + 6 * tuck,
        -10.5 + 13 * tuck - 3 * lift,
        0.22 * lift + (rest ? -0.22 : 0.05 * sin(t)) + look.y * 0.06,
        1,
        1,
        () => {
          meowHead(move, t, outline, false);
        },
      );
    });
  }

  function draw(
    p,
    size,
    move,
    phase,
    look,
    selected = false,
    roll = null,
    stepAmount = 1,
  ) {
    let cycle = phase - floor(phase);
    if (move == Move.call) {
      voice = volumeCall(
        cycle * move.duration,
        (1 - cycle) * move.duration,
        0.7,
      );
      draw(p, size, Move.idle, phase, look, selected);
      return;
    }
    let t = cycle * 2 * PI;
    let mirror = look.x > 0.08 ? -1 : 1;
    let hit = strike(cycle, move);
    let swat = move.isStrike;
    let drag = move == Move.drag;
    let curl = move == Move.lie ? cycle : move == Move.wake ? 1 - cycle : 0;
    let lift = swat ? hit.lift : 0;
    let land = swat ? hit.land : 0;
    let jump = hit.both ? 12 * lift : 3 * lift;
    let breath = move == Move.sleep ? 0.045 * sin(t) : 0.015 * cos(t);
    let squash = (drag ? 0.32 : 0) + 0.27 * land + 0.46 * curl;
    let lean =
      swat && !hit.both ? (move == Move.left ? -1 : 1) * 0.16 * lift : 0;
    let shake = move == Move.dance ? 2.4 * sin(t * 10) : 0;
    let height = (drag ? 9 : 0) + 8 * land - jump + 13 * curl;
    group(p.x, p.y, 0, size / 100, size / 100, () => {
      try {
        if (selected) {
          oval(0, 27, 78, 23, 0xffca49);
        }
        if (move == Move.roll) {
          rolling(roll ?? rollPose(cycle), mirror, look);
          return;
        }
        if (move.walking) {
          group(0, 0, 0, mirror, 1, () => {
            locomotion(move, t, look, stepAmount);
          });
          return;
        }
        group(
          shake,
          height,
          mirror * lean,
          mirror * (1 + squash * 0.21),
          1 - squash + breath,
          () => {
            if (pet.slender) {
              silhouette(move, t, false, look);
            } else {
              let spin = move == Move.dance;
              let hop = spin ? 13 * abs(sin(t)) : 0;
              let turn = spin ? cos(t) : 1;
              let fallen = move == Move.dizzy;
              if (style.shaded) {
                oval(2, 30, 60 - hop, 11, 0x493427, null, 1.2, 0.12);
                oval(0, 29, 41 - hop, 6, 0x493427, null, 1.2, 0.09);
              }
              group(
                0,
                -hop + (fallen ? 5 : 0),
                fallen ? min(1, cycle * 2.7) * PI * 3 : 0,
                (turn < 0 ? -1 : 1) * max(0.64, abs(turn)),
                1,
                () => {
                  body(move, t, look, false);
                },
              );
            }
          },
        );
        if (swat || drag) {
          group(0, 0, 0, mirror, 1, () => {
            paws(hit, drag, jump);
          });
        }
        if (move == Move.load) {
          for (let i = 0; i < 8; i++) {
            let angle = (i * PI) / 4 + t;
            oval(
              24 * mirror + 9 * cos(angle),
              -27 + 9 * sin(angle),
              4.8,
              4.8,
              ink,
              0xffffff,
              0.65,
              (i + 1) / 8,
            );
          }
        }
        if (move == Move.sleep) {
          label("z", 6, -10 - 6 * cycle, 12, ink);
          label("Z", 15, -21 - 6 * cycle, 15, ink);
        }
        if (move == Move.dance) {
          for (const s of [-1, 1]) {
            group(0, 0, 0, s, 1, () => {
              for (const x of [36, 40]) {
                line([x, -6, x + 4 + sin(t * 8), 2, x, 10], ink, 1.4, true);
              }
            });
          }
          label("♥", 20 * cos(t), -36 + 3 * sin(t), 12, 0xf09e2f);
        }
        if (move == Move.dizzy) {
          for (let i = 0; i < 3; i++) {
            let b = t + i * 2.094;
            label("✦", 28 * cos(b), -32 + 6 * sin(b), 14, 0xf4ab00);
          }
        }
      } finally {
        if (voice != null) {
          speechBubble(voice, mirror);
        }
      }
    });
  }

  function speechBubble(voice, mirror) {
    let scale = voice.bubbleScale;
    if (scale <= 0.02) {
      return;
    }
    let y = pet.slender || pet == Pet.bunny ? -69 : -57;
    let x = (pet.bird || pet == Pet.burger ? -8 : -24) * mirror;
    let text = pet.family == "cats" ? "MEOW!" : pet.call.toUpperCase();
    group(x, y + sin(voice.elapsed * 9), 0.035 * mirror, 1, 1, () => {
      group(0, 0, 0, scale, scale, () => {
        oval(0, 0, 76, 28, 0xffffff, 0, 2.1);
        label(text, 0, 0, 16, 0, true);
      });
      let bottom = 14 * scale;
      oval(14 * mirror, bottom + 4, 8 * scale, 5.5 * scale, 0xffffff, 0, 1.3);
      oval(17 * mirror, bottom + 10, 4 * scale, 3.6 * scale, 0xffffff, 0, 1.2);
    });
  }

  function callMouth(voice, x, y) {
    let h = 2 + 6 * voice.opening;
    oval(x, y, 10, h, 0x86172e, 0x37121d, 0.8);
    oval(x, y + h * 0.23, 6, h * 0.42, 0xff8993);
    if (voice.opening > 0.4 && !pet.bird) {
      for (const side of [-1, 1]) {
        let dx = x + side * 3;
        let top = y - h * 0.34;
        polygon([dx - 1, top, dx + 1, top, dx, top + 1.8], 0xffffff);
      }
    }
  }

  function paws(hit, drag, jump) {
    let center = pet.slender ? -13 : 0;
    let target = pet.slender ? -25 : -35;
    let arm =
      pet == Pet.redPanda
        ? accent
        : pet == Pet.hamster
          ? 0xf5b2bc
          : sheep
            ? 0x211d23
            : pet.bird
              ? shade
              : coat;
    for (const s of [-1, 1])
      if (drag || hit.uses(s)) {
        let x = center + (pet.slender ? 11 : 13) * s;
        let y = (drag ? 17 : 12) - jump;
        let lift = drag ? 0 : hit.lift;
        let contact = drag ? 1 : hit.land;
        let tx = drag ? -17 + s * 9 : target + (hit.both ? s * 7 : 0);
        let endX = x + s * (pet.slender ? 20 : 22) * lift + (tx - x) * contact;
        let endY =
          26 -
          (pet.slender ? 33 : 30) * lift -
          jump +
          (drag ? 4 : 14) * contact;
        let path = [x, y, endX, endY];
        if (style.outlined) {
          line(path, style.border, 13);
        }
        line(path, arm, 10);
        oval(x, y, 13, 13, arm);
        if (pet == Pet.hermit) {
          oval(endX, endY, 15, 14, coat, style.outlined ? style.border : null);
          line([endX - 4, endY - 5, endX, endY], shade, 1.8);
        }
      }
    if (!drag && hit.land > 0.7) {
      group(target, 40, 0, hit.land, hit.land, () => {
        oval(0, 1, 41, 11, 0xffffff, 0xffffff, 1, 0.18);
        for (const x of [-1, 1]) {
          line([x * 11, 3, x * 15, 6], ink, 1.6);
        }
        line([0, 6, 0, 9], ink, 1.6);
      });
    }
  }

  function rolling(pose, mirror, look) {
    // Leave the contact shadow on the ground. Transform the actual body,
    // including its markings, rather than rotating a portrait in a disc.
    let tuck = pose.tuck;
    if (style.shaded)
      for (let i = 0; i < 5; i++) {
        oval(3, 31, 56 - i * 6, 12 - i, ink, null, 1.2, 0.031);
      }
    group(0, 5 + 2 * tuck, 0, mirror, 1, () => {
      group(0, 0, pose.angle, 1, 1, () => {
        group(0, -5, 0, 1, 1, () => {
          if (pet.slender) {
            silhouette(Move.roll, pose.angle, false, look, pose);
          } else {
            body(Move.roll, pose.angle, look, false, pose);
          }
        });
      });
    });
  }

  return (x, y, size, move, phase = 0, opts = {}) => {
    voice = opts.voice;
    c.save();
    c.lineJoin = c.lineCap = "round";
    try {
      if (opts.portrait) {
        group(x, y + size * 0.04, 0, size / 54, size / 54, () => {
          for (const pass of passes) {
            if (pet.meow && pet.slender)
              group(0, 6, 0, 0.92, 0.92, () =>
                meowHead(Move.walk, 0, pass, false),
              );
            else if (pet.meow)
              group(0, pet === Pet.bunny ? 4 : 0, 0, 0.68, 0.68, () =>
                meowSmall(Move.idle, 0, pass, true, 0, 0),
              );
            else if (pet.slender)
              group(12, 18, 0, 1, 1, () =>
                silhouetteFace(Move.walk, 0, pass, 0.7),
              );
            else smallFace(Move.walk, 0, pass, false);
          }
        });
      } else
        draw(
          { x, y },
          size,
          move,
          phase,
          opts.look ?? (move.walking ? vec(-1, 0) : vec(-0.5, 0.25)),
          !!opts.selected,
          opts.roll,
          opts.effort ?? 1,
        );
    } finally {
      c.restore();
    }
  };
}
