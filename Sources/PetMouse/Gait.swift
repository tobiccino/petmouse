import AppKit

// Local coordinates face left. Project the shoulder-to-hip axis onto the
// desktop, keeping the feet below the spine even on vertical runs.
struct Gait {
  let running: Bool
  let time: CGFloat
  let direction: CGPoint
  let shoulder: CGPoint
  let hip: CGPoint
  let lift: CGFloat
  let effort: CGFloat

  init(running: Bool, time t: CGFloat, heading: CGPoint, effort: CGFloat = 1) {
    self.effort = running ? 1 : effort
    self.running = running
    time = t
    let unit = heading.length < 0.1 ? CGPoint(x: -1, y: 0) : heading * (1 / heading.length)
    direction = CGPoint(x: -abs(unit.x), y: unit.y * 0.61)
    let reach: CGFloat = running ? 15 + 6 * sin(t) : 13 + effort * 0.7 * cos(2 * t)
    lift = running ? 8 * pow(sin(t), 2) : effort * (1 - cos(2 * t))
    let bounce = running ? 3 * cos(t) : effort * 1.2 * sin(t * 2)
    let middle = CGPoint(x: 0, y: 6 - lift)
    shoulder = middle + direction * reach + CGPoint(x: 0, y: -bounce)
    hip = middle - direction * reach + CGPoint(x: 0, y: bounce)
  }

  struct Leg {
    let joint: CGPoint
    let knee: CGPoint
    let paw: CGPoint
  }

  func leg(front: Bool, near: Bool) -> Leg {
    let side: CGFloat = near ? 1 : -1
    let axis: CGFloat = front ? 1 : -1
    let joint = (front ? shoulder : hip) + CGPoint(x: direction.y * side * 9, y: side * 1.6)
    if !running {
      // Alternate the planted paw and the lifted paw. Stagger the hind
      // foot slightly behind its diagonal partner for a four-beat walk.
      let beat = time / (2 * .pi) + (near == front ? 0 : 0.5) + (front ? 0 : 0.12)
      let u = beat - floor(beat)
      let planted: CGFloat = 0.59
      let swing = max(0, (u - planted) / (1 - planted))
      let step = u < planted ? 1 - 2 * u / planted : 2 * swing * swing * (3 - 2 * swing) - 1
      let raise = pow(sin(.pi * swing), 2) * effort
      let forward = direction * (11 * effort * step)
      let paw = CGPoint(
        x: joint.x + forward.x,
        y: 26 + side * 1.5 + direction.y * axis * 10 + forward.y - raise * 7)
      let knee = (joint + paw) * 0.5 - direction * (axis * (2 + 5 * raise))
      return Leg(joint: joint, knee: knee, paw: paw)
    }
    let angle = time + 0.26 * side - 0.23 * axis
    let swing = axis * (4 + 20 * sin(angle))
    let fold = max(0, -cos(angle) * axis)
    let ground = 25 + side * 2 - lift - fold * 9
    let forward = direction * swing
    let paw = CGPoint(
      x: joint.x + forward.x,
      y: ground + direction.y * axis * 13 + forward.y * 0.68)
    let knee = (joint + paw) * 0.5 - direction * (axis * (4 + 4 * fold))
    return Leg(joint: joint, knee: knee, paw: paw)
  }
}

