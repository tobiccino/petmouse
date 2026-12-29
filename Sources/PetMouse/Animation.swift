import AppKit

// Shared beat for paws, wings, flippers and claws. The striking paw lifts
// first, then sweeps down to the hotspot before the body recovers.
struct Strike {
  let progress: CGFloat
  let move: Move
  var lift: CGFloat { smooth(0, 0.22) * (1 - smooth(0.27, 0.52)) }
  var land: CGFloat { smooth(0.27, 0.53) * (1 - smooth(0.7, 1)) }
  var both: Bool { move == .both }
  func smooth(_ start: CGFloat, _ end: CGFloat) -> CGFloat {
    let u = min(1, max(0, (progress - start) / (end - start)))
    return u * u * (3 - 2 * u)
  }
  func uses(_ side: CGFloat) -> Bool {
    both || (move == .left && side > 0) || (move == .right && side < 0)
  }
}

extension Art {
  func draw(
    at p: CGPoint, size: CGFloat, move: Move, phase: CGFloat,
    look: CGPoint = .init(x: -0.5, y: 0.25), selected: Bool = false,
    roll: RollPose? = nil, stepAmount: CGFloat = 1
  ) {
    let cycle = phase - floor(phase)
    if move == .call {
      var actor = self
      actor.voice = VolumeCall(
        elapsed: cycle * move.duration, remaining: (1 - cycle) * move.duration, level: 0.7)
      actor.draw(at: p, size: size, move: .idle, phase: phase, look: look, selected: selected)
      return
    }
    let t = cycle * 2 * CGFloat.pi
    let mirror: CGFloat = look.x > 0.08 ? -1 : 1
    let hit = Strike(progress: cycle, move: move)
    let swat = move.isStrike
    let drag = move == .drag
    let curl = move == .lie ? cycle : (move == .wake ? 1 - cycle : 0)
    let lift = swat ? hit.lift : 0
    let land = swat ? hit.land : 0
    let jump: CGFloat = hit.both ? 12 * lift : 3 * lift
    let breath: CGFloat = move == .sleep ? 0.045 * sin(t) : 0.015 * cos(t)
    let squash: CGFloat = (drag ? 0.32 : 0) + 0.27 * land + 0.46 * curl
    let lean: CGFloat = swat && !hit.both ? (move == .left ? -1 : 1) * 0.16 * lift : 0
    let shake: CGFloat = move == .dance ? 2.4 * sin(t * 10) : 0
    let height: CGFloat = (drag ? 9 : 0) + 8 * land - jump + 13 * curl
    group(p.x, p.y, sx: size / 100, sy: size / 100) {
      defer { if let voice { speechBubble(voice, mirror: mirror) } }
      if selected { oval(0, 27, 78, 23, 0xffca49) }
      if move == .roll {
        rolling(roll ?? RollPose(phase: cycle), mirror: mirror, look: look)
        return
      }
      if move.walking {
        group(sx: mirror) { locomotion(move, t: t, heading: look, effort: stepAmount) }
        return
      }
      group(
        shake, height, angle: mirror * lean,
        sx: mirror * (1 + squash * 0.21),
        sy: 1 - squash + breath
      ) {
        if pet.slender {
          silhouette(move, t: t, moving: false, look: look)
        } else {
          let spin = move == .dance
          let hop: CGFloat = spin ? 13 * abs(sin(t)) : 0
          let turn: CGFloat = spin ? cos(t) : 1
          let fallen = move == .dizzy
          if style.shaded {
            oval(2, 30, 60 - hop, 11, 0x493427, alpha: 0.12)
            oval(0, 29, 41 - hop, 6, 0x493427, alpha: 0.09)
          }
          group(
            0, -hop + (fallen ? 5 : 0), angle: fallen ? min(1, cycle * 2.7) * CGFloat.pi * 3 : 0,
            sx: (turn < 0 ? -1 : 1) * max(0.64, abs(turn))
          ) {
            body(move, t: t, look: look, moving: false)
          }
        }
      }
      if swat || drag {
        group(sx: mirror) { paws(hit, drag: drag, jump: jump) }
      }
      if move == .load {
        for i in 0..<8 {
          let angle = CGFloat(i) * CGFloat.pi / 4 + t
          oval(
            24 * mirror + 9 * cos(angle), -27 + 9 * sin(angle), 4.8, 4.8, ink, border: 0xffffff,
            width: 0.65, alpha: CGFloat(i + 1) / 8)
        }
      }
      if move == .sleep {
        label("z", at: 6, -10 - 6 * cycle, size: 12, fill: ink)
        label("Z", at: 15, -21 - 6 * cycle, size: 15, fill: ink)
      }
      if move == .dance {
        for s: CGFloat in [-1, 1] {
          group(sx: s) {
            for x: CGFloat in [36, 40] {
              line([x, -6, x + 4 + sin(t * 8), 2, x, 10], ink, 1.4, curve: true)
            }
          }
        }
        label("♥", at: 20 * cos(t), -36 + 3 * sin(t), size: 12, fill: 0xf09e2f)
      }
      if move == .dizzy {
        for i in 0..<3 {
          let b = t + CGFloat(i) * 2.094
          label("✦", at: 28 * cos(b), -32 + 6 * sin(b), size: 14, fill: 0xf4ab00)
        }
      }
    }
  }

