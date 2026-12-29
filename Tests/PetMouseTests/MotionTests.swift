import AppKit
import XCTest

@testable import PetMouse

final class MotionTests: XCTestCase {
  let box = CGRect(x: -900, y: -200, width: 900, height: 600)
  let p = CGPoint(x: -450, y: 100)
  var m = Motion()
  override func setUp() { m.reset(at: p) }

  func step(_ seconds: CGFloat, _ buttons: Int = 0, dx: CGFloat = 0) {
    m.update(
      dt: seconds, pointer: p + CGPoint(x: dx, y: 0), buttons: buttons, bounds: box, size: 80)
  }

  func testIdleAndWake() {
    step(0.9)
    XCTAssertEqual(m.move, .idle)
    step(0.4)
    XCTAssertEqual(m.move, .sit)
    step(1.9)
    XCTAssertEqual(m.move, .lie)
    step(0.6)
    XCTAssertEqual(m.move, .sleep)
    step(0.02, dx: 3)
    XCTAssertEqual(m.move, .wake)
    step(0.34, dx: 8)
    XCTAssertEqual(m.move, .walk)
  }

  func testClicksAndDrag() {
    step(0.02, 1)
    XCTAssertEqual(m.move, .left)
    step(0.02)
    step(0.1, 1)
    XCTAssertEqual(m.move, .left)
    step(0.05, 1, dx: 30)
    XCTAssertEqual(m.move, .left)
    step(0.4, 1, dx: 65)
    XCTAssertTrue(m.move.walking)
    step(0.5)
    step(0.05, 2)
    XCTAssertEqual(m.move, .right)
  }

  func testShakeAndRecovery() {
    for i in 0..<6 { step(0.04, dx: i % 2 == 0 ? 45 : -45) }
    XCTAssertEqual(m.move, .dizzy)
    step(2.5)
    XCTAssertNotEqual(m.move, .dizzy)
  }

  func testEdgesAndBall() {
    step(1, dx: 600)
    XCTAssertTrue(box.contains(m.position))
    var ball = Yarn(position: p, speed: .init(x: 5000, y: 0))
    ball.update(dt: 0.1, bounds: box)
    XCTAssertLessThan(ball.speed.x, 0)
    XCTAssertEqual(ball.position.x, box.maxX)
  }

  func testScrollAndRelease() {
    for _ in 0..<20 {
      m.play(.roll)
      step(0.05)
    }
    XCTAssertEqual(m.move, .roll)
    XCTAssertGreaterThan(m.phase, 1)
    step(0.6)
    XCTAssertEqual(m.move, .idle)
  }

  func testScrollDirectionAndReversal() throws {
    m.scroll(dx: 0, dy: -8)
    step(0.08)
    let before = try XCTUnwrap(m.rollPose)
    XCTAssertLessThan(before.angle, 0)
    m.scroll(dx: 0, dy: 8)
    let after = try XCTUnwrap(m.rollPose)
    XCTAssertEqual(sin(after.angle), sin(before.angle), accuracy: 0.00001)
    XCTAssertEqual(cos(after.angle), cos(before.angle), accuracy: 0.00001)
    XCTAssertEqual(after.tuck, before.tuck, accuracy: 0.00001)
    step(0.02)
    XCTAssertGreaterThan(try XCTUnwrap(m.rollPose).angle, after.angle)
    step(0.02, 1)
    XCTAssertNil(m.rollPose)
    XCTAssertEqual(m.move, .left)
    m.scroll(dx: 10, dy: -1)
    step(0.08)
    XCTAssertGreaterThan(try XCTUnwrap(m.rollPose).angle, 0)
  }

  func testContinuousScrollStaysTuckedAcrossTurns() throws {
    m.scroll(dx: 0, dy: -1)
    for _ in 0..<8 {
      step(0.055)
      m.scroll(dx: 0, dy: -1)
    }
    XCTAssertEqual(try XCTUnwrap(m.rollPose).tuck, 1, accuracy: 0.001)
    step(0.4)
    XCTAssertLessThan(try XCTUnwrap(m.rollPose).tuck, 0.3)
    step(0.05)
    XCTAssertNil(m.rollPose)
  }

  func testRollShowsRealPetSilhouettes() throws {
    for pet in Pet.allCases {
      var frames = Set<Data>()
      for i in 0..<12 {
        let image = render(width: 128, height: 128) { c in
          Art(c: c, pet: pet).draw(
            at: .init(x: 64, y: 64), size: 100, move: .roll, phase: CGFloat(i) / 12)
        }
        let bytes = try XCTUnwrap(image.bitmapData)
        frames.insert(Data(bytes: bytes, count: image.bytesPerRow * 128))
        if pet == .cat && i == 0 {
          // At the beginning the tail is up and the space above the back is clear.
          XCTAssertGreaterThan(try XCTUnwrap(image.colorAt(x: 93, y: 23)).alphaComponent, 0.5)
          for x in 77...79 {
            for y in 44...45 {
              XCTAssertLessThan(try XCTUnwrap(image.colorAt(x: x, y: y)).alphaComponent, 0.1)
            }
          }
        }
      }
      XCTAssertEqual(frames.count, 12, pet.name)
    }
  }