extension Art {
  func drawStride(_ gait: Gait, outline: Bool) {
    let head =
      gait.shoulder
      + CGPoint(x: 5 * gait.direction.x, y: (gait.running ? -15 : -18) + 5 * gait.direction.y)
    let away = gait.direction.y < -0.40
    let fill = outline ? style.border : coat
    let extra: CGFloat = outline ? 4.6 : 0
    let axis = gait.direction
    let hip = gait.hip
    let shoulder = gait.shoulder
    let longFur = pet == .wolf || pet == .persian || pet == .ragdoll
    let tailLength: CGFloat = pet.shortTail ? 8 : (gait.running ? 33 : 16)
    let tailLift: CGFloat = pet.shortTail ? 5 : (gait.running ? 12 : 39)
    let sway = sin(gait.time - 0.9) * gait.effort
    let tip =
      hip - axis * tailLength
      + CGPoint(
        x: (gait.running ? axis.y * 7 : 4) * sway, y: -tailLift + (gait.running ? 7 : 2) * sway)

    func tail() {
      if pet.meow {
        group(hip.x, hip.y, angle: atan2(-axis.y, -axis.x) - 0.3, sx: 1 - abs(axis.y) * 0.55) {
          meowTail(6.5 * sway, outline: outline)
        }
        return
      }
      let color = pet == .possum || pet == .ragdoll ? accent : coat
      let width: CGFloat = longFur ? 12 : (pet.shortTail ? 10 : 5)
      let bend =
        (hip + tip) * 0.5
        + CGPoint(x: -axis.x * (gait.running ? 4 : 11), y: 5 * cos(gait.time) * gait.effort)
      let path = [hip.x, hip.y, bend.x, bend.y, tip.x, tip.y]
      if away && !outline {
        line(path, pet == .cat ? 0x252525 : shade, width + 1.4, curve: true)
      }
      line(path, outline ? style.border : color, width + extra, curve: true)
      if pet == .lion { oval(tip.x, tip.y, 10 + extra, 12 + extra, outline ? fill : accent) }
      if !outline && (pet == .tiger || pet == .fold || pet == .bengal) {
        for u: CGFloat in [0.44, 0.65, 0.86] {
          let p = hip * ((1 - u) * (1 - u)) + bend * (2 * u * (1 - u)) + tip * (u * u)
          oval(p.x, p.y, 5, 5, ink)
        }
      }
    }

    func legs(near: Bool) {
      for front in [false, true] {
        let leg = gait.leg(front: front, near: near)
        let footColor = pet == .redPanda ? accent : pet == .panda ? ink : (near ? coat : shade)
        let color = outline ? fill : footColor
        line([leg.joint.x, leg.joint.y, leg.knee.x, leg.knee.y], color, 14 + extra)
        line([leg.knee.x, leg.knee.y, leg.paw.x, leg.paw.y], color, 10 + extra)
        oval(
          leg.paw.x, leg.paw.y, 12 + extra, 10 + extra,
          pet.meow && !outline ? (pet == .fox ? 0x42281f : accent) : color)
      }
    }

    if !away { tail() }
    legs(near: false)
    let width: CGFloat = (pet.round || longFur) ? 31 : 25
    let arch =
      (shoulder + hip) * 0.5 + CGPoint(x: 0, y: gait.running ? -4 + 5 * sin(gait.time) : -2)
    line([shoulder.x, shoulder.y, arch.x, arch.y, hip.x, hip.y], fill, width + extra, curve: true)
    oval(hip.x, hip.y, width + extra, width + extra, fill)
    if !outline {
      group(arch.x, arch.y) {
        switch pet {
        case .redPanda: oval(0, 6, 26, 11, accent)
        case .corgi, .shiba, .fox: oval(-5, 4, 17, 16, accent)
        case .tiger, .bengal, .fold:
          for x: CGFloat in [-6, 0, 6] { line([x, -8, x + 2, 0], pet == .tiger ? ink : accent, 3) }
        case .bobtail, .jack: oval(2, -3, 13, 13, accent)
        case .collie, .munchkin: oval(-3, 6, 18, 9, cream)
        default: break
        }
      }
    }
    legs(near: true)
    if away { tail() }
    let profile = min(1, abs(axis.x) * 1.25)
    let widthScale = 1 - 0.16 * profile
    let lift = voice?.intensity ?? 0
    group(
      head.x, head.y - 3 * lift, angle: 0.28 * lift - gait.direction.y * 0.22, sx: widthScale,
      sy: 0.9
    ) {
      if pet.meow {
        meowHead(
          gait.running ? .run : .walk, t: gait.time, outline: outline, rear: away && voice == nil)
        return
      }
      group(12, 16) {
        silhouetteFace(
          gait.running ? .run : .walk, t: gait.time, outline: outline,
          front: 1 - profile, rear: away)
      }
    }
  }

  func locomotion(_ move: Move, t: CGFloat, heading: CGPoint, effort: CGFloat) {
    let gait = Gait(running: move == .run, time: t, heading: heading, effort: effort)
    let breadth = 36 + abs(gait.direction.x) * (gait.running ? 45 : 24)
    for i in 0..<5 where style.shaded {
      let v = CGFloat(i)
      oval(0, 31, breadth - v * 5, 13 - v * 2, 0, alpha: 0.033 - gait.lift * 0.0017)
    }
    if pet.meow && !pet.slender {
      body(move, t: t, look: heading, moving: true, effort: effort)
    } else if pet.slender {
      group(
        0, (pet == .munchkin || pet == .corgi) ? 5 : 0,
        sy: (pet == .munchkin || pet == .corgi) ? 0.83 : 1
      ) {
        for outline in passes { drawStride(gait, outline: outline) }
      }
    } else {
      let tilt: CGFloat = gait.running ? 0.10 * cos(t) : 0.04 * cos(t) * effort
      group(0, -gait.lift, angle: tilt, sx: 1 + (gait.running ? 0.13 * sin(t) : 0)) {
        body(move, t: t, look: heading, moving: true, effort: effort)
      }
    }
  }
}
