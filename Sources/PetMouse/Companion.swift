import AppKit
import Combine
import QuartzCore

enum Tab: String, CaseIterable {
  case home = "Tổng quan"
  case pets = "Thú cưng"
  case play = "Sân chơi"
  case frames = "Khung hình"
  case actual = "Tỉ lệ 1:1"
}

enum Drawer: String {
  case look = "Thú cưng"
  case settings = "Cài đặt"
}
enum SettingsPage: String, CaseIterable {
  case cursor = "Con trỏ"
  case actions = "Hành động"
  case general = "Chung"
}

final class SpriteView: NSView {
  override var isFlipped: Bool { true }
  var motion = Motion()
  var pet = Pet.cat
  var style = PetStyle()
  var voice: VolumeCall?
  var subpixelOffset = CGPoint.zero
  override func draw(_ dirtyRect: NSRect) {
    guard let c = NSGraphicsContext.current?.cgContext else { return }
    c.clear(bounds)
    Art(c: c, pet: pet, voice: voice, style: style).draw(
      at: CGPoint(x: bounds.midX, y: bounds.midY) + subpixelOffset,
      size: bounds.width / SpriteView.paddingScale,
      move: motion.displayMove, phase: motion.phase, look: motion.travelDirection,
      roll: motion.rollPose, stepAmount: motion.stepAmount)
  }
  // Include the longest tail and fully extended hind feet at every angle.
  static let paddingScale: CGFloat = 1.4
}

final class Companion: ObservableObject {
  @Published var pet: Pet {
    didSet { UserDefaults.standard.set(pet.rawValue, forKey: "pet") }
  }
  @Published var size: Double {
    didSet { UserDefaults.standard.set(size, forKey: "size") }
  }
  @Published var sound: Bool {
    didSet {
      UserDefaults.standard.set(sound, forKey: "sound")
      if !sound { voices.stop() }
    }
  }
  @Published var level: Double {
    didSet { UserDefaults.standard.set(level, forKey: "level") }
  }
  @Published var desktop: Bool {
    didSet { UserDefaults.standard.set(desktop, forKey: "desktop") }
  }
  @Published var paused = false {
    didSet { if paused { hideOverlays() } }
  }
  @Published var preferences: Preferences {
    didSet {
      if !testing, let data = try? JSONEncoder().encode(preferences) {
        UserDefaults.standard.set(data, forKey: "preferencesV2")
      }
      if preferences.marker != oldValue.marker { configureMarker() }
      if preferences.disabled != oldValue.disabled {
        if !preferences.allows(.call) {
          feedback.dismiss()
          voices.stop()
        }
        if !preferences.allows(motion.move) { motion.play(.idle) }
      }
      if preferences.shortcut != oldValue.shortcut { registerShortcut() }
    }
  }
  var replaceCursor: Bool { preferences.marker.kind != .native }
  @Published var tab = Tab.home
  @Published var drawer: Drawer?
  @Published var settingsPage = SettingsPage.cursor
  @Published var loginEnabled = false
  @Published var loginPending = false
  @Published var notice: String?
  @Published var shortcutReady = true
  private let shortcut = PauseShortcut()

  private func configureMarker() {
    let marker = preferences.marker
    cursor.configure(marker)
    panel.sharingType = marker.capture ? .readOnly : .none
    volumePanel.setCapture(marker.capture)
  }
  private func registerShortcut() {
    shortcutReady = shortcut.register(preferences.shortcut)
  }
  func showDrawer(_ value: Drawer) {
    if tab == .home && drawer == value {
      drawer = nil
      return
    }
    tab = .home
    drawer = value
  }
  func playSound() {
    if sound { voices.call(pet, level: Float(level)) }
  }
  @Published var selected = Move.walk
  @Published private(set) var current = Move.walk
  @Published private(set) var volume: Float?
  weak var window: NSWindow?

