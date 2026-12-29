import AppKit

extension Art {
  func smallFace(_ move: Move, t: CGFloat, outline: Bool, rear: Bool) {
    let rear = rear && voice == nil
    let edge = style.border
    let white: CGFloat = outline ? 4 : 0
    let face = sheep ? 0x211d23 : coat
    if pet == .axolotl {
      for s: CGFloat in [-1, 1] {
        for a: CGFloat in [-0.8, -0.25, 0.3] {
          group(13 * s, 0, sx: s) {
            group(angle: a + sin(t) * 0.10) {
              line([0, 0, 9, 0, 15, -4], outline ? edge : accent, 5 + white, curve: true)
            }
          }
        }
      }
    }
    if sheep {
      for s: CGFloat in [-1, 1] { oval(18 * s, -3, 14 + white, 9 + white, outline ? edge : face) }
    }
    if pet == .duck { oval(-2, -15, 10 + white, 7 + white, outline ? edge : coat) }
    oval(0, 0, 37 + white, (pet == .axolotl ? 25 : 33) + white, outline ? edge : face)
    if pet == .frog || pet == .hermit {
      for x: CGFloat in [-11, 6] { oval(x, -10, 16 + white, 17 + white, outline ? edge : coat) }
    }
    if sheep {
      for x: CGFloat in [-12, 0, 12] { oval(x, -12, 18 + white, 14 + white, outline ? edge : coat) }
      for s: CGFloat in [-1, 1] {
        line(
          [15 * s, -7, 24 * s, -22, 11 * s, -17], outline ? edge : 0xe0ae54, 6 + white, curve: true)
      }
    }
    if pet.bird && !rear {
      oval(-16, 4, (pet == .duck ? 17 : 12) + white, 8 + white, outline ? edge : accent)
    }
    guard !outline && !rear else { return }
    if pet == .penguin { oval(-4, 4, 27, 24, cream) }
    if pet == .burger {
      for x: CGFloat in [-9, 0, 7] { oval(x, -10 + sin(x), 3, 1.6, cream) }
    }
    let raised = pet == .frog || pet == .hermit
    let y: CGFloat = raised ? -10 : 0
    for x: CGFloat in [-12, 4] {
      if pet.bird && x < 0 { continue }
      let px: CGFloat = pet.bird ? -7 : x
      if voice != nil {
        line([px - 3, y, px, y - 4, px + 3, y], sheep ? gold : ink, 1.7, curve: true)
      } else if move == .sleep || move == .dance {
        line([px - 3, y, px, y + 3, px + 3, y], sheep ? gold : ink, 1.6, curve: true)
      } else if move == .dizzy {
        line([px - 2, y - 2, px + 2, y + 2], sheep ? gold : ink, 1.4)
        line([px + 2, y - 2, px - 2, y + 2], sheep ? gold : ink, 1.4)
      } else {
        oval(px, y, 8, 9, 0x0e0c12, border: style.eyeColor(pet), width: 1.4)
        oval(px + 1, y - 2, 2, 2, 0xffffff)
      }
    }
    if let voice {
      if pet.bird { oval(-16, 5, pet == .duck ? 17 : 13, 11, accent) }
      callMouth(voice, x: pet.bird ? -16 : -4, y: raised ? 0 : 5)
    } else if pet.bird {
      oval(-16, 5, pet == .duck ? 17 : 12, 7, accent)
      line([-20, 5, -12, 5], 0xb66217, 1)
    } else {
      let h: CGFloat = raised ? 0 : 6
      line([-10, h, -5, h + 5, 1, h], sheep ? gold : ink, 1.1, curve: true)
    }
  }

