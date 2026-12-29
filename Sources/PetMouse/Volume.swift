import SwiftUI

// The playground slider is local. System levels are read-only and must
// never feed back into Core Audio or change the user's pet sound setting.
struct VolumeFeedback {
  private(set) var demoLevel: Float = 0.5
  private(set) var level: Float = 0.5
  private(set) var onDesktop = false
  private var start = -Double.infinity
  private var last = -Double.infinity
  private var returnAt: Double?
  private(set) var held = false
  private var until = -Double.infinity

  func visible(at now: Double) -> Bool { held || now < until }
  func opacity(at now: Double) -> CGFloat {
    let fadeIn = min(1, max(0, (now - start) / 0.16))
    return held ? fadeIn : min(fadeIn, max(0, (until - now) / 0.16))
  }
  func reaction(at now: Double) -> VolumeCall? {
    let age = now - last
    guard age >= 0, age < Move.call.duration else { return nil }
    // Keep the mouth animated when a key repeats, even if events arrive
    // every frame. The release follows the last event, not the first.
    return VolumeCall(
      elapsed: now - start, remaining: Move.call.duration - age, level: CGFloat(level))
  }

  private mutating func trigger(_ value: Float, now: Double) {
    if reaction(at: now) == nil { start = now }
    level = min(1, max(0, value))
    last = now
    until = now + 1.5
  }

  mutating func preview(at now: Double) {
    onDesktop = false
    held = false
    trigger(demoLevel + (demoLevel <= 0.8 ? 0.2 : -0.2), now: now)
    returnAt = now + 0.55
  }
  mutating func setDemo(_ value: Float, at now: Double, dragging: Bool) {
    held = dragging
    returnAt = nil
    onDesktop = false
    demoLevel = min(1, max(0, value))
    trigger(demoLevel, now: now)
  }
  mutating func release(at now: Double) {
    guard held else { return }
    held = false
    until = now + 1.5
  }
  mutating func system(_ value: Float, at now: Double, desktop: Bool) {
    held = false
    returnAt = nil
    onDesktop = desktop
    trigger(value, now: now)
  }
  mutating func tick(_ now: Double) -> Bool {
    guard let returnAt, now >= returnAt else { return false }
    self.returnAt = nil
    level = demoLevel
    until = now + 1.5
    return true
  }

  mutating func dismiss() {
    returnAt = nil
    held = false
    start = -.infinity
    last = -.infinity
    until = -.infinity
  }
}

struct VolumeCall {
  let elapsed: Double
  let remaining: Double
  let level: CGFloat
  var intensity: CGFloat { min(1, elapsed / 0.09, remaining / 0.16) }
  var opening: CGFloat { intensity * (0.76 + 0.24 * sin(elapsed * 14)) }
  var bubbleScale: CGFloat { min(1.12, 0.72 + 0.62 * level) * intensity }
}

struct VolumeGauge: View {
  let value: Float
  var speaker: String {
    if value == 0 { return "speaker.slash.fill" }
    return value < 0.33
      ? "speaker.wave.1.fill" : (value < 0.75 ? "speaker.wave.2.fill" : "speaker.wave.3.fill")
  }

  var body: some View {
    ZStack(alignment: .bottom) {
      Color(white: 0.975)
      Rectangle().fill(Color(red: 0.92, green: 0.71, blue: 0.21))
        .frame(height: 230 * CGFloat(value))
      Image(systemName: speaker).font(.system(size: 14, weight: .semibold))
        .foregroundStyle(.black).frame(width: 40, height: 40)
    }
    .frame(width: 40, height: 230)
    .clipShape(Capsule())
    .shadow(color: .black.opacity(0.12), radius: 12, y: 3)
    .accessibilityLabel("Âm lượng")
    .accessibilityValue("\(Int((value*100).rounded()))%")
  }
}

struct PlaygroundVolume: View {
  @ObservedObject var model: Companion
  let value: Float
  var body: some View {
    VolumeGauge(value: value)
      .overlay(SliderInput(model: model))
      .accessibilityAdjustableAction { direction in
        model.adjustDemo(value + (direction == .increment ? 0.02 : -0.02))
      }
  }
}

private struct SliderInput: NSViewRepresentable {
  let model: Companion
  func makeNSView(context: Context) -> Track { Track() }
  func updateNSView(_ view: Track, context: Context) { view.model = model }

  final class Track: NSView {
    weak var model: Companion?
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
      window?.makeFirstResponder(self)
      mouseDragged(with: event)
    }
    override func mouseDragged(with event: NSEvent) {
      let point = convert(event.locationInWindow, from: nil)
      model?.adjustDemo(Float(point.y / bounds.height), dragging: true)
    }
    override func mouseUp(with event: NSEvent) {
      model?.releaseDemo()
    }
    override func keyDown(with event: NSEvent) {
      guard let model, let value = model.volume else {
        super.keyDown(with: event)
        return
      }
      switch event.keyCode {
      case 126, 124: model.adjustDemo(value + 0.02)
      case 125, 123: model.adjustDemo(value - 0.02)
      default: super.keyDown(with: event)
      }
    }
  }
}

// Outside PetMouse use a passive panel, never intercept another app's clicks.
final class DesktopVolume {
  private let view = NSHostingView(rootView: AnyView(VolumeGauge(value: 0).padding(18)))
  private lazy var panel: OverlayPanel = {
    let window = OverlayPanel(view: view)
    window.level = .screenSaver
    return window
  }()
  func setCapture(_ allowed: Bool) {
    panel.sharingType = allowed ? .readOnly : .none
  }
  private var previous: Float?
  func show(_ value: Float, opacity: CGFloat, on screen: NSScreen) {
    if previous != value {
      view.rootView = AnyView(VolumeGauge(value: value).padding(18))
      previous = value
    }
    if panel.alphaValue != opacity { panel.alphaValue = opacity }
    let frame = CGRect(
      x: screen.frame.minX + 10 - (16 * (1 - opacity)).rounded(), y: screen.frame.midY - 133,
      width: 76, height: 266)
    if panel.frame != frame { panel.setFrame(frame, display: false) }
    if !panel.isVisible { panel.orderFrontRegardless() }
  }
  func hide() {
    guard previous != nil else { return }
    panel.orderOut(nil)
    previous = nil
  }
}