  private var motion = Motion()
  private let sprite = SpriteView()
  private lazy var panel = OverlayPanel(view: sprite)
  private let cursor = DesktopPointer()
  private let voices = Voices()
  private let volumeMonitor = VolumeMonitor()
  private var feedback = VolumeFeedback()
  private let volumePanel = DesktopVolume()
  private var timer: Timer?
  private var stopFrames: (() -> Void)?
  private var monitors: [Any] = []
  private var lastTime = 0.0
  private var lastFrame = 0.0
  private var lastScreen: NSScreen?
  private var pendingButtons = 0
  private var wasLoadingAtPress = false
  var draggingObject = false
  private var dragSequence: Int?
  private var suspended = false

  init() {
    let d = UserDefaults.standard
    d.register(defaults: [
      "pet": Pet.cat.rawValue, "size": 100.0, "sound": true, "level": 0.32, "desktop": true,
      "replaceCursor": true,
    ])
    pet = Pet(rawValue: d.integer(forKey: "pet")) ?? .cat
    size = d.double(forKey: "size")
    sound = d.bool(forKey: "sound")
    level = d.double(forKey: "level")
    desktop = d.bool(forKey: "desktop")
    preferences =
      CommandLine.arguments.contains("--smoke-test") ? Preferences() : Preferences.load(d)
  }

  private var testing = false

  func start(testing: Bool = false) {
    self.testing = testing
    cursor.prepare()
    configureMarker()
    if !testing {
      refreshLogin()
      shortcut.perform = { [weak self] in self?.paused.toggle() }
      registerShortcut()
    }
    let center = NSWorkspace.shared.notificationCenter
    for name in [
      NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification,
    ] {
      center.addObserver(self, selector: #selector(suspend), name: name, object: nil)
    }
    for name in [
      NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification,
    ] {
      center.addObserver(self, selector: #selector(resume), name: name, object: nil)
    }
    let mask: NSEvent.EventTypeMask = [
      .leftMouseDown, .rightMouseDown, .scrollWheel, .otherMouseDown,
    ]
    if !testing,
      let global = NSEvent.addGlobalMonitorForEvents(
        matching: mask, handler: { [weak self] in self?.observe($0) })
    {
      monitors.append(global)
    }
    if let local = NSEvent.addLocalMonitorForEvents(
      matching: mask,
      handler: { [weak self] e in
        self?.observe(e)
        return e
      })
    {
      monitors.append(local)
    }
    // Keep a fallback for macOS 13, idle periods and a disconnected display.
    let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in
      guard let self else { return }
      if self.stopFrames == nil || ProcessInfo.processInfo.systemUptime - self.lastTime > 0.05 {
        self.tick()
      }
    }
    RunLoop.main.add(t, forMode: .common)
    timer = t
  }

  @available(macOS 14.0, *)
  @objc private func displayFrame(_ sender: CADisplayLink) {
    tick()
  }

  private func syncFrames(on screen: NSScreen, active: Bool) {
    guard #available(macOS 14.0, *), active, screen.maximumFramesPerSecond > 60 else {
      stopFrames?()
      stopFrames = nil
      return
    }
    guard stopFrames == nil else { return }
    let link = screen.displayLink(target: self, selector: #selector(displayFrame(_:)))
    let hz = Float(screen.maximumFramesPerSecond)
    link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: hz, preferred: hz)
    link.add(to: .main, forMode: .common)
    stopFrames = { link.invalidate() }
  }

  func stop() {
    shortcut.stop()
    timer?.invalidate()
    NSWorkspace.shared.notificationCenter.removeObserver(self)
    monitors.forEach { NSEvent.removeMonitor($0) }
    monitors.removeAll()
    hideOverlays()
  }

  @objc private func suspend() {
    suspended = true
    hideOverlays()
  }
  @objc private func resume() { suspended = false }

