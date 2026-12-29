import AppKit

// Coordinates in the supplied 322 × 281 reference, translated by (-209, -135).
// A white underpaint pass follows the moving parts without outlining their seams.
extension Art {
  func silhouette(_ move: Move, t: CGFloat, moving: Bool, look: CGPoint, roll: RollPose? = nil) {
    let lift = voice?.intensity ?? 0
    let sit = move.seated
    let curled = move == .sleep
    let dance = move == .dance
    let leap = dance ? abs(sin(t)) * 14 : 0
    let stride = moving ? sin(t) * (move == .run ? 1.45 : 1) : 0
    let step = moving ? abs(stride) * 5 : 0
    let turn = dance ? cos(t) : 1
    let face: CGFloat =
      move.isStrike ? 1 : (sit || dance ? 0.75 : max(0, min(1, (0.52 - abs(look.x)) * 1.8)))
    let rot: CGFloat = move == .dizzy ? min(1, t * 0.44) * CGFloat.pi * 3 : 0
    let tuck = roll?.tuck ?? 0
    let back = roll?.back ?? 0
    if roll == nil && style.shaded {
      for i in 0..<9 {
        let d = CGFloat(i)
        group(9, 32, angle: -0.27) {
          oval(-4, 0, 60 - 4 * d, 24 - 1.6 * d, 0, alpha: 0.011)
          oval(24, 0, 38 - 2 * d, 11 - d, 0, alpha: 0.007)
          oval(-10, 4, 40 - 2 * d, 14 - d, 0, alpha: 0.006)
        }
      }
    }
    if pet.meow {
      for outline in passes { meowQuad(move, t: t, outline: outline, look: look, tuck: tuck) }
      return
    }
    group(
      0, -leap - step + (curled ? 12 : 0), angle: rot + stride * 0.08,
      sx: (turn < 0 ? -1 : 1) * max(0.55, abs(turn)),
      sy: pet == .munchkin ? 0.83 : 1
    ) {
      for outline in passes {
        if sit || curled {
          let b = bezier(
            .init(x: -20, y: -10),
            [
              [-18, -24, 9, -21, 15, 0],
              [23, 17, 23, 24, 11, 30],
              [5, 34, -10, 34, -21, 31],
              [-30, 27, -23, 14, -20, -10],
            ])
          group(sx: curled ? 1.3 : 1, sy: curled ? 0.62 : 1) {
            let end: CGFloat = pet.shortTail ? 17 : (curled ? 31 : 40)
            let tailPoints: [CGFloat] = [12, 23, 30, 26, end, 19 + sin(t) * 3]
            let tailWeight: CGFloat = pet == .ragdoll || pet == .persian || pet == .wolf ? 15 : 7
            line(
              tailPoints, outline ? style.border : (pet == .possum ? accent : coat),
              tailWeight + (outline ? 5 : 0), curve: true)
            if !outline && pet == .tiger {
              for x: CGFloat in [20, 27, 34] { line([x, 20, x, 25], ink, 3) }
            }
            if pet == .lion {
              oval(
                end, 19 + sin(t) * 3, outline ? 17 : 12, outline ? 15 : 10,
                outline ? style.border : accent)
            }
            paint(b, outline: outline, fill: coat)
            if !outline && !curled {
              if pet == .collie || pet == .munchkin || pet == .otter || pet == .tiger
                || pet == .wolf
              {
                oval(-10, 9, 17, 28, cream)
              }
              if pet == .panda {
                line([-18, 4, -15, 21], ink, 12)
                line([1, 2, -3, 19], ink, 12)
                oval(-17, 26, 15, 13, ink)
                oval(6, 26, 15, 13, ink)
              }
              if pet == .tiger {
                for y: CGFloat in [6, 12, 18] { line([8, y, 16, y - 3], ink, 2.5) }
              }
              line([-14, 13, -14, 24, -17, 31], pet == .cat ? 0x282828 : shade, 0.95, curve: true)
              line([-2, 13, -3, 24, -6, 32], pet == .cat ? 0x282828 : shade, 0.95, curve: true)
              if pet == .bengal || pet == .fold {
                for x: CGFloat in [4, 11, 18] { line([x, 18, x + 4, 26], accent, 3) }
              }
            }
          }
        } else if back <= 0.68 {
          silhouetteBody(move, t: t, moving: moving, outline: outline, tuck: tuck)
        }
        let crouch: CGFloat = move == .drag ? 5 : -3 * lift
        group(
          sit ? 4 : 0, (curled ? 13 : crouch) + stride * 1.4,
          angle: curled ? -0.24 : (sit ? 0.08 * sin(t) : 0)
        ) {
          let scale = 1 - 0.11 * tuck - 0.27 * back
          group(
            -12 + 5 * back, -16 + 16 * tuck + 4 * back, angle: 0.27 * lift - tuck * 0.6, sx: scale,
            sy: scale
          ) {
            group(12, 16) {
              silhouetteFace(
                move, t: t, outline: outline, front: face * (1 - tuck),
                rear: (moving && look.y < -0.65) || back > 0.54)
            }
          }
        }
        if back > 0.68 {
          silhouetteBody(move, t: t, moving: false, outline: outline, tuck: tuck)
        }
      }
    }
  }
  func bezier(_ start: CGPoint, _ segments: [[CGFloat]]) -> CGPath {
    let p = CGMutablePath()
    p.move(to: start)
    for s in segments {
      p.addCurve(
        to: .init(x: s[4], y: s[5]), control1: .init(x: s[0], y: s[1]),
        control2: .init(x: s[2], y: s[3]))
    }
    p.closeSubpath()
    return p
  }

