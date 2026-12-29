import AppKit

func render(width: Int, height: Int, draw: (CGContext) -> Void) -> NSBitmapImageRep {
  let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  let ctx = NSGraphicsContext(bitmapImageRep: bitmap)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = ctx
  let c = ctx.cgContext
  c.translateBy(x: 0, y: CGFloat(height))
  c.scaleBy(x: 1, y: -1)
  draw(c)
  NSGraphicsContext.restoreGraphicsState()
  return bitmap
}

func renderPNG(_ path: String, width: Int, height: Int, draw: (CGContext) -> Void) throws {
  let bitmap = render(width: width, height: height, draw: draw)
  try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

func exportArt(to folder: String) throws {
  try renderPNG(folder + "/Cat.png", width: 322, height: 281) { c in
    let a = Art(c: c, pet: .cat)
    c.setFillColor(a.color(0xeaeaea))
    c.fill(CGRect(x: 0, y: 0, width: 322, height: 281))
    a.draw(
      at: .init(x: 209, y: 135), size: 100, move: .idle, phase: 0, look: .init(x: -0.52, y: 0.85))
    drawPointerDot(in: c, at: CGPoint(x: 184, y: 176))
  }
  let galleryHeight = ((Pet.allCases.count + 6) / 7) * 165
  try renderPNG(folder + "/Pets.png", width: 1260, height: galleryHeight) { c in
    c.setFillColor(CGColor(gray: 0.95, alpha: 1))
    c.fill(CGRect(x: 0, y: 0, width: 1260, height: galleryHeight))
    for (i, pet) in Pet.allCases.enumerated() {
      let a = Art(c: c, pet: pet)
      let p = CGPoint(x: (i % 7) * 180 + 90, y: i / 7 * 165 + 75)
      a.draw(at: p, size: 126, move: pet.galleryPose, phase: 0)
      a.label(pet.name, at: p.x, p.y + 63, size: 15, fill: a.ink)
    }
  }
  let strip = Pet.meowPets.count * 190
  try renderPNG(folder + "/MeowPets.png", width: strip, height: 206) { c in
    c.setFillColor(CGColor(gray: 0.95, alpha: 1))
    c.fill(CGRect(x: 0, y: 0, width: strip, height: 206))
    for (i, pet) in Pet.meowPets.enumerated() {
      let a = Art(c: c, pet: pet)
      let x = CGFloat(i * 190 + 95)
      a.draw(at: .init(x: x, y: 90), size: 164, move: pet.galleryPose, phase: 0)
      a.label(pet.name, at: x, 174, size: 17, fill: a.ink)
    }
  }
  let width = Move.allCases.count * 130
  try renderPNG(folder + "/Moves.png", width: width, height: 150 * Pet.allCases.count) { c in
    c.setFillColor(CGColor(gray: 0.94, alpha: 1))
    c.fill(CGRect(x: 0, y: 0, width: width, height: 150 * Pet.allCases.count))
    for (row, pet) in Pet.allCases.enumerated() {
      let a = Art(c: c, pet: pet)
      for m in Move.allCases {
        let p = CGPoint(x: m.rawValue * 130 + 65, y: row * 150 + 68)
        a.draw(
          at: m == .call ? p + CGPoint(x: 0, y: 16) : p,
          size: m == .call ? 96 : (m.walking ? 98 : 116), move: m, phase: m.pose,
          look: m.walking ? CGPoint(x: -1, y: 0) : CGPoint(x: -0.5, y: 0.25))
        a.label(m.name(pet), at: p.x, p.y + 61, size: 14, fill: a.ink)
      }
    }
  }
  try renderPNG(folder + "/Icon.png", width: 1024, height: 1024) { c in
    let a = Art(c: c, pet: .cat)
    let tile = CGPath(
      roundedRect: CGRect(x: 90, y: 90, width: 844, height: 844), cornerWidth: 192,
      cornerHeight: 192, transform: nil)
    c.setFillColor(a.color(0xffedbd))
    c.setShadow(
      offset: .init(width: 0, height: -14), blur: 24, color: a.color(0x512d21, alpha: 0.22))
    c.addPath(tile)
    c.fillPath()
    c.setShadow(offset: .zero, blur: 0, color: nil)
    a.group(512, 544, angle: -0.10, sx: 16, sy: 16) {
      a.head(look: .init(x: 0.35, y: 0.2), move: .walk, t: 0)
    }
  }
}

extension Move {
  var pose: CGFloat {
    switch self {
    case .walk, .dance: return 0.17
    case .run: return 0.25
    case .left, .right, .both: return 0.25
    case .roll: return 0.78
    case .dizzy: return 0.72
    case .sit: return 0.25
    default: return 0.5
    }
  }
}

func demoGIF(_ path: String) {
  let frames = 30
  let url = URL(fileURLWithPath: path) as CFURL
  let dest = CGImageDestinationCreateWithURL(
    url, "com.compuserve.gif" as CFString,
    frames * Move.allCases.count, nil)!
  CGImageDestinationSetProperties(
    dest,
    [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
  for m in Move.allCases {
    let cycles: CGFloat = m.duration < 0.55 ? 3 : (m.duration < 0.8 ? 2 : 1)
    let delay = max(0.03, m.duration * cycles / CGFloat(frames))
    for index in 0..<frames {
      autoreleasepool {
        let phase = CGFloat(index) / CGFloat(frames)
        let rep = render(width: 540, height: 260) { c in
          c.setFillColor(CGColor(gray: 0.94, alpha: 1))
          c.fill(CGRect(x: 0, y: 0, width: 540, height: 260))
          for pet in [Pet.cat, .sheep] {
            let a = Art(c: c, pet: pet)
            let x: CGFloat = pet == .cat ? 145 : 395
            a.draw(
              at: CGPoint(x: x, y: m == .call ? 145 : 128), size: m == .call ? 164 : 192, move: m,
              phase: phase * cycles,
              look: m.walking ? .init(x: -1, y: 0) : .init(x: -0.52, y: 0.85), selected: true)
            a.label(m.name(pet), at: x, 230, size: 19, fill: a.ink)
          }
        }
        let options = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: delay]]
        CGImageDestinationAddImage(dest, rep.cgImage!, options as CFDictionary)
      }
    }
  }
  precondition(CGImageDestinationFinalize(dest))
}
