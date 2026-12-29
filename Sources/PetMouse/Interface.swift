import SwiftUI

extension Color {
  static let paper = Color(red: 0.929, green: 0.927, blue: 0.921)
  static let coffee = Color(red: 0.18, green: 0.15, blue: 0.15)
  static let yolk = Color(red: 1, green: 0.74, blue: 0.18)
}

struct Illustration: View {
  enum Kind {
    case portrait
    case yarn(CGFloat)
    case pose(Move, CGFloat, Bool = false)
  }
  var pet: Pet
  var kind: Kind
  var actualSize = false
  var style = PetStyle()

  var body: some View {
    Canvas { context, size in
      context.withCGContext { c in
        let art = Art(c: c, pet: pet, style: style)
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let side = min(size.width, size.height)
        switch kind {
        case .portrait:
          art.group(center.x, center.y + side * 0.04, sx: side / 54, sy: side / 54) {
            art.head(look: .zero, move: .walk, t: 0)
          }
        case .yarn(let angle):
          art.yarn(at: center, angle: angle, size: side * 0.40)
        case .pose(let move, let phase, let selected):
          let scale: CGFloat = move.walking ? min(side, size.width / 1.34) : side
          art.draw(
            at: move == .call && !actualSize ? center + CGPoint(x: 0, y: side * 0.15) : center,
            size: move == .call && !actualSize ? side * 0.76 : scale, move: move, phase: phase,
            look: move.walking ? .init(x: -1, y: 0) : .init(x: -0.5, y: 0.25), selected: selected)
        }
      }
    }
    .accessibilityHidden(true)
  }
}

struct ControlStyle: ButtonStyle {
  var active = false
  var circle = false
  @State private var hover = false
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .padding(.horizontal, circle ? 3 : 13)
      .frame(height: 34)
      .background(.white.opacity(active ? 0.95 : (hover ? 0.54 : 0)), in: Capsule())
      .overlay(Capsule().strokeBorder(active && circle ? Color.yolk : .clear, lineWidth: 1.8))
      .scaleEffect(configuration.isPressed ? 0.94 : 1)
      .contentShape(Capsule())
      .onHover { hover = $0 }
  }
}

struct Playground: View {
  @ObservedObject var model: Companion

  @State private var hovering: Move?
  @State private var frameIndex = 0
  @State private var playing = true

  var body: some View {
    VStack(spacing: 0) {
      header
      if model.tab == .home {
        Dashboard(model: model)
      } else if model.tab == .pets {
        PetGallery(model: model)
      } else {
        ZStack {
          switch model.tab {
          case .home, .pets: EmptyView()
          case .play:
            Desk(model: model)
            if model.paused {
              Button("Tiếp tục theo chuột") { model.paused = false }
                .buttonStyle(.borderedProminent)
            }
          case .frames: frames
          case .actual: actual
          }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {
          if model.tab != .play {
            Picker("Hoạt ảnh", selection: $model.selected) {
              ForEach(Move.allCases, id: \.self) { move in
                Text(move.name(model.pet)).tag(move)
              }
            }.frame(width: 213).onChange(of: model.selected) { _ in frameIndex = 0 }
          }
        }
        actions
      }
    }
    .font(.system(size: 13, weight: .medium, design: .rounded))
    .foregroundStyle(Color.coffee)
    .frame(minWidth: 920, minHeight: 550)
    .background(Color.paper)
    .preferredColorScheme(.light)
    .ignoresSafeArea()
    .tint(Color(red: 0.91, green: 0.66, blue: 0.08))
    .dropDestination(for: URL.self) { items, _ in
      guard let url = items.first else { return false }
      model.importPet(url)
      return true
    }
    .alert(
      "PetMouse",
      isPresented: Binding(get: { model.notice != nil }, set: { if !$0 { model.notice = nil } })
    ) {
      Button("Đóng") { model.notice = nil }
    } message: {
      Text(model.notice ?? "")
    }
  }

  private var header: some View {
    HStack(spacing: 4) {
      Illustration(pet: .cat, kind: .portrait).frame(width: 32, height: 32)
      Text("PetMouse").font(.system(size: 17, weight: .bold, design: .rounded))
      Spacer()
      ForEach(Tab.allCases, id: \.self) { tab in
        Button(tab.rawValue) {
          model.drawer = nil
          model.tab = tab
        }
        .buttonStyle(ControlStyle(active: model.tab == tab))
      }
      Divider().frame(height: 18).padding(.horizontal, 10)
      Button {
        model.sound.toggle()
      } label: {
        Image(systemName: model.sound ? "speaker.wave.2.fill" : "speaker.slash.fill")
          .frame(width: 26, height: 26)
      }
      .buttonStyle(ControlStyle(circle: true))
      .help(model.sound ? "Tắt âm thanh" : "Bật âm thanh")
      Button {
        model.showDrawer(.look)
      } label: {
        HStack(spacing: 6) {
          Illustration(pet: model.pet, kind: .portrait, style: model.style).frame(
            width: 30, height: 30)
          Image(systemName: "chevron.down").font(.caption.bold())
        }.frame(width: 68)
      }
      .buttonStyle(ControlStyle(active: true, circle: true))
      .help("Đổi thú cưng · " + model.pet.name)
      .accessibilityLabel("Đổi thú cưng")
      Button {
        model.showDrawer(.settings)
      } label: {
        Image(systemName: "slider.horizontal.3").frame(width: 28, height: 28)
      }
      .buttonStyle(
        ControlStyle(active: model.drawer == .settings && model.tab == .home, circle: true)
      )
      .help("Tùy chỉnh")

    }
    .padding(.leading, 85).padding(.trailing, 16).frame(height: 54)
  }

  private var actions: some View {
    HStack(spacing: 0) {
      ForEach(Move.gestures, id: \.self) { action in
        let active = (model.tab == .play ? model.current : model.selected).gesture == action
        Button {
          frameIndex = 0
          model.preview(action)
        } label: {
          VStack(spacing: 0) {
            Illustration(
              pet: model.pet, kind: .pose(action, action.pose, active), style: model.style
            )
            .frame(maxWidth: 82, maxHeight: 82)
            Text(
              action == .walk && model.tab == .play && model.current == .run
                ? "Chạy" : action.gestureTitle
            ).lineLimit(1).minimumScaleFactor(0.8)
              .font(.system(size: 12, weight: active ? .bold : .medium, design: .rounded))
          }
          .padding(.bottom, 9).frame(maxWidth: .infinity)
          .background(
            .white.opacity(hovering == action ? 0.55 : 0), in: RoundedRectangle(cornerRadius: 16)
          )
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(model.tab == .play && !model.preferences.allows(action))
        .opacity(model.tab == .play && !model.preferences.allows(action) ? 0.4 : 1)
        .onHover { hovering = $0 ? action : nil }
      }
    }
    .padding(.horizontal, 20).padding(.bottom, 12).frame(height: 116)
  }

  private var frames: some View {
    VStack(spacing: 14) {
      Text(model.pet.name + "  /  " + model.selected.name(model.pet))
        .font(.system(size: 18, weight: .bold, design: .rounded))
      LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 6), spacing: 12
      ) {
        ForEach(0..<12, id: \.self) { i in
          Button {
            frameIndex = i
            playing = false
            model.tab = .actual
          } label: {
            Illustration(
              pet: model.pet, kind: .pose(model.selected, CGFloat(i) / 12), style: model.style
            )
            .frame(height: 120)
            .background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 18))
            .overlay(alignment: .topLeading) {
              Text(String(format: "%02d", i + 1)).font(.caption.monospacedDigit())
                .foregroundStyle(.secondary).padding(9)
            }
          }.buttonStyle(.plain)
        }
      }
      Text("Chọn một khung để xem ở kích thước thật").foregroundStyle(.secondary)
    }.padding(.horizontal, 48).padding(.top, 24)
  }

  private var actual: some View {
    VStack(spacing: 24) {
      TimelineView(.animation(minimumInterval: 1 / 30, paused: !playing)) { time in
        let phase =
          playing
          ? time.date.timeIntervalSinceReferenceDate / model.selected.duration
          : Double(frameIndex) / 12
        Illustration(
          pet: model.pet, kind: .pose(model.selected, phase), actualSize: true, style: model.style
        )
        .frame(
          width: model.size, height: model.selected == .call ? model.size * 1.76 : model.size
        )
        .offset(y: model.selected == .call ? model.size * 0.2 : 0)
      }.frame(width: 200, height: 190)
      HStack(spacing: 16) {
        Button {
          playing.toggle()
        } label: {
          Image(systemName: playing ? "pause.fill" : "play.fill")
        }
        .buttonStyle(.plain)
        Text(model.selected.name(model.pet))
        Divider().frame(height: 16)
        Slider(value: $model.size, in: 44...144, step: 2).frame(width: 145)
        Text("\(Int(model.size)) pt").monospacedDigit()
      }
      .padding(.horizontal, 18).padding(.vertical, 10)
      .background(.white.opacity(0.9), in: Capsule())
    }
  }
}