  func testAlternatingClicks() {
    step(0.04, 1)
    step(0.04, 0)
    step(0.04, 2)
    XCTAssertEqual(m.move, .right)
  }

  func testBetweenFrameClicksOverridePreviewAndMomentum() {
    m.play(.sleep, preview: true)
    m.update(dt: 0.016, pointer: p, buttons: 0, bounds: box, size: 100, press: 1)
    XCTAssertEqual(m.move, .left)
    step(0.3)
    XCTAssertEqual(m.move, .left)
    m.update(dt: 0.016, pointer: p, buttons: 0, bounds: box, size: 100, press: 1)
    XCTAssertEqual(m.move, .left)
    m.play(.roll)
    m.update(dt: 0.016, pointer: p, buttons: 0, bounds: box, size: 100, press: 2)
    XCTAssertEqual(m.move, .right)
  }

  func testSlowShakeAndDragRelease() {
    for _ in 0..<4 {
      for x in [4, 8, 12, 16, 12, 8, 4, 0] { step(0.016, dx: CGFloat(x)) }
    }
    XCTAssertEqual(m.move, .dance)
    step(0.016, 1)
    m.update(
      dt: 0.02, pointer: p + CGPoint(x: 18, y: 0), buttons: 1, bounds: box, size: 80, dragging: true
    )
    XCTAssertEqual(m.move, .drag)
    step(0.02, dx: 18)
    XCTAssertNotEqual(m.move, .drag)
  }

  func testMouseButtonsAndTimingForEveryPet() {
    for pet in Pet.allCases {
      for (button, action, seconds) in [(1, Move.left, 0.37), (2, .right, 0.37), (4, .both, 0.45)] {
        m.reset(at: p)
        for _ in 0..<2 {
          m.update(dt: 0.016, pointer: p, buttons: button, bounds: box, size: 100, pet: pet)
          XCTAssertEqual(m.move, action, pet.name)
          m.update(dt: 0.08, pointer: p, buttons: 0, bounds: box, size: 100, pet: pet)
        }
        m.update(dt: seconds - 0.09, pointer: p, buttons: 0, bounds: box, size: 100, pet: pet)
        XCTAssertEqual(m.move, action)
        m.update(dt: 0.02, pointer: p, buttons: 0, bounds: box, size: 100, pet: pet)
        XCTAssertFalse(m.move.isStrike)
      }
    }
    XCTAssertEqual(Move.roll.duration, 0.44)
  }

  func testRunWalkAndLoading() {
    step(0.016, dx: 2)
    XCTAssertEqual(m.move, .walk)
    step(0.016, dx: 85)
    XCTAssertEqual(m.move, .run)
    m.play(.load)
    step(5)
    XCTAssertEqual(m.move, .load)
    step(0.01, 4)
    XCTAssertEqual(m.move, .both)
  }

  func testFlickFromSleepCompletesStrideAndCatchesUp() {
    for fps in [30, 60, 120, 200] {
      m.reset(at: p)
      step(4)
      XCTAssertEqual(m.move, .sleep)
      let interval = 1 / CGFloat(fps)
      step(interval, dx: 340)
      XCTAssertEqual(m.move, .run)
      XCTAssertLessThan(m.position.x, p.x + 150)
      var frames = 1
      for _ in 0..<fps {
        step(interval, dx: 340)
        if m.move == .run { frames += 1 }
      }
      XCTAssertGreaterThanOrEqual(CGFloat(frames) * interval, Move.run.duration)
      XCTAssertEqual(m.move, .idle)
      XCTAssertEqual(m.position.x, p.x + 320, accuracy: 1)
    }
  }

  func testFastSweepDoesNotBuildUpLag() {
    // Reproduce the 840-point playground sweeps, in both directions.
    let bounds = CGRect(x: 0, y: 0, width: 1240, height: 780)
    for fps in [30, 60, 120, 200] {
      for pet in Pet.allCases {
        for size: CGFloat in [44, 100, 144] {
          for seconds: CGFloat in [0.12, 0.25, 0.45] {
            var pointer = CGPoint(x: 180, y: 350)
            m.reset(at: pointer)
            let count = Int((seconds * CGFloat(fps)).rounded())
            let dt = 1 / CGFloat(fps)
            for sign: CGFloat in [1, -1] {
              for i in 1...count {
                pointer.x += sign * 840 / CGFloat(count)
                m.update(dt: dt, pointer: pointer, buttons: 0, bounds: bounds, size: size, pet: pet)
                if i >= 3 {
                  XCTAssertLessThanOrEqual(
                    abs(pointer.x - m.position.x), 0.35 * size + 55.01, pet.name)
                }
              }
              XCTAssertEqual(m.move, .run)
              XCTAssertGreaterThan((pointer.x - m.position.x) * sign, 0)
            }
          }
        }
      }
    }
  }

