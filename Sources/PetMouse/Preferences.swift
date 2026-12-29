import AppKit
import UniformTypeIdentifiers

struct PetStyle: Codable, Equatable {
  var fur: Int?
  var eye: Int?
  var border = 0xffffff
  var outlined = true
  var shaded = true

  func eyeColor(_ pet: Pet) -> Int {
    if let eye { return eye }
    switch pet {
    case .corgi: return 0x2d1c10
    case .shiba: return 0x261810
    case .redPanda: return 0xfdf8f2
    case .fox: return 0x261710
    case .hamster: return 0x261a14
    case .bunny: return 0x352229
    case .cat: return 0xffce21
    case .ragdoll: return 0x64c6ff
    case .panda, .otter, .possum, .capybara: return 0xffefdb
    case .bengal, .fold, .munchkin, .sphynx: return 0xc0e56e
    case .sheep: return 0xffc24a
    default: return pet.slender ? 0xffb337 : 0xfff4d9
    }
  }
}

enum MarkerKind: String, Codable, CaseIterable {
  case dot = "Chấm tròn"
  case paw = "Dấu chân"
  case native = "macOS"
}

struct Marker: Codable, Equatable {
  var kind = MarkerKind.dot
  var color = 0
  var diameter = 8.0
  var inFront = true
  var overText = false
  // Keep the original on-disk key and the user's previous choice.
  var useTextCursor: Bool {
    get { !overText }
    set { overText = !newValue }
  }
  var capture = false
}

struct PetPreset: Codable, Equatable {
  let name: String
  let species: Int
  let style: PetStyle
  let size: Double

  static func read(_ data: Data) throws -> Self {
    guard data.count <= 16384 else { throw CocoaError(.fileReadTooLarge) }
    let entry = try JSONDecoder().decode(Self.self, from: data)
    guard Pet(rawValue: entry.species) != nil, (44...144).contains(entry.size),
      !entry.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
      entry.name.count <= 48,
      [entry.style.fur, entry.style.eye, entry.style.border].compactMap({ $0 }).allSatisfy({
        (0...0xffffff).contains($0)
      })
    else { throw CocoaError(.fileReadCorruptFile) }
    return entry
  }
}

struct Preferences: Codable {
  var styles: [Int: PetStyle] = [:]
  var marker = Marker()
  var disabled: Set<Int> = []
  var shortcut = "⌥⇧P"
  var presets: [PetPreset] = []

  func allows(_ move: Move) -> Bool { !disabled.contains(move.gesture.rawValue) }
  static func load(_ defaults: UserDefaults) -> Self {
    if let data = defaults.data(forKey: "preferencesV2"),
      let prefs = try? JSONDecoder().decode(Self.self, from: data)
    {
      return prefs
    }
    var prefs = Self()
    if defaults.object(forKey: "replaceCursor") != nil && !defaults.bool(forKey: "replaceCursor") {
      prefs.marker.kind = .native
    }
    return prefs
  }
}

#if !PETMOUSE_BRIDGE
extension Companion {
  var style: PetStyle {
    get { style(for: pet) }
    set { preferences.styles[pet.rawValue] = newValue }
  }
  func style(for pet: Pet) -> PetStyle { preferences.styles[pet.rawValue] ?? PetStyle() }
  func use(_ preset: PetPreset) {
    guard let pet = Pet(rawValue: preset.species) else { return }
    choose(pet)
    style = preset.style
    size = preset.size
  }
  func importPet(_ url: URL) {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    guard url.isFileURL, url.pathExtension.lowercased() == "petmouse" else {
      notice = "Chọn tệp .petmouse được xuất từ PetMouse. Tệp .catcursor không tương thích."
      return
    }
    do {
      guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
        throw CocoaError(.fileReadUnknown)
      }
      let handle = try FileHandle(forReadingFrom: url)
      defer { try? handle.close() }
      let preset = try PetPreset.read(handle.read(upToCount: 16385) ?? Data())
      if !preferences.presets.contains(preset) { preferences.presets.append(preset) }
      tab = .home
      use(preset)
      drawer = .look
    } catch { notice = "Không thể đọc mẫu thú cưng. Hãy kiểm tra lại tệp .petmouse." }
  }
  func exportPet() {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [UTType(filenameExtension: "petmouse") ?? .data]
    panel.nameFieldStringValue = pet.name + ".petmouse"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    let name = String(url.deletingPathExtension().lastPathComponent.prefix(48))
    let preset = PetPreset(name: name, species: pet.rawValue, style: style, size: size)
    do {
      guard url.pathExtension.lowercased() == "petmouse" else {
        throw CocoaError(.fileWriteInvalidFileName)
      }
      try JSONEncoder().encode(preset).write(to: url, options: .atomic)
    } catch { notice = "Không thể lưu tệp ở vị trí này." }
  }
}
#endif
