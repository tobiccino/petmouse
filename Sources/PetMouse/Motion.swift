import AppKit

enum Move: Int, CaseIterable {
  case idle, walk, run, sit, load, lie, sleep, wake
  case left, right, both, dizzy, dance, drag, call, roll

  // Eleven gestures in the playground; all 16 animation states in the inspector.
  static let gestures: [Move] = [
    .walk, .left, .right, .both, .drag, .load, .roll, .call, .dance, .dizzy, .sleep,
  ]
  var gestureTitle: String {
    switch self {
    case .walk: return "Di chuyển"
    case .left: return "Nhấp trái"
    case .right: return "Nhấp phải"
    case .both: return "Nút giữa"
    case .load: return "Tải · L"
    case .call: return "Âm lượng"
    case .roll: return "Cuộn"
    case .sleep: return "Nghỉ"
    default: return name(.cat)
    }
  }
  var gesture: Move {
    switch self {
    case .idle, .run, .wake: return .walk
    case .sit, .lie: return .sleep
    default: return self
    }
  }
  var isStrike: Bool { self == .left || self == .right || self == .both }
  var seated: Bool { self == .sit || self == .load }
  var walking: Bool { self == .walk || self == .run }

  func name(_ pet: Pet) -> String {
    switch self {
    case .idle: return "Đứng yên"
    case .walk: return "Đi bộ"
    case .run: return "Chạy"
    case .sit: return "Ngồi"
    case .load: return "Đang tải"
    case .lie: return "Nằm xuống"
    case .sleep: return "Ngủ"
    case .wake: return "Thức dậy"
    case .left: return "Vồ trái"
    case .right: return "Vồ phải"
    case .both: return "Hai chân"
    case .dizzy: return "Lắc mạnh"
    case .dance: return "Lắc nhẹ"
    case .drag: return "Kéo vật"
    case .call: return pet.callName
    case .roll: return "Lăn tròn"
    }
  }

  var duration: CGFloat {
    switch self {
    case .idle, .sit, .sleep: return 2.4
    case .walk: return 0.46
    case .run: return 0.24
    case .load: return 0.85
    case .lie: return 0.56
    case .wake: return 0.32
    case .left, .right: return 0.37
    case .both: return 0.45
    case .drag: return 0.68
    case .roll: return 0.44
    case .call: return 1.1
    case .dance: return 1.4
    case .dizzy: return 2.4
    }
  }
}

extension CGPoint {
  static func + (a: Self, b: Self) -> Self { .init(x: a.x + b.x, y: a.y + b.y) }
  static func - (a: Self, b: Self) -> Self { .init(x: a.x - b.x, y: a.y - b.y) }
  static func * (a: Self, b: CGFloat) -> Self { .init(x: a.x * b, y: a.y * b) }
  var length: CGFloat { hypot(x, y) }
  func clamped(to rect: CGRect) -> Self {
    .init(x: min(max(x, rect.minX), rect.maxX), y: min(max(y, rect.minY), rect.maxY))
  }
}

// Measure whole strokes, not individual mouse samples. The same short shake
// should not become a hard shake on a high-polling-rate mouse.
private struct ShakeDetector {
  private var stroke = CGPoint.zero
  private var quiet: CGFloat = 0
  private var time: CGFloat = 0
  private var turns = 0
  private var distance: CGFloat = 0

  mutating func sample(_ delta: CGPoint, dt: CGFloat) -> Move? {
    quiet = delta.length < 1 ? quiet + dt : 0
    time += dt
    if quiet > 0.2 || time > 0.95 { self = ShakeDetector() }
    guard delta.length >= 1 else { return nil }
    let reversing = stroke.x * delta.x + stroke.y * delta.y < -0.65 * stroke.length * delta.length
    if reversing && stroke.length >= 14 {
      distance += stroke.length
      turns += 1
      stroke = .zero
    }
    stroke = stroke + delta
    guard turns >= 4 else { return nil }
    let hard = distance >= 330 || (distance > 180 && distance / max(time, 0.01) > 1000)
    self = ShakeDetector()
    return hard ? .dizzy : .dance
  }
}

// One wheel tick is a somersault. During a long scroll only the first and
// last turns open up; the pet keeps its paws tucked between turns.
struct RollPose {
  let angle: CGFloat
  let tuck: CGFloat
  let back: CGFloat

