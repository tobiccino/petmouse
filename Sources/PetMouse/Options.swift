import SwiftUI
import UniformTypeIdentifiers

extension View {
  fileprivate func section() -> some View {
    self.frame(maxWidth: .infinity, alignment: .leading).padding(14)
      .background(Color.black.opacity(0.045), in: RoundedRectangle(cornerRadius: 16))
  }
}

struct Looks: View {
  @ObservedObject var model: Companion
  @State private var family: Family?
  @State private var selecting = false
  private var group: Family { family ?? model.pet.family }
  private let colors = [0x171619, 0xf5eee2, 0x898ca1, 0xa66344, 0xed923a, 0xe987a8, 0x4fa5a3]
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 14) {
        HStack {
          Menu {
            ForEach(Family.allCases, id: \.self) { entry in
              Button(entry.rawValue) { family = entry }
            }
          } label: {
            Text(group.rawValue)
          }.fixedSize()
          Spacer()
          Button("Xem tất cả · \(Pet.allCases.count)") { model.tab = .pets }.buttonStyle(.plain)
            .fontWeight(.semibold)
        }
        ScrollViewReader { proxy in
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
              ForEach(group.pets, id: \.self) { pet in
                Button {
                  model.choose(pet)
                } label: {
                  VStack(spacing: 3) {
                    Illustration(
                      pet: pet, kind: .pose(pet.galleryPose, 0), style: model.style(for: pet)
                    ).frame(width: 73, height: 70)
                    Text(pet.name).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(
                      0.72)
                  }.frame(width: 94).padding(.vertical, 7)
                    .background(
                      model.pet == pet ? Color.honey.opacity(0.35) : Color.black.opacity(0.045),
                      in: RoundedRectangle(cornerRadius: 15))
                }.buttonStyle(.plain).id(pet)
              }
            }
          }.onAppear { proxy.scrollTo(model.pet, anchor: .center) }
        }
        VStack(spacing: 10) {
          HStack {
            Text("Kích thước").fontWeight(.semibold)
            Spacer()
            Text("\(Int(model.size)) pt").monospacedDigit()
          }
          Slider(
            value: Binding(get: { model.size }, set: { model.size = $0.rounded() }), in: 44...144)
          Divider()
          Toggle("Đổ bóng", isOn: $model.style.shaded)
        }.section()
        VStack(spacing: 12) {
          HStack {
            Text("Màu lông")
            Spacer()
            ColorPicker(
              "Màu lông",
              selection: Binding(
                get: { Color(rgb: model.style.fur ?? model.pet.profile.coat) },
                set: { model.style.fur = $0.rgb }), supportsOpacity: false
            ).labelsHidden()
          }
          HStack {
            ForEach(colors, id: \.self) { color in
              Button {
                model.style.fur = color
              } label: {
                Circle().fill(Color(rgb: color)).frame(width: 27, height: 27)
                  .overlay(Circle().stroke(.black.opacity(0.1)))
                  .overlay {
                    if color == model.style.fur {
                      Image(systemName: "checkmark").foregroundStyle(
                        color == 0xf5eee2 ? Color.black : Color.white)
                    }
                  }
              }.buttonStyle(.plain).accessibilityLabel(String(format: "Màu #%06X", color))
              if color != colors.last { Spacer(minLength: 0) }
            }
          }
          Divider()
          HStack {
            Text("Viền mắt")
            Spacer()
            ColorPicker(
              "Viền mắt",
              selection: Binding(
                get: { Color(rgb: model.style.eyeColor(model.pet)) },
                set: { model.style.eye = $0.rgb }), supportsOpacity: false
            ).labelsHidden()
          }
          HStack {
            Toggle("Viền ngoài", isOn: $model.style.outlined)
            ColorPicker(
              "Màu viền",
              selection: Binding(
                get: { Color(rgb: model.style.border) }, set: { model.style.border = $0.rgb }),
              supportsOpacity: false
            ).labelsHidden().disabled(!model.style.outlined)
          }
        }.section()
        HStack {
          Button("Màu mặc định") { model.style = PetStyle() }
          Spacer()
          Button("Xuất mẫu…") { model.exportPet() }
        }
        Button {
          selecting = true
        } label: {
          Label("Thêm hoặc thả tệp .petmouse", systemImage: "plus.circle.fill")
            .frame(maxWidth: .infinity).padding(.vertical, 14).background(
              Color.honey.opacity(0.27), in: RoundedRectangle(cornerRadius: 15))
        }.buttonStyle(.plain)
        ForEach(Array(model.preferences.presets.enumerated()), id: \.offset) { index, preset in
          HStack {
            Button(preset.name) {
              family = nil
              model.use(preset)
            }.buttonStyle(.plain)
            Spacer()
            Button {
              model.preferences.presets.remove(at: index)
            } label: {
              Image(systemName: "minus.circle")
            }.buttonStyle(.plain).help("Bỏ khỏi danh sách")
          }.section()
        }
      }.padding(2)
    }.toggleStyle(HoneySwitch()).controlSize(.small)
      .fileImporter(
        isPresented: $selecting,
        allowedContentTypes: [UTType(filenameExtension: "petmouse") ?? .data]
      ) { result in
        if case .success(let url) = result { model.importPet(url) }
      }
  }
}

struct Options: View {
  @ObservedObject var model: Companion
  var body: some View {
    VStack(spacing: 15) {
      HStack(spacing: 0) {
        ForEach(SettingsPage.allCases, id: \.self) { page in
          Button {
            model.settingsPage = page
          } label: {
            Text(page.rawValue).fontWeight(model.settingsPage == page ? .bold : .medium)
              .frame(maxWidth: .infinity).frame(height: 30)
              .background(model.settingsPage == page ? Color.white : Color.clear, in: Capsule())
              .contentShape(Capsule())
          }.buttonStyle(.plain)
        }
      }.padding(4).background(Color.black.opacity(0.06), in: Capsule())
      ScrollView {
        VStack(alignment: .leading, spacing: 14) {
          switch model.settingsPage {
          case .cursor: cursor
          case .actions: actions
          case .general: general
          }
        }.padding(2).frame(maxWidth: .infinity, alignment: .leading)
      }
    }.toggleStyle(HoneySwitch()).controlSize(.small)
  }