  func body(
    _ move: Move, t: CGFloat, look: CGPoint, moving: Bool, roll: RollPose? = nil,
    effort: CGFloat = 1
  ) {
    let tuck = roll?.tuck ?? 0
    if pet.meow {
      for outline in passes {
        meowSmall(move, t: t, outline: outline, portrait: false, effort: effort, tuck: tuck)
      }
      return
    }
    let back = roll?.back ?? 0
    let sit = move.seated
    let sleep = move == .sleep
    let upright = pet.bird || pet == .burger
    let swing = moving ? sin(t) * (move == .run ? 7 : 5 * effort) : 0
    let press = sin(t / 2)
    let flat = pet == .axolotl || pet == .hermit
    group(0, sleep ? 12 : (flat ? 6 : 0), sy: sleep ? 0.6 : 1) {
      for outline in passes {
        let extra: CGFloat = outline ? 4 : 0
        let fill = outline ? style.border : coat
        let leg = outline ? style.border : (sheep ? 0x211d23 : (pet.bird ? accent : shade))
        if pet == .axolotl {
          let tail: [CGFloat] = [5, 8, 20, -6 * tuck, 38 - 19 * tuck, 13 + swing + 3 * tuck]
          line(tail, fill, 9 + extra, curve: true)
          if !outline { line(tail, accent, 1.5, curve: true) }
        }
        if pet == .spider && !sleep {
          for i in 0..<4 {
            for s: CGFloat in [-1, 1] {
              let step = swing * (i % 2 == 0 ? s : -s)
              let knee = CGFloat(28 + i * 3) * s * (1 - tuck * 0.5)
              let y = CGFloat(i * 7 - 12)
              line([9 * s, 5, knee, y + step, knee + 5 * s, y + 13 + step], leg, 4.6 + extra)
            }
          }
        } else if !sleep {
          for s: CGFloat in [-1, 1] {
            let x: CGFloat = (upright ? 8 : 15) * s * (1 - 0.35 * tuck)
            let y: CGFloat = (flat ? 18 : 26) - 11 * tuck
            let footY = move == .walk ? y - 5 * effort * pow(max(0, s * cos(t)), 2) : y + swing * s
            line([x, 12, x + swing * s, footY], leg, 8 + extra)
            oval(x + swing * s - 2, footY, 13 + extra, 8 + extra, leg)
          }
        }
        let height: CGFloat = (flat ? 22 : (upright ? 41 : 34)) + (flat ? 9 : 2) * tuck
        oval(3, 7, (upright ? 36 : 46) + extra, height + extra, fill)
        if !outline {
          if pet == .penguin || pet == .frog { oval(-3, 10, 28, 31, pet == .frog ? accent : cream) }
          if pet == .spider { for x: CGFloat in [9, 16] { oval(x, 6, 5, 7, accent) } }
          if pet == .burger {
            line([-18, 13, 19, 13], 0x7c4429, 9)
            line([-18, 8, 19, 8], 0xe34628, 5)
            line([-19, 5, -11, 8, 0, 5, 11, 8, 19, 5], accent, 4)
          }
          if pet == .frog {
            oval(16, 12, 20, 21, shade)
            oval(15, 11, 18, 20, coat)
          }
        }
        if sheep { group(4, 6) { frill(radius: 17, fill: fill, count: 10, width: 16 + extra) } }
        if pet == .hermit {
          oval(12, -5, 41 + extra, 42 + extra, outline ? style.border : accent)
          if !outline {
            var points = [CGFloat]()
            for i in 0...54 {
              let a = CGFloat(i) * 0.19
              points += [12 + cos(a) * a * 1.62, -5 + sin(a) * a * 1.62]
            }
            line(points, cream, 3.6)
          }
        }
        if !sleep && pet != .spider {
          for s: CGFloat in [-1, 1] {
            if move == .drag || (move.isStrike && Strike(progress: 0, move: move).uses(s)) {
              continue
            }
            let lift: CGFloat = move == .dance ? 16 * press : 9 * tuck
            let x: CGFloat = (upright ? 17 * s : -13 + 9 * s) * (1 - 0.4 * tuck)
            let y: CGFloat = flat ? 17 : 23
            let arm = outline ? style.border : (sheep ? leg : (pet.bird ? shade : coat))
            let end: CGFloat = x - lift * 0.65 + s * swing
            line([x, 5, end, y - lift], arm, 10 + extra)
            if pet == .hermit {
              oval(end, y - lift - 3, 16 + extra, 19 + extra, fill)
              if !outline { line([end - 5, y - lift - 11, end, y - lift - 5], shade, 2.4) }
            }
          }
        }
        let lift = voice?.intensity ?? 0
        let headY: CGFloat = upright ? -12 : (flat ? 2 : -6)
        let push: CGFloat = move.isStrike || move == .drag ? (flat ? -11 : -7) : 0
        group(
          (upright || sit || move.isStrike ? -6 * tuck : -13 + 3 * tuck) + 5 * back,
          headY - 3 * lift + push + swing * 0.2 + (upright ? 10 : 6) * tuck,
          angle: 0.23 * lift + (sleep ? -0.2 : (sit ? sin(t) * 0.13 : -0.55 * tuck)),
          sx: 1 - 0.18 * tuck - 0.19 * back, sy: 1 - 0.18 * tuck - 0.19 * back
        ) {
          smallFace(move, t: t, outline: outline, rear: (moving && look.y < -0.68) || back > 0.54)
        }
      }
    }
  }
}