  init(phase: CGFloat, reverse: Bool = false, ramp: CGFloat? = nil) {
    let u = phase - floor(phase)
    let travel = u - 0.5 * sin(2 * .pi * u) / (2 * .pi)
    angle = (reverse ? 1 : -1) * 2 * .pi * travel
    let amount = min(1, max(0, (ramp ?? min(u, 1 - u)) / 0.32))
    tuck = amount * amount * (3 - 2 * amount)
    // Seen from above: the forehead goes behind the shoulders sooner
    // on a forward roll, and the ears lead when coming back up.
    back = min(1, (1 - cos(angle)) * 0.5 * (1 - 0.66 * sin(angle)))
  }
}

struct Motion {
  private(set) var position = CGPoint.zero
  private(set) var move = Move.idle
  private(set) var elapsed: CGFloat = 0
  private(set) var look = CGPoint.zero
  private(set) var moving = false
  private var target = CGPoint.zero
  private var buttons = 0
  private var still: CGFloat = 0
  private var rollUntil: CGFloat = 0
  private var rollRamp: CGFloat = 0
  private var reverseRoll = false
  var rollPose: RollPose? {
    guard move == .roll else { return nil }
    return RollPose(phase: phase, reverse: reverseRoll, ramp: rollRamp / Move.roll.duration)
  }
  private var speed: CGFloat = 0
  private var previousStep: CGFloat = 0
  private var heading = CGPoint.zero
  private var recentTravel = CGPoint.zero
  private var walkSpeed: CGFloat = 0
  private var standingAfterWalk = false
  private(set) var stepAmount: CGFloat = 1
  // Keep the same body and planted paws through a short pause. The idle
  // timer still advances normally, including the transition to sitting.
  var displayMove: Move { standingAfterWalk && move == .idle ? .walk : move }
  private var runRemaining: CGFloat = 0
  private var stridePhase: CGFloat = 0
  var travelDirection: CGPoint {
    guard displayMove.walking else { return look }
    if previewing || heading.length < 0.1 { return .init(x: -1, y: 0) }
    return heading
  }
  private var shake = ShakeDetector()
  private var previewing = false
  var phase: CGFloat { displayMove.walking ? stridePhase : elapsed / move.duration }

  mutating func reset(at p: CGPoint, buttons: Int = 0) {
    self = Motion()
    position = p
    target = p
    self.buttons = buttons
  }

  mutating func play(_ next: Move, preview: Bool = false) {
    standingAfterWalk = false
    stepAmount = 1
    if next != move || next != .roll || preview || previewing { elapsed = 0 }
    if !next.walking { runRemaining = 0 }
    if next.walking && !move.walking { stridePhase = 0 }
    if next == .roll {
      if elapsed == 0 {
        reverseRoll = false
        rollRamp = 0
      }
      rollUntil = ceil(elapsed / next.duration + 0.30) * next.duration
    }
    move = next
    previewing = preview
    shake = ShakeDetector()
    still = preview && next == .sleep ? 3.6 : 0
  }

  mutating func scroll(dx: CGFloat, dy: CGFloat) {
    let delta = abs(dy) >= abs(dx) ? dy : dx
    guard abs(delta) > 0.1 else { return }
    let reverse = delta > 0
    if move == .roll && !previewing && reverse != reverseRoll {
      // Traverse the current pose backwards instead of snapping to frame zero.
      elapsed = max(0, rollUntil - elapsed)
    }
    play(.roll)
    reverseRoll = reverse
  }

  private mutating func transition(_ next: Move) {
    if move != next {
      if next.walking && !displayMove.walking { stridePhase = 0 }
      standingAfterWalk = next == .idle && move.walking
      if standingAfterWalk { stepAmount = 0 }
      move = next
      elapsed = 0
    }
  }

