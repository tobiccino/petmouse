import AppKit

// Adapted from Lergo55/meow-cursor, src/shared/petRenderer.js (MIT).
// See ThirdParty/MeowCursor.LICENSE.txt. Coordinates are local to each part.
extension Art {
  func meowEyes(_ move: Move, small: Bool) {
    let y: CGFloat = small ? -4.2 : -0.6
    let ring = style.eyeColor(pet)
    for s: CGFloat in [-1, 1] {
      let x: CGFloat = (small ? -2.15 : -2.4) + s * (small ? 7.35 : 6.4)
      if move == .sleep || move == .dance || voice != nil {
        line([x - 3.4, y, x, y + (move == .sleep ? 4 : -4), x + 3.4, y], ink, 1.65, curve: true)
      } else if move == .dizzy {
        line([x - 2, y - 2, x + 2, y + 2], ink, 1.6)
        line([x + 2, y - 2, x - 2, y + 2], ink, 1.6)
      } else {
        oval(x, y, 7.1, 7.6, 0x21191a, border: ring, width: 1.25)
        oval(x - 1, y - 1.4, 2.3, 2.3, 0xffffff)
        oval(x + 1.4, y + 1, 1, 1, 0xffeadb)
      }
      oval(
        -2.2 + s * (small ? 12.35 : 11.4), y + 6, small ? 9.6 : 7, small ? 6 : 4, 0xf68092,
        alpha: small ? 0.42 : 0.27)
    }
    oval(-2.2, y + 4.6, 5, 3.3, small ? 0xf08298 : 0x261b17)
    if let voice {
      callMouth(voice, x: -2.2, y: y + 10)
    } else if move != .sleep {
      for s: CGFloat in [-1, 1] {
        line([-2.2, y + 6, -2.2 + 2 * s, y + 9.6, -2.2 + 4 * s, y + 7], 0x332420, 1.3, curve: true)
      }
    }
  }

  func meowHead(_ move: Move, t: CGFloat, outline: Bool, rear: Bool) {
    let panda = pet == .redPanda
    for s: CGFloat in [-1, 1] {
      let size: CGFloat = s < 0 ? 0.94 : 1
      if panda {
        oval(
          12.5 * s, -12, outline ? 22 : 16.8, outline ? 22 : 16.8, outline ? style.border : 0xfcf8f2
        )
        if !outline {
          oval(12.5 * s, -10.8, 10.8, 10.8, coat)
          oval(12.5 * s, -9.8, 5.2, 5.2, accent)
        }
      } else {
        let h: CGFloat = pet == .shiba ? 16.5 : 21
        let w: CGFloat = pet == .corgi ? 9.2 : (pet == .shiba ? 8.2 : 8.6)
        let tip: CGFloat = pet == .corgi ? 3.8 : 1.8
        let tilt: CGFloat = s * (pet == .corgi ? 0.27 : 0.21) + 0.05 * sin(t)
        group(s * 12, -10, angle: tilt, sx: size, sy: size) {
          let path = bezier(
            .init(x: -w, y: 5),
            [
              [-w * 1.05, -h * 0.35, -w * 0.45, -h, 0, -h - tip],
              [w * 0.48, -h, w * 1.02, -h * 0.32, w, 5],
            ])
          paint(path, outline: outline, fill: coat)
          if !outline {
            group {
              c.addPath(path)
              c.clip()
              if pet == .fox { line([-13, -h, 13, -h], 0x2d201a, 11) }
              if !rear {
                let inner = bezier(
                  .init(x: -w * 0.52, y: 2),
                  [
                    [-w * 0.42, -h * 0.42, -w * 0.18, -h * 0.72, 0, -h * 0.76],
                    [w * 0.18, -h * 0.72, w * 0.44, -h * 0.4, w * 0.5, 2],
                  ])
                solid(inner, fill: pet == .fox ? accent : 0xf5b8bd)
              }
            }
          }
        }
      }
    }
    let path = bezier(
      .init(x: 0, y: -16.2),
      [
        [13, -16.2, 19.8, -8, 19.6, 2.2],
        [19.4, 12.2, 11.2, 16.5, -0.5, 16.5],
        [-12.2, 16.5, -19.8, 12, -19.6, 2.2],
        [-19.4, -8, -13, -16.2, 0, -16.2],
      ])
    paint(path, outline: outline, fill: coat)
    guard !outline && !rear else { return }
    group {
      c.addPath(path)
      c.clip()
      if panda {
        oval(-2.5, 8.2, 23.6, 16.8, 0xfcf8f2)
        for side: CGFloat in [-1, 1] {
          oval(-1.75 + 12.25 * side, 5, 11, 8.4, 0xfcf8f2)
          oval(-2 + 6.5 * side, -6.7, 5.6, 5.6, 0xfcf8f2)
          line([-2 + 6.2 * side, 2.2, -2 + 7.2 * side, 10.5], accent, 2.7)
        }
      } else {
        oval(-2.5, 9.2, 34, 21, accent)
        if pet == .corgi { oval(-2.5, -2.5, 7, 23, accent) }
        if pet == .shiba {
          oval(-8.5, -6.5, 4.4, 4.4, accent)
          oval(4.2, -6.5, 4.4, 4.4, accent)
        }
      }
    }
    meowEyes(move, small: false)
  }

