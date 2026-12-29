import AppKit

// The Electron parent owns stdin; EOF restores the native cursor.
struct Command: Decodable {
  let active: Bool
  let marker: Marker
}

final class Input {
  let pointer = DesktopPointer()
  let volume = VolumeMonitor()
  var config: Command?
  var last: CGPoint?
  var lastDown = -1
  var lastDrag = false
  var dragStart: Int?
  var wheel: CGFloat = 0
  var press = 0
  var timer: Timer?
  var monitor: Any?
  var awakeUntil = 0.0
  var sleeping = false
  func start() {
    pointer.prepare()
    monitor = NSEvent.addGlobalMonitorForEvents(matching: [
      .mouseMoved, .leftMouseDragged, .rightMouseDragged, .leftMouseDown, .rightMouseDown,
      .otherMouseDown, .leftMouseUp, .rightMouseUp, .otherMouseUp, .scrollWheel,
    ]) { [weak self] e in
      guard let self else { return }
      switch e.type {
      case .leftMouseDown:
        self.press = 1
        self.dragStart = NSPasteboard(name: .drag).changeCount
      case .rightMouseDown: self.press = 2
      case .otherMouseDown: if e.buttonNumber == 2 { self.press = 4 }
      case .scrollWheel:
        if e.momentumPhase.isEmpty {
          self.wheel +=
            abs(e.scrollingDeltaY) >= abs(e.scrollingDeltaX) ? e.scrollingDeltaY : e.scrollingDeltaX
        }
      default: break
      }
      if self.sleeping { self.tick() }
    }
    tick()
  }
  func configure(_ command: Command) {
    config = command
    if !command.active { pointer.restore() }
    pointer.configure(command.marker)
    last = nil
    tick()
  }
  func tick() {
    let now = ProcessInfo.processInfo.systemUptime
    let point = NSEvent.mouseLocation
    let down = NSEvent.pressedMouseButtons & 7
    if down & 1 == 0 { dragStart = nil }
    let drag = dragStart.map { NSPasteboard(name: .drag).changeCount != $0 } ?? false
    if let config, config.active && config.marker.kind != .native {
      pointer.follow(point, pressed: down != 0)
    }
    let level = volume.change(at: now)
    if last != point || down != lastDown || lastDrag != drag || press != 0 || wheel != 0
      || level != nil
    {
      awakeUntil = now + 0.25
      let y = (NSScreen.screens.first?.frame.maxY ?? 0) - point.y
      let line = "[\(point.x),\(y),\(down),\(press),\(wheel),\(drag),\(level ?? -1)]"
      print(line)
      fflush(stdout)
      last = point
      lastDown = down
      lastDrag = drag
      press = 0
      wheel = 0
    }
    let idle = now > awakeUntil
    if timer == nil || sleeping != idle {
      timer?.invalidate()
      sleeping = idle
      let hz =
        idle
        ? 12
        : min(
          120,
          max(
            60,
            NSScreen.screens.first(where: { $0.frame.contains(point) })?.maximumFramesPerSecond
              ?? 60))
      let t = Timer(timeInterval: 1 / Double(hz), repeats: true) { [weak self] _ in self?.tick() }
      RunLoop.main.add(t, forMode: .common)
      timer = t
    }
  }
  func stop() {
    if let monitor { NSEvent.removeMonitor(monitor) }
    timer?.invalidate()
    pointer.restore()
    volume.stop()
    NSApp.terminate(nil)
  }
}
if CommandLine.arguments.contains("--legacy") {
  let d = UserDefaults.standard
  let legacy = d.persistentDomain(forName: "local.catmouse.Companion") ?? [:]
  let prefs = legacy["preferencesV2"] as? Data
  var result =
    prefs.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
  for key in ["pet", "size", "sound", "level", "desktop"] { result[key] = legacy[key] }
  if prefs == nil, legacy["replaceCursor"] as? Bool == false {
    result["marker"] = ["kind": "macOS"]
  }
  FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: result))
  exit(0)
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let input = Input()
input.start()
DispatchQueue.global().async {
  while let line = readLine() {
    if let config = try? JSONDecoder().decode(Command.self, from: Data(line.utf8)) {
      DispatchQueue.main.async { input.configure(config) }
    }
  }
  DispatchQueue.main.async { input.stop() }
}
app.run()
