import SwiftUI

struct HoneySwitch: ToggleStyle {
  func makeBody(configuration: Configuration) -> some View {
    Button {
      configuration.isOn.toggle()
    } label: {
      HStack(spacing: 8) {
        configuration.label
        Spacer(minLength: 4)
        Capsule().fill(configuration.isOn ? Color.honey : Color.black.opacity(0.15))
          .frame(width: 40, height: 23)
          .overlay {
            Circle().fill(Color.coffee)
              .overlay(Circle().strokeBorder(.white, lineWidth: 2))
              .frame(width: 19, height: 19).offset(x: configuration.isOn ? 8.5 : -8.5)
              .animation(.easeOut(duration: 0.15), value: configuration.isOn)
          }
      }.contentShape(Rectangle())
    }.buttonStyle(.plain).accessibilityValue(configuration.isOn ? "Bật" : "Tắt")
  }
}

struct Dashboard: View {
  @ObservedObject var model: Companion
  @State private var move = Move.sit
  @State private var since = Date.distantPast
  @State private var hovering: Move?
  private let examples: [Move] = [.walk, .left, .roll, .dizzy, .sleep, .call]
  private let titles = ["Di chuyển", "Nhấp chuột", "Cuộn", "Lắc chuột", "Nghỉ ngơi", "Âm lượng"]