  func paint(_ path: CGPath, outline: Bool, fill: Int) {
    c.addPath(path)
    c.setLineJoin(.round)
    if outline {
      c.setStrokeColor(color(style.border, alpha: 0.94))
      c.setLineWidth(5.6)
      c.strokePath()
    } else if !style.shaded || shade == fill {
      c.setFillColor(color(fill))
      c.fillPath()
    } else {
      c.saveGState()
      c.clip()
      let r = path.boundingBoxOfPath
      let ramp = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [color(fill), color(shade)] as CFArray, locations: [0, 1])!
      c.drawLinearGradient(
        ramp, start: .init(x: r.midX, y: r.minY), end: .init(x: r.maxX, y: r.maxY),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
      c.restoreGState()
    }
  }

  private var faceOutline: CGPath {
    if pet.round {
      return CGPath(ellipseIn: CGRect(x: -31, y: -30, width: 40, height: 37), transform: nil)
    }
    let fold = pet == .fold || pet == .jack
    let extra: CGFloat = pet == .sphynx ? 5 : 0
    return bezier(
      .init(x: -30, y: -10),
      [
        [-30, -18, -25 - extra, fold ? -30 : -42 - extra, -19 - extra, fold ? -30 : -41 - extra],
        [-15, fold ? -31 : -41, -14, -25, -10, -26],
        [-6, -26, -5, fold ? -30 : -36, extra, fold ? -30 : -35 - extra],
        [3 + extra, fold ? -30 : -34 - extra, 5 + extra, -20, 7, -12],
        [10, -1, 3, 6, -6, 6],
        [-18, 6, -30, 2, -30, -10],
      ])
  }

  func silhouetteFace(
    _ move: Move, t: CGFloat, outline: Bool, front: CGFloat = 0, rear: Bool = false
  ) {
    let shape = faceOutline
    if pet.round {
      if pet == .lion {
        group(-11, -11) {
          frill(
            radius: 19, fill: outline ? style.border : accent, count: 13, width: outline ? 20 : 15)
        }
      }
      if pet == .capybara {
        oval(-12, -35, outline ? 22 : 17, outline ? 22 : 17, outline ? style.border : 0xff9914)
        if !outline { oval(-8, -42, 7, 4, 0x699638) }
      }
      for x: CGFloat in [-25, 3] {
        let earSize: CGFloat = (pet == .possum || pet == .panda ? 16 : 11) + (outline ? 5 : 0)
        oval(
          x, -26, earSize, earSize,
          outline ? style.border : (pet == .possum || pet == .panda ? ink : shade))
      }
    }
    paint(shape, outline: outline, fill: coat)
    guard !outline else { return }
    if pet == .cat {
      line([6, -16, 12, 1, -4, 6], 0x292929, 0.85, curve: true)
    } else {
      c.saveGState()
      c.addPath(shape)
      c.clip()
      if pet == .fold || pet == .bengal || pet == .tiger {
        let stripe = pet == .tiger ? ink : accent
        for x: CGFloat in [-19, -14, -9] { line([x, -27, x - 1, -21], stripe, 2.3) }
        line([1, -12, 7, -16], stripe, 1.9)
        line([1, -8, 7, -11], stripe, 1.9)
      }
      if pet == .bobtail || pet == .jack {
        oval(-25, -26, 16, 29, pet == .jack ? accent : ink)
        oval(0, -20, 17, 35, accent)
      }
      if pet == .ragdoll || pet == .wolf {
        oval(-24, -12, 21, 25, pet == .wolf ? shade : accent)
        oval(-7, -10, 17, 25, pet == .wolf ? shade : accent)
      }
      if pet == .collie || pet == .spitz || pet == .munchkin || pet == .wolf {
        oval(-19, -1, 20, 11, cream)
        if pet == .collie { polygon([-23, -25, -19, -25, -16, 0, -24, 0], fill: cream) }
      }
      if pet == .panda {
        for x: CGFloat in [-21, -4] { oval(x, -8, 15, 18, 0x222029) }
      }
      if pet == .possum { oval(-15, -8, 34, 36, 0xfff6ec) }
      if [.tiger, .lion, .otter, .capybara].contains(pet) {
        oval(-21 + 9 * front, 0, 24, 13, pet == .capybara ? accent : cream)
      }
      if !pet.round && pet != .fold && pet != .jack {
        polygon([-27, -24, -19, -37, -17, -25], fill: 0xefaca2)
        polygon([-5, -23, 0, -32, 4, -19], fill: 0xefaca2)
      }
      c.restoreGState()
    }
    if rear && voice == nil { return }
    let front = front + (1 - front) * (voice?.intensity ?? 0)
    let ring = style.eyeColor(pet)
    for near in [false, true] {
      if move.walking && !near && front < 0.35 { continue }
      let x: CGFloat =
        near ? -14.9 + front * 10 - (move.walking ? 8 * (1 - front) : 0) : -26.6 + front * 8
      let y: CGFloat = near ? -4.8 - front * 2 : -8.6 + front * 1.8
      let w: CGFloat = near ? 8.0 : 4.1 + front * 3.9
      group(x, y, angle: (1 - front) * (near ? 0.21 : -0.1)) {
        if voice != nil {
          line(
            [-3.6, 0, 0, -4.5, 3.6, 0],
            [.persian, .bobtail, .possum, .tiger, .lion, .spitz, .bengal, .sphynx, .fold, .jack]
              .contains(pet) ? ink : ring, 1.7, curve: true)
        } else if move == .sleep || move == .dance {
          line([-w / 2, 0, 0, move == .sleep ? 3 : -3, w / 2, 0], ring, 1.4, curve: true)
        } else if move == .dizzy {
          line([-2, -2, 2, 2], ring, 1.5)
          line([-2, 2, 2, -2], ring, 1.5)
        } else {
          oval(0, 0, w, 8.3, 0, border: ring, width: 1.35)
          if pet != .cat { oval(0.6, -1.6, 1.8, 1.8, 0xffffff) }
        }
      }
    }
    let x: CGFloat = -21 + 9 * front
    if let voice {
      callMouth(voice, x: x, y: -1)
    } else if pet != .cat {
      let snout = pet.family == .dogs || pet.family == .wild
      oval(x, -1, snout ? 6 : 3, snout ? 4 : 2.1, snout && pet != .possum ? ink : 0xff9294)
    }
  }