  private mutating func steer(delta: CGPoint, dt: CGFloat) {
    // Quantized diagonal travel often arrives as alternating one-point
    // horizontal and vertical events. Steer by their resultant, not each one.
    recentTravel = recentTravel * exp(-dt / 0.085) + delta
    if runRemaining > 0 {
      guard delta.length > 0 else { return }
      let unit = delta * (1 / delta.length)
      let turn = heading.x * unit.x + heading.y * unit.y
      heading = turn <= 0 ? unit : heading + (unit - heading) * (1 - exp(-dt * 24))
      heading = heading * (1 / max(0.001, heading.length))
      return
    }
    guard recentTravel.length > 0.4 else { return }
    let desired = recentTravel * (1 / recentTravel.length)
    if heading.length < 0.1 || !displayMove.walking {
      heading = desired
      return
    }
    let dot = heading.x * desired.x + heading.y * desired.y
    let cross = heading.x * desired.y - heading.y * desired.x
    let arc = atan2(cross, dot)
    let limit = dt * 11
    let rotation = min(limit, max(-limit, arc * (1 - exp(-dt * 16))))
    let angle = atan2(heading.y, heading.x) + rotation
    heading = CGPoint(x: cos(angle), y: sin(angle))
  }

  /// Allow a moving target to carry the pet with it. A single jump still
  /// gets a bounded chase; two consecutive samples establish a sweep.
  private func runStep(gap: CGFloat, travel: CGFloat, dt: CGFloat, size: CGFloat) -> CGFloat {
    let chase = max(2300, size * 23) * dt
    let carry = min(travel, previousStep * 2)
    if carry == 0 {
      return min(chase, gap * (1 - exp(-dt * 20)))
    }
    // At constant velocity this filter trails by 26 ms regardless of FPS.
    // Bound the extra distance beyond the pet's normal hotspot offset.
    let follow = gap * dt / (dt + 0.026)
    return min(chase + 2 * carry, max(follow, gap - 55))
  }

  private mutating func react(
    delta: CGPoint, dt: CGFloat, pressed: Int, down: Int, dragging: Bool, disabled: Set<Int>
  ) {
    // A click interrupts any animation. Repeating it repeats that paw, not both.
    if dragging && down & 1 != 0 && !disabled.contains(Move.drag.rawValue) {
      if move != .drag || previewing { play(.drag) }
      return
    }
    if pressed != 0 {
      let strike: Move = pressed & 4 != 0 ? .both : (pressed & 1 != 0 ? .left : .right)
      if !disabled.contains(strike.rawValue) {
        play(strike)
        return
      }
    }
    if move == .load { return }
    if previewing {
      let duration = move == .run ? 3 * move.duration : move.duration
      if elapsed < duration && !((move == .sleep || move.walking) && delta.length > 0) { return }
      previewing = false
    }
    if move.isStrike && phase < 1 { return }
    if move == .roll && elapsed < rollUntil { return }
    if (move == .call || move == .dance || move == .dizzy) && phase < 1 { return }
    if move == .wake && phase < 1 && runRemaining == 0 { return }
    if down == 0, let reaction = shake.sample(delta, dt: dt), !disabled.contains(reaction.rawValue)
    {
      play(reaction)
      return
    }
    if still == 0 && (move == .sleep || move == .lie) && runRemaining == 0 {
      play(.wake)
    } else if still >= 3.6 {
      transition(.sleep)
    } else if still >= 3.6 - Move.lie.duration {
      transition(.lie)
    } else if still >= 1.2 {
      transition(.sit)
    } else if disabled.contains(Move.walk.rawValue) {
      transition(.idle)
      standingAfterWalk = false
    } else if runRemaining > 0 {
      transition(.run)
    } else if delta.length > 0 || (move == .walk && still < 0.36)
      || (moving && move == .run && still < 0.4)
    {
      transition(.walk)
    } else {
      transition(.idle)
    }
  }

