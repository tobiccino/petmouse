import AppKit

// Both overlays are click-through. The pointer must not inherit the pet's easing.
final class OverlayPanel: NSPanel {
  init(view: NSView, abovePet: Bool = false) {
    super.init(
      contentRect: view.bounds, styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered, defer: false)
    contentView = view
    isOpaque = false
    backgroundColor = .clear
    ignoresMouseEvents = true
    hasShadow = false
    hidesOnDeactivate = false
    isReleasedWhenClosed = false
    level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + (abovePet ? 2 : 1))
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
  }
}

func drawPointerDot(
  in context: CGContext, at center: CGPoint, pressed: Bool = false, marker: Marker = Marker()
) {
  guard marker.kind != .native else { return }
  let rgb = marker.color
  let color = CGColor(
    red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
    blue: CGFloat(rgb & 255) / 255, alpha: 1)
  context.saveGState()
  defer { context.restoreGState() }
  context.translateBy(x: center.x, y: center.y)
  let r = marker.diameter / 2
  let path = CGMutablePath()
  func pad(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
    path.addEllipse(in: CGRect(x: (x - w / 2) * r, y: (y - h / 2) * r, width: w * r, height: h * r))
  }
  if marker.kind == .paw {
    pad(0, 0.18, 1.32, 1.18)
    for s: CGFloat in [-1, 1] {
      pad(0.45 * s, 0.52, 0.72, 0.72)
      pad(0.89 * s, -0.23, 0.51, 0.66)
      pad(0.34 * s, -0.77, 0.54, 0.74)
    }
  } else {
    pad(0, 0, 2, 2)
  }
  context.setStrokeColor(gray: 1, alpha: 1)
  context.setFillColor(gray: 1, alpha: 1)
  context.setLineWidth(4)
  context.addPath(path)
  context.drawPath(using: .fillStroke)
  context.setFillColor(color)
  if pressed { context.scaleBy(x: 0.75, y: 0.75) }
  context.addPath(path)
  context.fillPath()
}

private final class DotView: NSView {
  override var isFlipped: Bool { true }
  var marker = Marker() { didSet { if marker != oldValue { needsDisplay = true } } }
  var pressed = false {
    didSet { if oldValue != pressed { needsDisplay = true } }
  }
  override func draw(_ dirtyRect: NSRect) {
    guard let context = NSGraphicsContext.current?.cgContext else { return }
    context.clear(bounds)
    drawPointerDot(
      in: context, at: CGPoint(x: bounds.midX, y: bounds.midY), pressed: pressed, marker: marker)
  }
}

// WindowServer returns fresh NSCursor objects, including for standard I-beams.
// Compare a small alpha mask, not object identity or a full multi-scale TIFF.
enum TextCursor {
  private static let beams = [NSCursor.iBeam, NSCursor.iBeamCursorForVerticalLayout]
  private static let masks = beams.compactMap { mask($0.image) }

  private static func mask(_ image: NSImage) -> [UInt8]? {
    let side = 24
    guard let bitmap = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
      let context = CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
      let data = context.data
    else { return nil }
    context.draw(bitmap, in: CGRect(x: 0, y: 0, width: side, height: side))
    let bytes = data.assumingMemoryBound(to: UInt8.self)
    return (0..<(side * side)).map { bytes[$0 * 4 + 3] }
  }

  static func matches(_ cursor: NSCursor?) -> Bool {
    guard let cursor else { return false }
    if beams.contains(cursor) { return true }
    let size = cursor.image.size
    // Skip the arrow, pointing hand and other non-centred pointers.
    guard abs(cursor.hotSpot.x - size.width / 2) <= 2,
      abs(cursor.hotSpot.y - size.height / 2) <= 2,
      let candidate = mask(cursor.image)
    else { return false }
    return masks.contains { reference in
      var difference = 0
      var coverage = 0
      for i in reference.indices {
        difference += abs(Int(reference[i]) - Int(candidate[i]))
        coverage += Int(reference[i])
      }
      // Allow small differences in antialiasing between display scales.
      return difference * 3 < coverage
    }
  }
}