  private func silhouetteBody(_ move: Move, t: CGFloat, moving: Bool, outline: Bool, tuck: CGFloat)
  {
    let stride = moving ? sin(t) * (move == .run ? 1.6 : 1) : 0
    let left: CGFloat = move == .right || move == .both ? -1.3 : 0
    let right: CGFloat = move == .left || move == .both ? -1.3 : 0
    let sway: CGFloat = moving ? sin(t) * 4 : 1.4 * sin(t)
    let tip: CGFloat = pet.shortTail ? -16 : -46
    let x: CGFloat = 29 + sway
    var segments: [[CGFloat]] = [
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
    ]
    if tuck > 0 {
      // Pull the tail down the right flank, arch the spine and fold the
      // feet under the chest. Each curve corresponds to the standing pose.
      let folded: [[CGFloat]] = [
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
      ]
      for i in segments.indices {
        for j in segments[i].indices {
          segments[i][j] += (folded[i][j] - segments[i][j]) * tuck
        }
      }
      if !pet.shortTail {
        let sweep = 23 * sin(.pi * tuck)
        // The tip trails the pelvis before wrapping against the flank.
        segments[2][2] += sweep
        segments[2][4] += sweep
        for j in [0, 2, 4] { segments[3][j] += sweep }
        segments[4][0] += sweep
      }
    }
    let path = bezier(.init(x: -22, y: 1), segments)
    paint(path, outline: outline, fill: coat)
    if outline { return }
    group {
      c.addPath(path)
      c.clip()
      if pet == .fold || pet == .bengal || pet == .tiger {
        let stripe = pet == .tiger ? ink : accent
        for i: CGFloat in [0, 1, 2, 3] {
          line([18, -18 - i * 6, 36, -14 - i * 6], stripe, 2.4)
          if pet == .bengal {
            oval(11 + i * 2, 4 - i * 5, 4, 4, accent)
          } else {
            line([8, i * 5 - 8, 22, i * 5 - 5], stripe, 2.5)
          }
        }
      }
      if pet == .bobtail || pet == .jack { oval(14, -9, 24, 20, accent) }
      if pet == .ragdoll { line([24, -5, 28, -44], accent, 14) }
      if pet == .possum { line([24, -5, 28, -44], accent, 14) }
      if pet == .panda {
        oval(16, 18, 21, 24, ink)
        oval(-17, 28, 34, 32, ink)
      }
      if pet == .munchkin || pet == .collie { oval(-20, 20, 24, 35, cream) }
    }
    if pet == .lion { oval(segments[3][4], segments[3][5] + 2, 11, 13, accent) }
  }
}