  func testFastSweepWithSparseMouseReports() {
    let bounds = CGRect(x: 0, y: 0, width: 3440, height: 1440)
    var pointer = CGPoint(x: 140, y: 550)
    m.reset(at: pointer)
    for i in 1...64 {
      if i % 4 == 0 { pointer.x += 180 }
      m.update(dt: 0.005, pointer: pointer, buttons: 0, bounds: bounds, size: 100)
      if i >= 12 { XCTAssertLessThanOrEqual(pointer.x - m.position.x, 90.01) }
    }
    for _ in 0..<110 {
      m.update(dt: 0.005, pointer: pointer, buttons: 0, bounds: bounds, size: 100)
      XCTAssertLessThan(m.position.x, pointer.x)
    }
    XCTAssertEqual(m.move, .idle)
  }

  func testWalkAndRunUseTravelDirectionAndContinuousPhase() {
    for pet in Pet.allCases {
      m.reset(at: p)
      for i in 1...24 {
        m.update(
          dt: 1 / 60, pointer: p + CGPoint(x: i * 2, y: 0), buttons: 0, bounds: box, size: 100,
          pet: pet)
      }
      XCTAssertEqual(m.move, .walk, pet.name)
      for i in 1...16 {
        let previousPhase = m.phase
        m.update(
          dt: 1 / 60, pointer: p + CGPoint(x: 48 + i * 8, y: 0), buttons: 0, bounds: box, size: 100,
          pet: pet)
        // The gait cycle can wrap through zero on the walk-to-run frame.
        let advance = (1 + m.phase - previousPhase).truncatingRemainder(dividingBy: 1)
        XCTAssertTrue((0.02...0.09).contains(advance), pet.name)
      }
      XCTAssertEqual(m.move, .run, pet.name)
      XCTAssertEqual(m.travelDirection.x, 1, accuracy: 0.001)
      XCTAssertEqual(m.travelDirection.y, 0, accuracy: 0.001)
      m.update(
        dt: 1 / 60, pointer: p + CGPoint(x: 160, y: 0), buttons: 0, bounds: box, size: 100, pet: pet
      )
      XCTAssertEqual(m.travelDirection.x, -1, accuracy: 0.001)
      step(0.01, 1, dx: 160)
      XCTAssertEqual(m.move, .left)
    }
  }

  func testSparseOnePointWalkDoesNotRestart() {
    for fps in [30, 60, 120, 200] {
      for pet in Pet.allCases {
        var point = p
        m.reset(at: point)
        let spacing = Int((0.115 * Double(fps)).rounded())
        for frame in 0..<(fps * 2) {
          if frame % spacing == 0 { point.x -= 1 }
          let previous = m.phase
          m.update(
            dt: 1 / CGFloat(fps), pointer: point, buttons: 0, bounds: box, size: 100, pet: pet)
          XCTAssertEqual(m.move, .walk, pet.name)
          let advance = (1 + m.phase - previous).truncatingRemainder(dividingBy: 1)
          XCTAssertTrue((1.5...2.3).contains(advance * CGFloat(fps)), pet.name)
        }
      }
    }
  }

  func testStaircaseMotionStaysOnCourse() {
    var point = p
    for frame in 0..<480 {
      if frame % 3 == 0 {
        if frame % 15 == 0 { point.y += 1 } else { point.x -= 1 }
      }
      let prev = m
      m.update(dt: 0.005, pointer: point, buttons: 0, bounds: box, size: 100)
      if frame > 100 {
        XCTAssertLessThan((m.travelDirection - prev.travelDirection).length, 0.06)
        XCTAssertLessThan((m.position - prev.position).length, 0.5)
        XCTAssertEqual(m.move, .walk)
      }
    }
  }

  func testFeetSettleBeforeSitting() {
    step(0.016, dx: 1)
    for _ in 0..<30 { step(1 / 60, dx: 1) }
    XCTAssertEqual(m.move, .idle)
    XCTAssertEqual(m.displayMove, .walk)
    XCTAssertEqual(m.stepAmount, 0)
    let phase = m.phase
    step(0.1, dx: 1)
    XCTAssertEqual(m.phase, phase)
    step(0.02, dx: 2)
    XCTAssertEqual(m.move, .walk)
    XCTAssertGreaterThan(m.stepAmount, 0)
    step(1.21, dx: 2)
    XCTAssertEqual(m.displayMove, .sit)
  }