  func meowTail(_ wave: CGFloat, outline: Bool) {
    let extra: CGFloat = outline ? 5 : 0
    let fill = outline ? style.border : coat
    if pet == .corgi {
      oval(6, wave * 0.22, 14.4 + extra, 11.2 + extra, fill)
      if !outline { oval(9.5, 1 + wave * 0.22, 6.4, 6.4, accent) }
    } else if pet == .shiba {
      let y = -6 + wave * 0.2
      line([9, 2, 19, y - 13, 5, y - 9], fill, 8.4 + extra, curve: true)
      line([5, y - 9, -5, y - 7, 2, y + 1], fill, 8.4 + extra, curve: true)
      if !outline {
        line([10, 1, 16, y - 12, 5, y - 9], accent, 3.8, curve: true)
        line([5, y - 9, -4, y - 6, 2, y + 1], accent, 3.8, curve: true)
      }
    } else {
      let path = bezier(
        .init(x: 0, y: 1),
        [
          [10, -13 + wave * 0.4, 28, -10 + wave * 0.9, 34, 1 + wave * 0.7],
          [30, 15 + wave * 0.4, 12, 15, 0, 6],
        ])
      paint(path, outline: outline, fill: coat)
      if !outline {
        group {
          c.addPath(path)
          c.clip()
          if pet == .redPanda {
            for x: CGFloat in [8, 15.2, 22.4] {
              line([x, -16, x + 1, 0, x - 2, 18], accent, 4.5, curve: true)
            }
          } else {
            polygon([21, -12, 23, 0, 20, 14, 38, 12, 38, -12], fill: accent)
          }
        }
      }
    }
  }