  mutating func update(
    dt: CGFloat, pointer: CGPoint, buttons down: Int, bounds: CGRect, size: CGFloat,
    pet: Pet = .cat, press: Int = 0, dragging: Bool = false, vocalizing: Bool = false,
    disabled: Set<Int> = []
  ) {
    let delta = pointer - target
    target = pointer
    elapsed += dt
    if move == .roll {
      rollRamp = min(rollRamp + dt, max(0, rollUntil - elapsed))
    }
    speed += (delta.length / max(dt, 0.001) - speed) * (1 - exp(-dt * 17))
    still = delta.length > 0 || down != 0 ? 0 : still + dt
    // Let the feet settle normally during a call, but don't sit or fall asleep.
    if vocalizing || disabled.contains(Move.sleep.rawValue) { still = min(0.4, still) }
    // Follow the path of motion, not the diagonal from the pet to its hotspot.
    // Keep a fast flick visible for at least one complete gallop.
    runRemaining = max(0, runRemaining - dt)
    if delta.length > 0 {
      if speed > (move == .run ? 185 : 260) || delta.length > size * 0.5 {
        runRemaining = Move.run.duration
      }
    }
    steer(delta: delta, dt: dt)
    walkSpeed += (min(speed, 220) - walkSpeed) * (1 - exp(-dt * 10))
    let pressed = press != 0 ? press : down & ~buttons
    buttons = down
    react(
      delta: delta, dt: dt, pressed: pressed, down: down, dragging: dragging, disabled: disabled)

    let side: CGFloat = pointer.x < bounds.midX ? 1 : -1
    let vertical: CGFloat = pointer.y < bounds.minY + size ? 1 : -1
    let offset: CGFloat = move == .drag ? 0.17 : (pet.slender ? 0.25 : 0.43)
    let rise: CGFloat = move == .drag ? 0.28 : (pet.slender ? 0.41 : offset)
    var goal = pointer + CGPoint(x: side * size * offset, y: vertical * size * rise)
    // Retain the current side of the pointer until it approaches an edge.
    if displayMove == .walk && heading.length > 0.1 {
      // Blend around the pointer near an edge instead of jumping from one
      // side to the other when a single pixel crosses a threshold.
      let clearance = min(pointer.x - bounds.minX, bounds.maxX - pointer.x)
      let edge = min(1, max(0, 1.35 - clearance / size))
      let top = min(1, max(0, 1.5 - (pointer.y - bounds.minY) / size))
      goal.x = pointer.x + (side * edge - heading.x * (1 - edge)) * size * offset
      goal.y = pointer.y + (2 * top - 1) * size * rise
    } else if move == .run && heading.length > 0.1
      && abs(pointer.x - bounds.midX) < bounds.width * 0.44
    {
      goal.x = pointer.x - heading.x * size * 0.35
    } else if abs(pointer.x - bounds.midX) < bounds.width * 0.39 {
      goal.x = pointer.x + (position.x < pointer.x ? -1 : 1) * size * offset
    }
    var safeArea = bounds.insetBy(dx: size * 0.49, dy: size * 0.49)
    if vocalizing {
      safeArea.origin.y += size * 0.36
      safeArea.size.height -= size * 0.36
    }
    let gap = goal.clamped(to: safeArea) - position
    // Bound catch-up speed so a long sweep is a chase, not a teleport.
    let chasing = move.walking && gap.length > size * 0.85 && speed > 130
    if chasing && !previewing {
      runRemaining = max(runRemaining, 0.14)
      transition(.run)
    }
    if move.walking {
      let pace = min(1, walkSpeed / 180)
      let cadence = move == .run ? min(1.24, 1 + speed / 7200) : 0.78 + 0.62 * pace
      if move == .walk && !previewing {
        let fade = min(1, max(0, (still - 0.16) / 0.20))
        let effort = (0.55 + 0.45 * pace) * (1 - fade * fade * (3 - 2 * fade))
        stepAmount += (effort - stepAmount) * (1 - exp(-dt * 28))
      } else {
        stepAmount = 1
      }
      stridePhase = (stridePhase + dt * cadence / move.duration).truncatingRemainder(dividingBy: 1)
    }
    moving = gap.length > 3
    if move == .run && gap.length > 0 {
      let step = runStep(gap: gap.length, travel: delta.length, dt: dt, size: size)
      position = position + gap * (step / gap.length)
    } else {
      let response: CGFloat = move == .drag ? 55 : (move.isStrike ? 31 : 13)
      position = position + gap * (1 - exp(-dt * response))
    }
    // A trackpad can report less often than the render loop.
    if delta.length > 0 {
      previousStep = delta.length
    } else if still >= 0.05 || down != 0 {
      previousStep = 0
    }
    let gaze = pointer - position
    look = look + (gaze * (1 / max(8, gaze.length)) - look) * (1 - exp(-dt * 20))
  }
}

struct Yarn {
  var position: CGPoint
  var speed = CGPoint.zero
  var angle: CGFloat = 0

  mutating func update(dt: CGFloat, bounds: CGRect) {
    let next = position + speed * dt
    position = next.clamped(to: bounds)
    if position.x != next.x { speed.x *= -0.68 }
    if position.y != next.y { speed.y *= -0.68 }
    angle += speed.x * dt / 17
    speed = speed * exp(-3.2 * dt)
    if speed.length < 2 { speed = .zero }
  }
}