  var body: some View {
    HStack(spacing: 24) {
      if model.drawer == nil { intro.frame(width: 288) }
      VStack(spacing: 12) {
        stage
        LazyVGrid(
          columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12
        ) {
          ForEach(Array(examples.enumerated()), id: \.offset) { i, action in
            let enabled = model.preferences.allows(action)
            Button {
              move = action
              since = Date()
              if action == .call { model.playSound() }
            } label: {
              VStack(spacing: 2) {
                Illustration(pet: model.pet, kind: .pose(action, action.pose), style: model.style)
                  .frame(width: 84, height: 73)
                Text(titles[i]).font(.system(size: 13, weight: .semibold, design: .rounded))
              }.padding(.vertical, 10).frame(maxWidth: .infinity)
                .background(
                  .white.opacity(hovering == action ? 1 : 0.55),
                  in: RoundedRectangle(cornerRadius: 20)
                )
                .overlay(alignment: .topTrailing) {
                  if !enabled {
                    Image(systemName: "pause.circle").foregroundStyle(Color.coffee.opacity(0.74))
                      .padding(10)
                  }
                }
                .contentShape(Rectangle())
            }.buttonStyle(.plain).onHover { hovering = $0 ? action : nil }
              .help("Xem thử " + titles[i].lowercased())
          }
        }
      }
      if let drawer = model.drawer {
        VStack(spacing: 16) {
          HStack {
            Text(drawer.rawValue).font(.system(size: 21, weight: .bold, design: .rounded))
            Spacer()
            Button {
              model.drawer = nil
            } label: {
              Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).frame(
                width: 26, height: 26
              ).background(Color.black.opacity(0.05), in: Circle())
            }.buttonStyle(.plain).help("Đóng")
          }
          if drawer == .look { Looks(model: model) } else { Options(model: model) }
        }.padding(20).frame(width: 352).frame(maxHeight: .infinity, alignment: .top)
          .background(Color(white: 0.985), in: RoundedRectangle(cornerRadius: 26))
          .shadow(color: .black.opacity(0.06), radius: 14, y: 5)
      }
    }.padding(.horizontal, 28).padding(.top, 14).padding(.bottom, 24)
      .onChange(of: model.pet) { _ in
        move = .sit
        since = .distantPast
      }
  }

  private var intro: some View {
    VStack(alignment: .leading, spacing: 16) {
      Spacer()
      HStack(spacing: 7) {
        Circle().fill(model.paused ? Color.gray : Color(red: 0.18, green: 0.61, blue: 0.38)).frame(
          width: 8, height: 8)
        Text(model.paused ? "Tạm dừng" : (model.desktop ? "Đang theo chuột" : "Chỉ trong sân chơi"))
          .foregroundStyle(Color.coffee.opacity(0.74))
      }
      Text(model.pet.name).font(.system(size: 36, weight: .bold, design: .rounded))
        .minimumScaleFactor(0.7).lineLimit(2)
      Text("Chọn một động tác để xem thử, hoặc vào Sân chơi để tương tác trực tiếp.")
        .foregroundStyle(Color.coffee.opacity(0.74)).font(.system(size: 15, design: .rounded))
        .lineSpacing(4).fixedSize(horizontal: false, vertical: true)
      Toggle("Bật PetMouse", isOn: Binding(get: { !model.paused }, set: { model.paused = !$0 }))
        .toggleStyle(HoneySwitch()).font(.system(size: 15, weight: .semibold, design: .rounded))
        .padding(15).background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 18))
      Button {
        model.showDrawer(.look)
      } label: {
        Label("Tùy chỉnh thú cưng", systemImage: "paintpalette.fill")
          .font(.system(size: 15, weight: .bold, design: .rounded)).frame(maxWidth: .infinity)
          .frame(height: 47)
          .background(Color.honey, in: Capsule())
      }.buttonStyle(.plain)
      Button {
        model.showDrawer(.settings)
      } label: {
        Label("Cài đặt con trỏ và hành động", systemImage: "slider.horizontal.3")
          .frame(maxWidth: .infinity).frame(height: 36).contentShape(Rectangle())
      }.buttonStyle(.plain)
      Spacer()
      Divider()
      HStack(spacing: 12) {
        Image(systemName: "pawprint.fill").font(.title2)
        Text("Đóng cửa sổ để chạy nền. Mở lại từ dấu chân trên thanh menu.").font(.callout)
          .foregroundStyle(Color.coffee.opacity(0.74)).fixedSize(horizontal: false, vertical: true)
      }
      Button("Thoát PetMouse") { NSApplication.shared.terminate(nil) }.buttonStyle(.plain)
        .fontWeight(.bold)
    }.padding(.horizontal, 10)
  }

  private var stage: some View {
    GeometryReader { g in
      let side = min(g.size.width * 0.52, g.size.height * 0.81)
      let scale = side * (0.65 + model.size * 0.0035)
      let marker = model.preferences.marker
      ZStack {
        Ellipse().fill(Color.honey)
          .frame(width: side * 1.32, height: side * 0.43).offset(y: side * 0.24)
        TimelineView(.animation(minimumInterval: 1 / 30)) { time in
          let age = time.date.timeIntervalSince(since)
          let active = age < (move.walking ? 3 : 1) * move.duration
          let pose: Move = active ? move : .sit
          let phase =
            active
            ? age / move.duration : time.date.timeIntervalSinceReferenceDate / Move.sit.duration
          let extent = pose == .call ? min(scale, g.size.height * 0.72) : scale
          Illustration(
            pet: model.pet, kind: .pose(pose, phase), actualSize: true, style: model.style
          )
          .frame(width: extent, height: pose == .call ? extent * 1.76 : extent)
          .offset(y: pose == .call ? extent * 0.19 : 0)
        }
        Group {
          if marker.kind == .native {
            Image(systemName: "cursorarrow").font(.system(size: 25, weight: .bold))
          } else {
            Canvas { ctx, size in
              ctx.withCGContext { c in
                drawPointerDot(
                  in: c, at: CGPoint(x: size.width / 2, y: size.height / 2), marker: marker)
              }
            }.frame(width: 48, height: 48).scaleEffect(1.55)
          }
        }.offset(x: -side * 0.30, y: side * 0.34)
      }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }
}

extension Color {
  static let honey = Color(red: 0.94, green: 0.72, blue: 0.22)
  init(rgb: Int) {
    self.init(
      red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
      blue: Double(rgb & 255) / 255)
  }
  var rgb: Int {
    guard let c = NSColor(self).usingColorSpace(.sRGB) else { return 0 }
    return Int(round(c.redComponent * 255)) << 16 | Int(round(c.greenComponent * 255)) << 8
      | Int(round(c.blueComponent * 255))
  }
}
