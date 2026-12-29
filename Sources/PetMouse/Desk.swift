import SwiftUI
import UniformTypeIdentifiers

struct Desk: View {
  @ObservedObject var model: Companion
  @State private var ball = Yarn(position: .zero)
  @State private var dragging = false
  @State private var timer: Timer?
  @State private var fileSelected = false
  @State private var open = false
  @State private var fileOffset = CGSize.zero
  @GestureState private var translation = CGSize.zero
  @State private var noteOffset = CGSize.zero
  @GestureState private var noteTranslation = CGSize.zero

  var body: some View {
    GeometryReader { g in
      let bounds = CGRect(origin: .zero, size: g.size).insetBy(dx: 30, dy: 28)
      ZStack {
        Color.clear.contentShape(Rectangle()).onTapGesture { fileSelected = false }
        Illustration(pet: model.pet, kind: .yarn(ball.angle))
          .frame(width: 90, height: 90).contentShape(Circle().inset(by: 18))
          .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("desk"))
              .onChanged { value in
                model.draggingObject = true
                if !dragging {
                  timer?.invalidate()
                  dragging = true
                }
                ball.angle += (value.location.x - ball.position.x) / 18
                ball.position = value.location.clamped(to: bounds)
              }.onEnded { value in
                model.draggingObject = false
                dragging = false
                ball.speed = (value.predictedEndLocation - value.location) * 4
                if ball.speed.length < 80 { ball.speed = .init(x: -410, y: 230) }
                let start = ProcessInfo.processInfo.systemUptime
                var last = start
                let t = Timer(timeInterval: 1 / 60, repeats: true) { t in
                  let now = ProcessInfo.processInfo.systemUptime
                  ball.update(dt: min(now - last, 0.08), bounds: bounds)
                  last = now
                  if ball.speed == .zero { t.invalidate() }
                }
                timer = t
                RunLoop.main.add(t, forMode: .common)
              }
          )
          .position(ball.position)
          .help("Kéo rồi thả để ném cuộn len")
        file
          .offset(
            x: fileOffset.width + translation.width, y: fileOffset.height + translation.height
          )
          .position(x: g.size.width - 54, y: 56)
          .simultaneousGesture(
            DragGesture(minimumDistance: 5)
              .onChanged { _ in model.draggingObject = true }
              .updating($translation) { v, s, _ in s = v.translation }
              .onEnded { v in
                model.draggingObject = false
                fileOffset.width = min(
                  10, max(100 - g.size.width, fileOffset.width + v.translation.width))
                fileOffset.height = min(
                  g.size.height - 104, max(-8, fileOffset.height + v.translation.height))
              })
        if open { note(g.size) }
        if let volume = model.volume {
          PlaygroundVolume(model: model, value: volume)
            .position(x: 48, y: g.size.height / 2)
            .transition(.offset(x: -16, y: 0).combined(with: .opacity))
        }
      }
      .coordinateSpace(name: "desk")
      .animation(.easeOut(duration: 0.16), value: model.volume != nil)
      .onAppear { ball.position = .init(x: g.size.width * 0.54, y: g.size.height * 0.36) }
      .onChange(of: g.size) { _ in
        timer?.invalidate()
        ball.position = ball.position.clamped(to: bounds)
        fileOffset = .zero
        noteOffset = .zero
      }
      .onDisappear {
        model.endLoad()
        model.draggingObject = false
        timer?.invalidate()
      }
    }
  }

  private var file: some View {
    VStack(spacing: 4) {
      Image(nsImage: NSWorkspace.shared.icon(for: .plainText)).resizable()
        .frame(width: 48, height: 48).padding(3)
        .background(.black.opacity(fileSelected ? 0.12 : 0), in: RoundedRectangle(cornerRadius: 6))
      Text("2027.txt").font(.system(size: 12, weight: .medium))
        .foregroundStyle(fileSelected ? .white : Color.coffee)
        .padding(.horizontal, 4).padding(.vertical, 2)
        .background(fileSelected ? Color.blue : .clear, in: RoundedRectangle(cornerRadius: 4))
    }
    .onTapGesture(count: 2) { open = true }
    .onTapGesture { fileSelected = true }
    .contextMenu {
      Button("Mở") { open = true }
      Button("Đưa về vị trí ban đầu") { fileOffset = .zero }
    }
    .help("Nhấp đúp để mở hướng dẫn")
  }

  private func note(_ size: CGSize) -> some View {
    VStack(spacing: 0) {
      HStack(spacing: 7) {
        Button {
          open = false
        } label: {
          Circle().fill(.red).frame(width: 12, height: 12)
        }.buttonStyle(.plain)
        Circle().fill(.yellow).frame(width: 12, height: 12)
        Circle().fill(.green).frame(width: 12, height: 12)
        Spacer()
      }
      .overlay(Text("2027.txt").font(.caption.bold()))
      .padding(10).background(Color(white: 0.96))
      .gesture(
        DragGesture().onChanged { _ in model.draggingObject = true }
          .updating($noteTranslation) { v, s, _ in s = v.translation }
          .onEnded { v in
            model.draggingObject = false
            let x = max(0, (size.width - 362) / 2)
            let y = max(0, (size.height - 250) / 2)
            noteOffset.width = min(x, max(-x, noteOffset.width + v.translation.width))
            noteOffset.height = min(y, max(-y, noteOffset.height + v.translation.height))
          })
      Text(
        """
        PetMouse · Sân chơi

        Nhấp trái hoặc phải để vồ, nút giữa để chụp cả hai chân. Kéo cuộn len rồi thả để ném. Cuộn chuột để lăn tròn.

        Lắc nhẹ để xoay vui, lắc mạnh để ngã. Phím L bật/tắt tư thế chờ tải. Đổi âm lượng để nghe tiếng kêu. Để yên một lát, mình sẽ ngủ.
        """
      )
      .lineSpacing(3).padding(18).frame(maxWidth: .infinity, alignment: .leading)
    }
    .frame(width: 362).background(.white, in: RoundedRectangle(cornerRadius: 11))
    .clipShape(RoundedRectangle(cornerRadius: 11)).shadow(
      color: .black.opacity(0.17), radius: 18, y: 8
    )
    .offset(
      x: noteOffset.width + noteTranslation.width, y: noteOffset.height + noteTranslation.height)
  }
}
