import Carbon.HIToolbox
import ServiceManagement

final class PauseShortcut {
  static let choices = ["⌥⇧P", "⌥⇧C", "⌃⌥P", "Tắt"]
  private var reference: EventHotKeyRef?
  private var handler: EventHandlerRef?
  var perform: (() -> Void)?

  func register(_ value: String) -> Bool {
    stop()
    if value == "Tắt" { return true }
    let modifiers = optionKey | (value == "⌃⌥P" ? controlKey : shiftKey)
    let code = value == "⌥⇧C" ? kVK_ANSI_C : kVK_ANSI_P
    let identifier = EventHotKeyID(signature: 0x5045_544D, id: 1)
    let target = GetApplicationEventTarget()
    var spec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    guard
      InstallEventHandler(
        target,
        { _, event, info in
          guard let info, let event else { return OSStatus(eventNotHandledErr) }
          var key = EventHotKeyID()
          let result = GetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
            MemoryLayout<EventHotKeyID>.size, nil, &key)
          guard result == noErr, key.signature == 0x5045_544D, key.id == 1 else {
            return OSStatus(eventNotHandledErr)
          }
          Unmanaged<PauseShortcut>.fromOpaque(info).takeUnretainedValue().perform?()
          return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler) == noErr
    else { return false }
    guard
      RegisterEventHotKey(UInt32(code), UInt32(modifiers), identifier, target, 0, &reference)
        == noErr
    else {
      stop()
      return false
    }
    return true
  }
  func stop() {
    if let reference { UnregisterEventHotKey(reference) }
    if let handler { RemoveEventHandler(handler) }
    reference = nil
    handler = nil
  }
  deinit { stop() }
}

extension Companion {
  func launchAtLogin(_ enabled: Bool) {
    do {
      if enabled {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
    } catch {
      notice =
        "Không thể thay đổi mục đăng nhập. Hãy kiểm tra Cài đặt hệ thống → Cài đặt chung → Mục đăng nhập."
    }
    refreshLogin()
    if loginPending { SMAppService.openSystemSettingsLoginItems() }
  }
  func refreshLogin() {
    let status = SMAppService.mainApp.status
    loginPending = status == .requiresApproval
    loginEnabled = status == .enabled || loginPending
  }
}