  private func speechBubble(_ voice: VolumeCall, mirror: CGFloat) {
    let scale = voice.bubbleScale
    guard scale > 0.02 else { return }
    let y: CGFloat = pet.slender || pet == .bunny ? -69 : -57
    let x: CGFloat = (pet.bird || pet == .burger ? -8 : -24) * mirror
    let text = pet.family == .cats ? "MEOW!" : pet.profile.call.uppercased()
    group(x, y + sin(voice.elapsed * 9), angle: 0.035 * mirror) {
      group(sx: scale, sy: scale) {
        oval(0, 0, 76, 28, 0xffffff, border: 0, width: 2.1)
        label(text, at: 0, 0, size: 16, fill: 0, weight: .bold)
      }
      let bottom = 14 * scale
      oval(14 * mirror, bottom + 4, 8 * scale, 5.5 * scale, 0xffffff, border: 0, width: 1.3)
      oval(17 * mirror, bottom + 10, 4 * scale, 3.6 * scale, 0xffffff, border: 0, width: 1.2)
    }
  }

  func callMouth(_ voice: VolumeCall, x: CGFloat, y: CGFloat) {
    let h = 2 + 6 * voice.opening
    oval(x, y, 10, h, 0x86172e, border: 0x37121d, width: 0.8)
    oval(x, y + h * 0.23, 6, h * 0.42, 0xff8993)
    if voice.opening > 0.4 && !pet.bird {
      for side: CGFloat in [-1, 1] {
        let dx = x + side * 3
        let top = y - h * 0.34
        polygon([dx - 1, top, dx + 1, top, dx, top + 1.8], fill: 0xffffff)
      }
    }
  }

  private func paws(_ hit: Strike, drag: Bool, jump: CGFloat) {
    let center: CGFloat = pet.slender ? -13 : 0
    let target: CGFloat = pet.slender ? -25 : -35
    let arm =
      pet == .redPanda
      ? accent : pet == .hamster ? 0xf5b2bc : sheep ? 0x211d23 : (pet.bird ? shade : coat)
    for s: CGFloat in [-1, 1] where drag || hit.uses(s) {
      let x = center + (pet.slender ? 11 : 13) * s
      let y: CGFloat = (drag ? 17 : 12) - jump
      let lift: CGFloat = drag ? 0 : hit.lift
      let contact: CGFloat = drag ? 1 : hit.land
      let tx: CGFloat = drag ? -17 + s * 9 : target + (hit.both ? s * 7 : 0)
      let endX = x + s * (pet.slender ? 20 : 22) * lift + (tx - x) * contact
      let endY = 26 - (pet.slender ? 33 : 30) * lift - jump + (drag ? 4 : 14) * contact
      let path = [x, y, endX, endY]
      if style.outlined { line(path, style.border, 13) }
      line(path, arm, 10)
      oval(x, y, 13, 13, arm)
      if pet == .hermit {
        oval(endX, endY, 15, 14, coat, border: style.outlined ? style.border : nil)
        line([endX - 4, endY - 5, endX, endY], shade, 1.8)
      }
    }
    if !drag && hit.land > 0.7 {
      group(target, 40, sx: hit.land, sy: hit.land) {
        oval(0, 1, 41, 11, 0xffffff, border: 0xffffff, width: 1, alpha: 0.18)
        for x: CGFloat in [-1, 1] { line([x * 11, 3, x * 15, 6], ink, 1.6) }
        line([0, 6, 0, 9], ink, 1.6)
      }
    }
  }

  private func rolling(_ pose: RollPose, mirror: CGFloat, look: CGPoint) {
    // Leave the contact shadow on the ground. Transform the actual body,
    // including its markings, rather than rotating a portrait in a disc.
    let tuck = pose.tuck
    for i in 0..<5 where style.shaded {
      oval(3, 31, 56 - CGFloat(i) * 6, 12 - CGFloat(i), ink, alpha: 0.031)
    }
    group(0, 5 + 2 * tuck, sx: mirror) {
      group(angle: pose.angle) {
        group(0, -5) {
          if pet.slender {
            silhouette(.roll, t: pose.angle, moving: false, look: look, roll: pose)
          } else {
            body(.roll, t: pose.angle, look: look, moving: false, roll: pose)
          }
        }
      }
    }
  }

  func yarn(at p: CGPoint, angle: CGFloat, size: CGFloat = 36) {
    group(p.x, p.y, sx: size / 36, sy: size / 36) {
      oval(3, 17, 40, 8, ink, alpha: 0.12)
      line([-40, 25, -36, 17, -29, 20], 0xe7a020, 2, curve: true)
      line([-29, 20, -20, 24, -9, 13], 0xe7a020, 2, curve: true)
      group(angle: angle) {
        oval(0, 0, 36, 36, 0xffc636, border: 0xfff3cc, width: 2)
        c.clip(to: CGRect(x: -17, y: -17, width: 34, height: 34))
        c.addEllipse(in: CGRect(x: -17, y: -17, width: 34, height: 34))
        c.clip()
        for i in stride(from: CGFloat(-18), through: 18, by: 4) {
          line([i, -18, i - 9, 0, i, 18], 0xd88910, 1.6, curve: true)
        }
        for i in stride(from: CGFloat(-5), through: 8, by: 4) {
          line([-18, i - 7, 0, i + 13, 18, i + 1], 0xffcd40, 4, curve: true)
          line([-18, i - 7, 0, i + 13, 18, i + 1], 0xd88910, 1.5, curve: true)
        }
      }
    }
  }
}