  func meowSmall(
    _ move: Move, t: CGFloat, outline: Bool, portrait: Bool, effort: CGFloat, tuck: CGFloat
  ) {
    let bunny = pet == .bunny
    let edge: CGFloat = outline ? 5 : 0
    let fill = outline ? style.border : coat
    let paw = outline ? style.border : (bunny ? shade : 0xf5b2bc)
    let rest = move == .sleep
    let bounce = move.walking ? abs(sin(t)) * effort : 0
    let sweep = move.walking ? 0.5 + sin(t) * 0.25 : (rest ? 0.88 : sin(t) * 0.05)
    let tilt = move.walking ? (bunny ? -0.18 * cos(t) * effort : 0.08 * effort) : 0
    let hop: CGFloat = bounce * (bunny ? 12 : 6.5)
    let call = voice?.intensity ?? 0
    group(
      0, (rest ? 10 : 1) - hop - 3 * call, angle: tilt + call * 0.12, sx: 1 + bounce * 0.1,
      sy: 1 - bounce * 0.1 - (rest ? 0.3 : 0)
    ) {
      if bunny {
        if !portrait { oval(20, 15.5, 15.2 + edge, 15.2 + edge, outline ? style.border : cream) }
        for side: CGFloat in [-1, 1] {
          let angle = side < 0 ? -0.22 + sweep * 0.75 : 0.38 + sweep
          group(-2 + side * 7.5, -16, angle: angle + side * 0.8 * tuck, sy: 1 - 0.55 * tuck) {
            oval(0, -12.5, 11.6 + edge, 33 + edge, fill)
            if !outline { oval(0, -11.5, 5.6, 22.4, accent) }
          }
        }
      } else {
        for side: CGFloat in [-1, 1] {
          oval(-0.5 + side * 13, -17.5, 12.8 + edge, 12.8 + edge, fill)
          if !outline { oval(-0.5 + side * 13, -17.5, 7.2, 7.2, 0xf5a8b8) }
        }
      }
      let path = bezier(
        .init(x: 0, y: -19.5),
        [
          [15, -19.5, 22.5, -7, 23, 7],
          [23.5, 21, 14, 27, 0, 27],
          [-14, 27, -23.5, 21, -23, 7],
          [-22.5, -7, -15, -19.5, 0, -19.5],
        ])
      paint(path, outline: outline, fill: coat)
      if !outline {
        group {
          c.addPath(path)
          c.clip()
          oval(-1.5, 13.5, 31, 29, bunny ? 0xfffefd : accent)
        }
        meowEyes(move, small: true)
      }
      if !rest && !portrait && tuck < 0.7 {
        let stride = move.walking ? sin(t) * 5.2 * effort : 0
        for side: CGFloat in [-1, 1] {
          oval(-0.5 + side * (8 + stride), 25, 10.8 + edge, 7.6 + edge, paw)
          if !move.isStrike && move != .drag {
            group(-1.5 + side * (5 + 10 * call), 11.5 - 11 * call, angle: -0.35 * side) {
              oval(0, 0, 7.6 + edge, 5.6 + edge + 6 * call, paw)
            }
          }
        }
      }
    }
  }

  func meowQuad(_ move: Move, t: CGFloat, outline: Bool, look: CGPoint, tuck: CGFloat) {
    let seated = move.seated || move == .sleep
    let rest = move == .sleep
    let spin = move == .dance
    let extra: CGFloat = outline ? 5 : 0
    let fill = outline ? style.border : coat
    let foot = outline ? style.border : (pet == .fox ? 0x42281f : accent)
    let lift = voice?.intensity ?? 0
    let jump = spin ? 12 * abs(sin(t)) : 0
    let rotation = move == .dizzy ? min(1, t * 0.44) * CGFloat.pi * 3 : 0
    let turn: CGFloat = spin && cos(t) < 0 ? -1 : 1
    group(0, (rest ? 10 : 0) - jump, angle: rotation, sx: turn, sy: rest ? 0.68 : 1) {
      group(
        pet == .shiba ? 18 : 12, (seated ? 20 : 8) - 6 * tuck,
        angle: (seated ? -0.12 : -0.48) + tuck * 1.4, sx: 1 - 0.65 * tuck
      ) {
        meowTail(5 * sin(t), outline: outline)
      }
      oval(2, 9, seated ? 38 + extra : 46 + extra, 38 + extra, fill)
      if !outline {
        if pet == .redPanda { oval(2, 18, 33, 18, accent) } else { oval(-5, 12, 22, 26, accent) }
      }
      for s: CGFloat in [-1, 1] {
        if !rest && tuck < 0.7 {
          oval(13 + s * 4, 23, 12 + extra, 10 + extra, foot)
          if move != .drag
            && !((move == .left && s > 0) || (move == .right && s < 0) || move == .both)
          {
            let x: CGFloat = (seated ? -4 : -12) + s * 6
            line(
              [x, 10, x + s * 10 * lift, 26 - 19 * lift], pet == .redPanda ? foot : fill, 10 + extra
            )
            oval(x + s * 10 * lift, 27 - 19 * lift, 11 + extra, 8 + extra, foot)
          }
        }
      }
      let x: CGFloat = seated ? -3 : -13
      group(
        x + 6 * tuck, -10.5 + 13 * tuck - 3 * lift,
        angle: 0.22 * lift + (rest ? -0.22 : 0.05 * sin(t)) + look.y * 0.06
      ) {
        meowHead(move, t: t, outline: outline, rear: false)
      }
    }
  }
}