final class DesktopPointer {
  private let dot = DotView(frame: NSRect(x: 0, y: 0, width: 48, height: 48))
  private lazy var panel = OverlayPanel(view: dot, abovePet: true)
  private var ownsHide = false
  private var backgroundEnabled = false
  private var initialized = false
  private var lastPoint = CGPoint.zero

  // WindowServer normally ignores background hide requests even when CoreGraphics
  // reports success. Opt in only for our own connection, never change system defaults.
  // These symbols are not public SDK contracts; degrade to the native cursor if absent.
  private static func allowBackground() -> Bool {
    typealias Connection = @convention(c) () -> UInt32
    typealias SetProperty = @convention(c) (UInt32, UInt32, CFString, CFTypeRef) -> Int32
    let scope = UnsafeMutableRawPointer(bitPattern: -2)
    guard let id = dlsym(scope, "CGSMainConnectionID"),
      let set = dlsym(scope, "CGSSetConnectionProperty")
    else { return false }
    let connection = unsafeBitCast(id, to: Connection.self)()
    return unsafeBitCast(set, to: SetProperty.self)(
      connection, connection, "SetsCursorInBackground" as CFString, kCFBooleanTrue) == 0
  }

  private static let visible = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGCursorIsVisible")
    .map { unsafeBitCast($0, to: (@convention(c) () -> UInt32).self) }

  func prepare() {
    if !initialized {
      initialized = true
      backgroundEnabled = Self.allowBackground()
    }
  }

  func configure(_ marker: Marker) {
    dot.marker = marker
    checkTextAt = 0
    panel.level = NSWindow.Level(
      rawValue: NSWindow.Level.screenSaver.rawValue + (marker.inFront ? 2 : 0))
    panel.sharingType = marker.capture ? .readOnly : .none
    if marker.kind == .native { restore() }
  }

  private var nextRetry = 0.0
  private var checkTextAt = 0.0
  private var textCursor = false
  func follow(_ point: CGPoint, pressed: Bool) {
    let now = ProcessInfo.processInfo.systemUptime
    if dot.marker.useTextCursor {
      if now >= checkTextAt {
        checkTextAt = now + 1.0 / 60
        textCursor = TextCursor.matches(NSCursor.currentSystem)
      }
      if textCursor {
        restore()
        return
      }
    }
    guard backgroundEnabled || NSApp.isActive else {
      restore()
      return
    }
    dot.pressed = pressed
    lastPoint = point
    let origin = CGPoint(x: point.x - dot.bounds.midX, y: point.y - dot.bounds.midY)
    if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
    // A background process may get a success result while WindowServer is
    // still showing the native arrow. Never draw a second pointer over it.
    if Self.visible?() == 1 {
      if panel.isVisible { panel.orderOut(nil) }
      if now < nextRetry { return }
      releaseHide()
    }
    if !ownsHide {
      ownsHide = CGDisplayHideCursor(CGMainDisplayID()) == .success
      nextRetry = now + 0.10
    }
    guard ownsHide, Self.visible?() != 1 else { return }
    if !panel.isVisible {
      panel.orderFrontRegardless()
      panel.displayIfNeeded()
    }
  }

  private func releaseHide() {
    guard ownsHide else { return }
    if CGDisplayShowCursor(CGMainDisplayID()) == .success { ownsHide = false }
  }

  func restore() {
    nextRetry = 0
    releaseHide()
    if panel.isVisible { panel.orderOut(nil) }
  }

  func verify(visible: Bool, above: NSWindow.Level) {
    precondition(panel.isVisible == visible && ownsHide == visible)
    precondition(
      (panel.level.rawValue > above.rawValue) == dot.marker.inFront && panel.ignoresMouseEvents)
    if visible {
      precondition(
        abs(panel.frame.midX - lastPoint.x) < 2 && abs(panel.frame.midY - lastPoint.y) < 2)
    }
    if let systemVisible = Self.visible?() {
      // Another application can legitimately hide the cursor (e.g. while typing).
      if visible { precondition(systemVisible == 0, "Native cursor still visible over dot") }
      print("Dot: \(visible), system cursor: \(systemVisible != 0), owns hide: \(ownsHide)")
    }
  }
}