  private func hideOverlays() {
    stopFrames?()
    stopFrames = nil
    lastScreen = nil
    cursor.restore()
    if panel.isVisible { panel.orderOut(nil) }
    if paused || suspended || feedback.visible(at: ProcessInfo.processInfo.systemUptime) {
      voices.stop()
    }
    volumeMonitor.stop()
    feedback.dismiss()
    volumePanel.hide()
    if volume != nil { volume = nil }
    pendingButtons = 0
    dragSequence = nil
    draggingObject = false
  }

  func verifyOverlay(visible: Bool) {
    precondition(panel.level.rawValue > NSWindow.Level.popUpMenu.rawValue)
    if replaceCursor { cursor.verify(visible: visible, above: panel.level) }
    precondition(panel.isVisible == visible, "Unexpected overlay visibility")
    guard visible else { return }
    precondition(panel.ignoresMouseEvents && !panel.isKeyWindow)
    precondition(sprite.bounds.width > 40 && sprite.bounds == panel.contentView?.bounds)
    let rep = sprite.bitmapImageRepForCachingDisplay(in: sprite.bounds)!
    sprite.cacheDisplay(in: sprite.bounds, to: rep)
    let center = rep.colorAt(x: rep.pixelsWide / 2, y: rep.pixelsHigh / 2)!
    let corner = rep.colorAt(x: 0, y: 0)!
    precondition(center.alphaComponent > 0 && corner.alphaComponent == 0, "Invalid sprite alpha")
  }

  func toggleLoad() {
    wasLoadingAtPress = false
    preview(.load)
  }

  func endLoad() {
    if motion.move == .load { motion.play(.idle) }
    wasLoadingAtPress = false
  }