  func testSlowWalkAcrossEdgeThresholds() {
    let bounds = CGRect(x: 0, y: 0, width: 3440, height: 1440)
    var point = CGPoint(x: 50, y: 45)
    m.reset(at: point)
    for frame in 0..<620 {
      let previous = m.position
      if frame % 3 == 0 { point = point + CGPoint(x: 1, y: 0.5) }
      m.update(dt: 0.005, pointer: point, buttons: 0, bounds: bounds, size: 100)
      if frame > 110 {
        XCTAssertLessThan((m.position - previous).length, 0.75)
        XCTAssertEqual(m.move, .walk)
      }
    }
  }

  func testGallopExtendsAndGathersFourPaws() {
    let stretched = Gait(running: true, time: .pi / 2, heading: CGPoint(x: 1, y: 0))
    let tucked = Gait(running: true, time: 3 * .pi / 2, heading: CGPoint(x: 1, y: 0))
    for near in [false, true] {
      let fore = stretched.leg(front: true, near: near)
      let hind = stretched.leg(front: false, near: near)
      XCTAssertGreaterThan(hind.paw.x - fore.paw.x, 75)
      let reach =
        tucked.leg(front: false, near: near).paw.x - tucked.leg(front: true, near: near).paw.x
      XCTAssertLessThan(abs(reach), 20)
    }
  }

  func testReferenceShakeTracks() {
    for (amplitude, action) in [(25, Move.dance), (135, .dizzy)] {
      m.reset(at: p)
      for i in 0..<7 {
        for j in 1...6 {
          let direction: CGFloat = i % 2 == 0 ? 1 : -1
          step(0.016, dx: CGFloat(amplitude) * direction * (CGFloat(j) / 3 - 1))
        }
      }
      XCTAssertEqual(m.move, action)
    }
  }

  func testAllPosesRenderAndPawsDiffer() throws {
    XCTAssertEqual(Move.allCases.count, 16)
    XCTAssertEqual(Move.gestures.count, 11)
    for pet in Pet.allCases {
      var paws = Set<Data>()
      for action in Move.allCases {
        let image = render(width: 128, height: 128) { c in
          Art(c: c, pet: pet).draw(
            at: CGPoint(x: 64, y: 64), size: 100, move: action, phase: action.pose)
        }
        let bytes = try XCTUnwrap(image.bitmapData)
        let data = Data(bytes: bytes, count: image.bytesPerRow * image.pixelsHigh)
        XCTAssertTrue(data.contains(where: { $0 != 0 }), "\(pet.name) \(action)")
        if action.isStrike { paws.insert(data) }
      }
      XCTAssertEqual(paws.count, 3, pet.name)
    }
  }

  func testMeowPetsHaveDistinctCallsAndCorrectGroups() {
    let pets = Pet.meowPets
    XCTAssertEqual(pets.map(\.family), [.dogs, .dogs, .wild, .wild, .small, .small])
    let calls = pets.map { Voices.wave($0).dropFirst(44) }
    XCTAssertEqual(Set(calls).count, pets.count)
    XCTAssertTrue(calls.allSatisfy { $0.contains(where: { $0 != 0 }) })
  }

  func testVoices() {
    for pet in Pet.allCases {
      let wav = Voices.wave(pet)
      XCTAssertEqual(Array(wav.prefix(4)), Array("RIFF".utf8))
      XCTAssertEqual(wav.count, 44 + 22050 * 2 / 5 * 2)
    }
  }

  func testPetLibrary() {
    XCTAssertEqual(Pet.allCases.count, 33)
    XCTAssertEqual(Family.allCases.flatMap(\.pets), Pet.allCases)
    XCTAssertEqual(Pet.meowPets.map(\.rawValue), Array(27...32))
    XCTAssertEqual(Set(Pet.allCases.map(\.rawValue)), Set(0...32))
    XCTAssertEqual(Pet(rawValue: 0), .sheep)
    XCTAssertEqual(Pet(rawValue: 1), .tiger)
    XCTAssertEqual(Pet.cat.family, .cats)
    XCTAssertEqual(Pet.cat.profile.coat, 0)
    XCTAssertEqual(Set(Pet.allCases.map(\.name)).count, 33)
    for pet in Pet.allCases {
      for action in Move.allCases { XCTAssertFalse(action.name(pet).isEmpty) }
    }
  }

  func testCatHotspot() {
    for _ in 0..<90 {
      m.update(dt: 1 / 60, pointer: p, buttons: 0, bounds: box, size: 100, pet: .cat)
    }
    XCTAssertEqual(m.position.x - p.x, 25, accuracy: 0.1)
    XCTAssertEqual(p.y - m.position.y, 41, accuracy: 0.1)
  }
}