struct PetGallery: View {
  @ObservedObject var model: Companion
  @State private var family: Family?
  @State private var hovering: Pet?
  var body: some View {
    VStack(spacing: 16) {
      HStack(spacing: 6) {
        Button("Tất cả · \(Pet.allCases.count)") { family = nil }
          .buttonStyle(ControlStyle(active: family == nil))
        ForEach(Family.allCases, id: \.self) { f in
          Button(f.rawValue) { family = f }
            .buttonStyle(ControlStyle(active: family == f))
        }
      }
      ScrollView {
        LazyVGrid(
          columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 7), spacing: 10
        ) {
          ForEach(family?.pets ?? Pet.allCases, id: \.self) { pet in
            let active = model.pet == pet
            Button {
              model.choose(pet)
            } label: {
              VStack(spacing: 0) {
                if hovering == pet {
                  TimelineView(.animation(minimumInterval: 1 / 24)) { time in
                    Illustration(
                      pet: pet,
                      kind: .pose(
                        .walk, time.date.timeIntervalSinceReferenceDate / Move.walk.duration),
                      style: model.style(for: pet))
                  }.frame(height: 92)
                } else {
                  Illustration(
                    pet: pet, kind: .pose(pet.galleryPose, 0), style: model.style(for: pet)
                  ).frame(height: 92)
                }
                Text(pet.name).font(.system(size: 13, weight: .semibold, design: .rounded))
                  .lineLimit(1).minimumScaleFactor(0.78).padding(.horizontal, 5)
              }
              .frame(maxWidth: .infinity).padding(.bottom, 14)
              .background(
                active ? Color.yolk.opacity(0.25) : .white.opacity(hovering == pet ? 1 : 0.7),
                in: RoundedRectangle(cornerRadius: 18)
              )
              .overlay(
                RoundedRectangle(cornerRadius: 18).strokeBorder(
                  active ? Color.yolk : .clear, lineWidth: 2)
              )
              .overlay(alignment: .topTrailing) {
                if active { Image(systemName: "checkmark.circle.fill").padding(8) }
              }
              .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hovering = $0 ? pet : nil }
            .accessibilityLabel(pet.name)
          }
        }.padding(.bottom, 10)
      }
    }.padding(.horizontal, 28).padding(.vertical, 16).frame(maxHeight: .infinity)
  }
}