  func preview(_ action: Move) {
    pendingButtons = 0
    selected = action
    if tab == .play {
      guard preferences.allows(action) else { return }
      paused = false
      if action == .call {
        feedback.preview(at: ProcessInfo.processInfo.systemUptime)
        respondToVolume(demo: true)
        return
      }
      feedback.dismiss()
      let next: Move
      if action == .load && (motion.move == .load || wasLoadingAtPress) {
        next = .idle
      } else {
        next = action == .walk ? .run : action
      }
      wasLoadingAtPress = false
      if !panel.isVisible,
        let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) })
      {
        let p = NSEvent.mouseLocation
        motion.reset(at: CGPoint(x: p.x, y: screen.frame.maxY - p.y))
        lastScreen = screen
      }
      motion.play(next, preview: next != .idle)
    }
  }

  func choose(_ next: Pet) {
    pet = next
    if tab == .pets {
      tab = .home
      drawer = .look
    }
    if !paused && tab == .play && preferences.allows(.dance) { motion.play(.dance, preview: true) }
  }

  private func respondToVolume(demo: Bool) {
    // Facial reactions can play over a walk or run. Do not restart the gait
    // for every increment when a volume key is held down.
    if !motion.move.walking && motion.move != .idle { motion.play(.idle) }
    guard sound else { return }
    guard feedback.level > 0 else {
      voices.stop()
      return
    }
    // Real output is already attenuated by macOS.
    voices.call(pet, level: Float(level) * (demo ? feedback.level : 1))
  }

  func adjustDemo(_ value: Float, dragging: Bool = false) {
    pendingButtons = 0
    feedback.setDemo(value, at: ProcessInfo.processInfo.systemUptime, dragging: dragging)
    respondToVolume(demo: true)
  }

  func releaseDemo() {
    feedback.release(at: ProcessInfo.processInfo.systemUptime)
  }

  func observe(_ event: NSEvent) {
    guard panel.isVisible, !paused else { return }
    switch event.type {
    case .leftMouseDown, .rightMouseDown:
      pendingButtons = event.type == .leftMouseDown ? 1 : 2
      if event.type == .leftMouseDown {
        wasLoadingAtPress = motion.move == .load && event.window === window
        // Only the drag session generation, never the pasteboard contents.
        dragSequence = NSPasteboard(name: .drag).changeCount
      }
    case .otherMouseDown:
      if event.buttonNumber == 2 { pendingButtons = 4 }
    case .scrollWheel:
      guard preferences.allows(.roll) else { return }
      if !event.momentumPhase.isEmpty && motion.move != .roll { return }
      if NSEvent.pressedMouseButtons & 3 != 0 { return }
      motion.scroll(dx: event.scrollingDeltaX, dy: event.scrollingDeltaY)
    default: break
    }
  }

  private func checkVolume(_ now: Double, inPlayground: Bool, screen: NSScreen) {
    if let value = volumeMonitor.change(at: now), preferences.allows(.call) {
      feedback.system(value, at: now, desktop: !inPlayground)
      respondToVolume(demo: false)
    } else if feedback.tick(now) {
      respondToVolume(demo: true)
    }
    let visible = feedback.visible(at: now)
    if visible && feedback.onDesktop {
      volumePanel.show(feedback.level, opacity: feedback.opacity(at: now), on: screen)
    } else {
      volumePanel.hide()
    }
    let shown = visible && !feedback.onDesktop ? feedback.level : nil
    if shown != volume { volume = shown }
  }

  private func tick() {
    let now = ProcessInfo.processInfo.systemUptime
    if paused || suspended { return }
    let dt = min(0.08, now - lastTime)
    lastTime = now
    let mouse = NSEvent.mouseLocation
    let inside = window.map { $0.isKeyWindow && $0.frame.contains(mouse) } ?? false
    guard !paused, inside ? tab == .play : desktop,
      let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) })
    else {
      hideOverlays()
      return
    }
    let frame = screen.frame
    let pointer = CGPoint(x: mouse.x, y: frame.maxY - mouse.y)
    let buttons = testing ? 0 : NSEvent.pressedMouseButtons & 7
    if buttons & 1 == 0 {
      dragSequence = nil
      draggingObject = false
    }
    let externalDrag = dragSequence.map { NSPasteboard(name: .drag).changeCount != $0 } ?? false
    if replaceCursor { cursor.follow(mouse, pressed: buttons != 0) }
    if screen.frame != lastScreen?.frame {
      stopFrames?()
      stopFrames = nil
      motion.reset(at: pointer)
      lastScreen = screen
    }
    checkVolume(now, inPlayground: inside, screen: screen)
    let voice = feedback.reaction(at: now)
    let rect = CGRect(x: frame.minX, y: 0, width: frame.width, height: frame.height)
    motion.update(
      dt: dt, pointer: pointer, buttons: feedback.held ? 0 : buttons, bounds: rect, size: size,
      pet: pet,
      press: pendingButtons, dragging: draggingObject || externalDrag, vocalizing: voice != nil,
      disabled: preferences.disabled)
    syncFrames(on: screen, active: motion.moving || motion.move.walking)
    pendingButtons = 0
    let action: Move = voice == nil ? motion.move : .call
    if current != action { current = action }
    let idle =
      !motion.moving && (motion.move == .sit || motion.move == .sleep || motion.move == .idle)
    if idle && voice == nil && sprite.voice == nil && now - lastFrame < 1 / 15 && panel.isVisible {
      return
    }
    lastFrame = now
    let side = (size * SpriteView.paddingScale).rounded()
    let height = voice == nil ? side : (size * 1.76).rounded()
    let origin = CGPoint(
      x: (motion.position.x - side / 2).rounded(),
      y: (frame.maxY - motion.position.y - height / 2).rounded())
    let next = CGRect(origin: origin, size: .init(width: side, height: height))
    if panel.frame != next { panel.setFrame(next, display: false) }
    // Preserve fractional motion even when AppKit aligns the panel to pixels.
    sprite.subpixelOffset = CGPoint(
      x: motion.position.x - panel.frame.midX,
      y: panel.frame.midY - (frame.maxY - motion.position.y))
    sprite.motion = motion
    sprite.voice = voice
    sprite.pet = pet
    sprite.style = style
    sprite.needsDisplay = true
    if !panel.isVisible { panel.orderFrontRegardless() }
  }
}