  @ViewBuilder private var cursor: some View {
    HStack(spacing: 8) {
      ForEach(MarkerKind.allCases, id: \.self) { kind in
        let selected = model.preferences.marker.kind == kind
        Button {
          model.preferences.marker.kind = kind
        } label: {
          VStack(spacing: 9) {
            Image(
              systemName: kind == .native
                ? "cursorarrow" : (kind == .dot ? "circle.fill" : "pawprint.fill")
            )
            .font(.system(size: kind == .dot ? 13 : 27)).frame(height: 40)
            Text(kind.rawValue).font(.system(size: 12, weight: .semibold, design: .rounded))
          }.padding(.vertical, 11).frame(maxWidth: .infinity)
            .background(
              selected ? Color.honey : Color.black.opacity(0.05),
              in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain)
      }
    }
    if model.replaceCursor {
      VStack(spacing: 12) {
        HStack {
          Text("Màu con trỏ")
          Spacer()
          ColorPicker(
            "Màu con trỏ",
            selection: Binding(
              get: { Color(rgb: model.preferences.marker.color) },
              set: { model.preferences.marker.color = $0.rgb }), supportsOpacity: false
          ).labelsHidden()
        }
        HStack {
          Text("Kích thước")
          Spacer()
          Text("\(Int(model.preferences.marker.diameter)) pt").monospacedDigit()
        }
        Slider(
          value: Binding(
            get: { model.preferences.marker.diameter },
            set: { model.preferences.marker.diameter = $0.rounded() }), in: 5...30)
        Divider()
        Toggle("Luôn nằm trên thú cưng", isOn: $model.preferences.marker.inFront)
        Toggle("Dùng con trỏ chữ I trên văn bản", isOn: $model.preferences.marker.useTextCursor)
      }.section()
    } else {
      Text("Giữ con trỏ của macOS và để thú cưng đi bên cạnh.").foregroundStyle(
        Color.coffee.opacity(0.74))
    }
    VStack(alignment: .leading, spacing: 6) {
      Toggle("Hiện trong ảnh chụp", isOn: $model.preferences.marker.capture)
      Text(
        "Khi tắt, PetMouse yêu cầu macOS ẩn các lớp nổi. Một số công cụ chụp hoặc chia sẻ màn hình vẫn có thể hiển thị chúng."
      ).font(.callout).foregroundStyle(Color.coffee.opacity(0.74)).fixedSize(
        horizontal: false, vertical: true)
    }.section()
    Button("Đặt lại con trỏ") { model.preferences.marker = Marker() }
  }

  @ViewBuilder private var actions: some View {
    Text("Tắt các phản ứng tự động không cần dùng. Bạn vẫn có thể xem thử ở Tổng quan.")
      .foregroundStyle(Color.coffee.opacity(0.74))
    VStack(spacing: 4) {
      ForEach(Move.gestures, id: \.self) { action in
        Toggle(
          isOn: Binding(
            get: { model.preferences.allows(action) },
            set: { enabled in
              if enabled {
                model.preferences.disabled.remove(action.rawValue)
              } else {
                model.preferences.disabled.insert(action.rawValue)
              }
            })
        ) {
          HStack {
            Illustration(pet: model.pet, kind: .pose(action, action.pose), style: model.style)
              .frame(width: 35, height: 33)
            Text(action.gestureTitle)
          }
        }
      }
    }.section()
    Button("Bật tất cả") { model.preferences.disabled.removeAll() }
  }

  @ViewBuilder private var general: some View {
    VStack(spacing: 12) {
      Toggle("Tiếng kêu", isOn: $model.sound)
      HStack {
        Text("Âm lượng")
        Spacer()
        Text("\(Int((model.level*100).rounded()))%")
      }
      HStack {
        Slider(value: $model.level, in: 0...1)
        Button {
          model.playSound()
        } label: {
          Image(systemName: "speaker.wave.2.fill")
        }.help("Nghe thử")
      }.disabled(!model.sound)
    }.section()
    VStack(spacing: 12) {
      Toggle("Theo chuột ngoài sân chơi", isOn: $model.desktop)
      Toggle("Tạm dừng", isOn: $model.paused)
      Divider()
      Toggle(
        "Mở khi đăng nhập",
        isOn: Binding(get: { model.loginEnabled }, set: { model.launchAtLogin($0) }))
      if model.loginPending {
        Text("Cần phê duyệt trong Cài đặt hệ thống.").foregroundStyle(Color.coffee.opacity(0.74))
      }
      HStack {
        Text("Phím tạm dừng")
        Spacer()
        Picker("Phím tạm dừng", selection: $model.preferences.shortcut) {
          ForEach(PauseShortcut.choices, id: \.self) { Text($0).tag($0) }
        }.labelsHidden().fixedSize()
      }
      if !model.shortcutReady && model.preferences.shortcut != "Tắt" {
        Text("Phím tắt không khả dụng. Hãy chọn tổ hợp khác.").foregroundStyle(
          Color.coffee.opacity(0.74))
      }
    }.section().onAppear { model.refreshLogin() }
      .onReceive(
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
      ) { _ in model.refreshLogin() }
    Text(
      "PetMouse · \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.1.1")"
    ).font(.caption).foregroundStyle(Color.coffee.opacity(0.74))
  }
}
