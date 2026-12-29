import AppKit

// Artwork uses a 100-point square, with the origin at the centre and y pointing down.
struct Art {
  let c: CGContext
  let pet: Pet
  var voice: VolumeCall? = nil
  var style = PetStyle()
  var passes: [Bool] { style.outlined ? [true, false] : [false] }
  var sheep: Bool { pet == .sheep }
  var coat: Int { style.fur ?? pet.profile.coat }
  var shade: Int {
    guard style.shaded else { return coat }
    guard style.fur != nil else { return pet.profile.shade }
    return ((coat & 0xfcfcfc) >> 2) * 3
  }
  var rim: Int { sheep || pet == .tiger ? accent : shade }
  let ink = 0x382329
  let cream = 0xfff4d9
  let gold = 0xffc24a

  func color(_ n: Int, alpha: CGFloat = 1) -> CGColor {
    CGColor(
      red: CGFloat(n >> 16) / 255, green: CGFloat((n >> 8) & 255) / 255,
      blue: CGFloat(n & 255) / 255, alpha: alpha)
  }

  func solid(_ path: CGPath, fill: Int) {
    c.addPath(path)
    c.setFillColor(color(fill))
    c.fillPath()
  }

  func group(
    _ x: CGFloat = 0, _ y: CGFloat = 0, angle: CGFloat = 0,
    sx: CGFloat = 1, sy: CGFloat = 1, _ draw: () -> Void
  ) {
    c.saveGState()
    c.translateBy(x: x, y: y)
    c.rotate(by: angle)
    c.scaleBy(x: sx, y: sy)
    draw()
    c.restoreGState()
  }

  func oval(
    _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ fill: Int,
    border: Int? = nil, width: CGFloat = 1.2, alpha: CGFloat = 1
  ) {
    let rect = CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)
    c.setFillColor(color(fill, alpha: alpha))
    c.fillEllipse(in: rect)
    if let border {
      c.setStrokeColor(color(border))
      c.setLineWidth(width)
      c.strokeEllipse(in: rect)
    }
  }

  func line(_ points: [CGFloat], _ fill: Int, _ width: CGFloat, curve: Bool = false) {
    c.beginPath()
    c.move(to: .init(x: points[0], y: points[1]))
    if curve {
      c.addQuadCurve(
        to: .init(x: points[4], y: points[5]), control: .init(x: points[2], y: points[3]))
    } else {
      for i in stride(from: 2, to: points.count, by: 2) {
        c.addLine(to: .init(x: points[i], y: points[i + 1]))
      }
    }
    c.setLineCap(.round)
    c.setLineJoin(.round)
    c.setLineWidth(width)
    c.setStrokeColor(color(fill))
    c.strokePath()
  }

  func label(
    _ text: String, at x: CGFloat, _ y: CGFloat, size: CGFloat, fill: Int,
    weight: NSFont.Weight = .black
  ) {
    let font = NSFont.systemFont(ofSize: size, weight: weight)
    let attr: [NSAttributedString.Key: Any] = [
      .font: font, .foregroundColor: NSColor(cgColor: color(fill))!,
    ]
    let s = text as NSString
    let bounds = s.size(withAttributes: attr)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: true)
    s.draw(at: .init(x: x - bounds.width / 2, y: y - bounds.height / 2), withAttributes: attr)
    NSGraphicsContext.restoreGraphicsState()
  }

  func polygon(_ points: [CGFloat], fill: Int, border: Int? = nil) {
    c.beginPath()
    c.move(to: CGPoint(x: points[0], y: points[1]))
    for i in stride(from: 2, to: points.count, by: 2) {
      c.addLine(to: CGPoint(x: points[i], y: points[i + 1]))
    }
    c.closePath()
    c.setFillColor(color(fill))
    c.setLineJoin(.round)
    if let border {
      c.setLineWidth(1.6)
      c.setStrokeColor(color(border))
      c.drawPath(using: .fillStroke)
    } else {
      c.fillPath()
    }
  }

  func frill(radius: CGFloat, fill: Int, count: Int, width: CGFloat) {
    for i in 0..<count {
      let a = CGFloat(i) * 2 * CGFloat.pi / CGFloat(count)
      oval(cos(a) * radius, sin(a) * radius * 0.85, width, width, fill)
    }
  }

  var accent: Int { pet.profile.accent }

  func head(look: CGPoint, move: Move, t: CGFloat, rear: Bool = false) {
    if pet.meow {
      for outline in passes {
        if pet.slender {
          group(0, 6, sx: 0.92, sy: 0.92) { meowHead(move, t: t, outline: outline, rear: rear) }
        } else {
          group(0, pet == .bunny ? 4 : 0, sx: 0.68, sy: 0.68) {
            meowSmall(move, t: t, outline: outline, portrait: true, effort: 0, tuck: 0)
          }
        }
      }
    } else if pet.slender {
      group(12, 18) {
        for outline in passes { silhouetteFace(move, t: t, outline: outline, front: 0.7) }
      }
    } else {
      for outline in [true, false] { smallFace(move, t: t, outline: outline, rear: rear) }
    }
  }
}
