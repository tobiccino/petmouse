import SwiftUI

let app = NSApplication.shared
if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--gif" {
  demoGIF(CommandLine.arguments[2])
  exit(0)
}
if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--art" {
  try exportArt(to: CommandLine.arguments[2])
  exit(0)
}

final class PlaygroundWindow: NSWindow {
  weak var companion: Companion?
  override func sendEvent(_ event: NSEvent) {
    if event.type == .keyDown, companion?.tab == .play,
      event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
      event.charactersIgnoringModifiers?.lowercased() == "l"
    {
      if !event.isARepeat { companion?.toggleLoad() }
      return
    }
    super.sendEvent(event)
  }
}

final class Delegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  let model = Companion()
  var window: PlaygroundWindow!
  var item: NSStatusItem!

  func applicationDidFinishLaunching(_ notification: Notification) {
    let preview =
      CommandLine.arguments.count == 3
      && ["--preview", "--compact-preview"].contains(CommandLine.arguments[1])
    window = PlaygroundWindow(
      contentRect: .init(x: 0, y: 0, width: 1100, height: 740),
      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
      backing: .buffered, defer: false)
    window.title = "PetMouse"
    window.companion = model
    window.titlebarAppearsTransparent = true
    window.titleVisibility = .hidden
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: Playground(model: model))
    window.setContentSize(.init(width: 1100, height: 740))
    window.contentMinSize = .init(width: 920, height: 550)
    if CommandLine.arguments.contains("--compact-preview") {
      window.setContentSize(window.contentMinSize)
    }
    window.center()
    model.window = window
    if preview {
      window.orderBack(nil)
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.snapshot() }
      return
    }
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    item.button?.image = NSImage(
      systemSymbolName: "pawprint.fill", accessibilityDescription: "PetMouse")
    item.button?.toolTip = "PetMouse"
    let menu = NSMenu()
    menu.delegate = self
    item.menu = menu
    let main = NSMenu()
    let submenu = NSMenu()
    let appItem = NSMenuItem()
    main.addItem(appItem)
    appItem.submenu = submenu
    submenu.addItem(
      withTitle: "Đóng cửa sổ", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    submenu.addItem(
      withTitle: "Thoát PetMouse", action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q")
    app.mainMenu = main
    let testing = CommandLine.arguments.contains("--smoke-test")
    model.start(testing: testing)
    if testing {
      app.activate(ignoringOtherApps: false)
      window.makeKeyAndOrderFront(nil)
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.smokeTest() }
    } else {
      show()
    }
  }

  func application(_ sender: NSApplication, open urls: [URL]) {
    guard let url = urls.first else { return }
    model.importPet(url)
    if window != nil { show() }
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    func add(_ name: String, _ action: Selector, _ checked: Bool = false) {
      let row = menu.addItem(withTitle: name, action: action, keyEquivalent: "")
      row.target = self
      row.state = checked ? .on : .off
    }
    add("Mở PetMouse", #selector(show))
    add(model.paused ? "Tiếp tục" : "Tạm dừng", #selector(pause))
    menu.addItem(.separator())
    let list = NSMenu()
    let parent = menu.addItem(
      withTitle: "Thú cưng · " + model.pet.name, action: nil, keyEquivalent: "")
    parent.submenu = list
    for family in Family.allCases {
      if list.numberOfItems > 0 { list.addItem(.separator()) }
      for pet in family.pets {
        let row = list.addItem(
          withTitle: pet.name, action: #selector(selectPet(_:)), keyEquivalent: "")
        row.target = self
        row.tag = pet.rawValue
        row.state = pet == model.pet ? .on : .off
      }
    }
    add("Âm thanh", #selector(sound), model.sound)
    add("Theo chuột ngoài sân chơi", #selector(desktop), model.desktop)
    add("Dùng con trỏ PetMouse", #selector(dot), model.replaceCursor)
    menu.addItem(.separator())
    add("Thoát PetMouse", #selector(quit))
  }

  @objc func show() {
    app.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }
  @objc func pause() { model.paused.toggle() }
  @objc func sound() { model.sound.toggle() }
  @objc func desktop() { model.desktop.toggle() }
  @objc func dot() { model.preferences.marker.kind = model.replaceCursor ? .native : .dot }
  @objc func selectPet(_ item: NSMenuItem) {
    if let pet = Pet(rawValue: item.tag) { model.choose(pet) }
  }
  @objc func quit() { app.terminate(nil) }

  private func smokeTest() {
    menuNeedsUpdate(item.menu!)
    precondition(item.menu!.numberOfItems > 5)
    let entries = item.menu!.items.compactMap(\.submenu).flatMap(\.items).filter {
      !$0.isSeparatorItem
    }
    precondition(entries.map(\.tag) == Pet.allCases.map(\.rawValue))
    precondition(model.desktop, "Smoke test requires desktop mode")
    precondition(model.tab == .home)
    clickInWindow(x: 1065, y: 27)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
      precondition(self.model.drawer == .settings)
      self.clickInWindow(x: 896, y: 217)
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
        precondition(self.model.preferences.marker.kind == .paw, "Paw not selected")
        self.clickInWindow(x: 790, y: 217)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
          precondition(self.model.preferences.marker.kind == .dot, "Dot not selected")
          self.clickInWindow(x: 1000, y: 27)
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            precondition(self.model.drawer == .look)
            self.testStyle()
          }
        }
      }
    }
  }

  private func testStyle() {
    clickInWindow(x: 761, y: 463)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
      precondition(self.model.style.fur == 0x171619, "Coat palette did not update")
      self.testGallery()
    }
  }

  private func testGallery() {
    clickInWindow(x: 605, y: 27)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
      precondition(self.model.tab == .pets, "Gallery did not open")
      self.testTabs()
    }
  }

  private func testTabs() {
    // Only send events to this window. The system cursor never moves.
    clickInWindow(x: 770, y: 27)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
      precondition(self.model.tab == .frames, "Tab button did not respond")
      self.clickInWindow(x: 695, y: 27)
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
        precondition(self.model.tab == .play)
        self.clickInWindow(x: 550, y: 690)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
          precondition(self.model.selected == .load, "Action did not respond")
          self.testLoadShortcut()
        }
      }
    }
  }

  private func testLoadShortcut() {
    precondition(model.current == .load)
    let event = NSEvent.keyEvent(
      with: .keyDown, location: .zero, modifierFlags: [],
      timestamp: ProcessInfo.processInfo.systemUptime,
      windowNumber: window.windowNumber, context: nil, characters: "l",
      charactersIgnoringModifiers: "l",
      isARepeat: false, keyCode: 37)!
    window.sendEvent(event)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
      precondition(self.model.current != .load, "L did not stop loading")
      self.window.sendEvent(event)
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
        precondition(self.model.current == .load, "L did not start loading")
        self.testVolume()
      }
    }
  }

  private func testVolume() {
    clickInWindow(x: 743, y: 690)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
      precondition(
        self.model.current == .call && self.model.volume == 0.7, "Volume preview did not start")
      self.clickInWindow(x: 48, y: 410, dragTo: 281)
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
        precondition(
          abs((self.model.volume ?? 0) - 0.75) < 0.04,
          "Slider didn't retain manual level: \(String(describing:self.model.volume))")
        self.clickInWindow(x: 550, y: 690)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
          precondition(self.model.volume == nil, "Volume preview stayed active")
          self.testMenuAndClick()
        }
      }
    }
  }

  private func testMenuAndClick() {
    // Reproduce AppKit's nested tracking loop without posting events to another app.
    let event = NSEvent.mouseEvent(
      with: .rightMouseDown, location: .zero, modifierFlags: [],
      timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
      context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
    model.observe(event)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
      precondition(self.model.current == .right, "Right click did not interrupt preview")
      self.testPopup()
    }
  }

  private func testPopup() {
    let menu = NSMenu()
    menu.addItem(withTitle: "PetMouse", action: nil, keyEquivalent: "")
    var inspected = false
    let timeout = Timer(timeInterval: 0.14, repeats: false) { _ in
      self.model.verifyOverlay(visible: true)
      inspected = true
      menu.cancelTracking()
    }
    RunLoop.main.add(timeout, forMode: .common)
    menu.popUp(positioning: nil, at: CGPoint(x: 550, y: 370), in: window.contentView)
    timeout.invalidate()
    precondition(inspected, "Smoke test menu dismissed before inspection")
    testClose()
  }

  private func clickInWindow(x: CGFloat, y: CGFloat, dragTo: CGFloat? = nil) {
    var types: [NSEvent.EventType] = [.leftMouseDown]
    if dragTo != nil { types.append(.leftMouseDragged) }
    types.append(.leftMouseUp)
    for type in types {
      let p = CGPoint(x: x, y: window.frame.height - (type == .leftMouseDown ? y : (dragTo ?? y)))
      let event = NSEvent.mouseEvent(
        with: type, location: p, modifierFlags: [],
        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
        context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
      window.sendEvent(event)
    }
  }

  private func testClose() {
    window.close()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
      self.model.verifyOverlay(visible: true)
      self.model.paused = true
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
        self.model.verifyOverlay(visible: false)
        print(
          "PASS: dashboard, paw and dot, palette, tabs, load toggle, volume preview and slider, menu tracking, right click, desktop dot, window close, click-through pet, cursor restore"
        )
        self.quit()
      }
    }
  }
  func applicationWillTerminate(_ notification: Notification) { model.stop() }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    show()
    return true
  }

  private func snapshot() {
    let view = window.contentView!
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    let name =
      model.drawer == .settings
      ? model.settingsPage.rawValue : (model.drawer == .look ? "Ngoại hình" : model.tab.rawValue)
    let path = CommandLine.arguments[2] + "/" + name + ".png"
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    if model.tab == .pets {
      app.terminate(nil)
      return
    }
    switch (model.tab, model.drawer, model.settingsPage) {
    case (.home, nil, _): model.drawer = .look
    case (.home, .look, _): model.drawer = .settings
    case (.home, .settings, .cursor): model.settingsPage = .actions
    case (.home, .settings, .actions): model.settingsPage = .general
    case (.home, .settings, .general):
      model.drawer = nil
      model.tab = .play
    case (.play, _, _): model.tab = .frames
    case (.frames, _, _): model.tab = .actual
    default: model.tab = .pets
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.snapshot() }
  }
}

app.setActivationPolicy(.accessory)
let delegate = Delegate()
app.delegate = delegate
app.run()
