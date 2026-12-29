import AppKit
import XCTest

@testable import PetMouse

final class VolumeTests: XCTestCase {
  func testPreviewReturnsToPreviousLevel() {
    var v = VolumeFeedback()
    v.preview(at: 10)
    XCTAssertEqual(v.level, 0.7, accuracy: 0.001)
    XCTAssertFalse(v.tick(10.54))
    XCTAssertTrue(v.tick(10.56))
    XCTAssertEqual(v.level, 0.5)
    XCTAssertNotNil(v.reaction(at: 11))
    XCTAssertNil(v.reaction(at: 11.11))
    XCTAssertTrue(v.visible(at: 12))
    XCTAssertFalse(v.visible(at: 12.07))
    v.setDemo(0.94, at: 14, dragging: false)
    v.preview(at: 15)
    XCTAssertEqual(v.level, 0.74, accuracy: 0.001)
    XCTAssertTrue(v.tick(15.56))
    XCTAssertEqual(v.level, 0.94)
  }
  func testDragCancelsPreviewAndPersists() {
    var v = VolumeFeedback()
    v.preview(at: 1)
    v.setDemo(1.4, at: 1.2, dragging: true)
    XCTAssertFalse(v.tick(1.6))
    XCTAssertEqual(v.level, 1)
    XCTAssertTrue(v.visible(at: 5))
    v.release(at: 5)
    XCTAssertTrue(v.visible(at: 6.49))
    XCTAssertFalse(v.visible(at: 6.51))
    v.preview(at: 7)
    XCTAssertEqual(v.level, 0.8)
    v.dismiss()
    XCTAssertNil(v.reaction(at: 7.01))
    XCTAssertFalse(v.tick(8))
    XCTAssertFalse(v.visible(at: 8))
  }
  func testRepeatedSystemEventsAndMute() throws {
    var v = VolumeFeedback()
    v.preview(at: 0)
    v.system(0, at: 0.1, desktop: true)
    XCTAssertTrue(v.onDesktop)
    let quiet = try XCTUnwrap(v.reaction(at: 0.2))
    XCTAssertEqual(quiet.level, 0)
    for i in 1...10 { v.system(Float(i) / 10, at: 0.1 + Double(i) / 10, desktop: true) }
    let loud = try XCTUnwrap(v.reaction(at: 1.11))
    XCTAssertGreaterThan(loud.elapsed, 1)
    XCTAssertGreaterThan(loud.bubbleScale, quiet.bubbleScale)
    XCTAssertFalse(v.tick(1.3))
    XCTAssertEqual(v.demoLevel, 0.5)
    XCTAssertNil(v.reaction(at: 2.21))
  }
  func testCallDoesNotKeepFeetWalking() {
    var m = Motion()
    m.reset(at: CGPoint(x: 300, y: 300))
    for i in 1...120 {
      m.update(
        dt: 1 / 60, pointer: CGPoint(x: 300 + min(i, 30), y: 300), buttons: 0,
        bounds: CGRect(x: 0, y: 0, width: 800, height: 600), size: 100, vocalizing: true)
      if i == 30 { XCTAssertEqual(m.move, .walk) }
    }
    XCTAssertEqual(m.move, .idle)
    XCTAssertEqual(m.stepAmount, 0)
  }
  func testAllPetsAnimateFaceAndBubbleDuringMovement() throws {
    for pet in Pet.allCases {
      for move in [Move.idle, .walk, .run] {
        func snapshot(_ voice: VolumeCall?) throws -> Data {
          let rep = render(width: 140, height: 176) { c in
            Art(c: c, pet: pet, voice: voice).draw(
              at: CGPoint(x: 70, y: 88), size: 100, move: move, phase: 0.3)
          }
          let pixels = try XCTUnwrap(rep.bitmapData)
          return Data(bytes: pixels, count: rep.bytesPerRow * rep.pixelsHigh)
        }
        let normal = try snapshot(nil)
        let call = try snapshot(VolumeCall(elapsed: 0.15, remaining: 0.95, level: 1))
        let jaw = try snapshot(VolumeCall(elapsed: 0.35, remaining: 0.75, level: 1))
        let bubble = 140 * 4 * 40
        XCTAssertNotEqual(normal.prefix(bubble), call.prefix(bubble), pet.name)
        XCTAssertNotEqual(call.dropFirst(bubble), jaw.dropFirst(bubble), pet.name)
        XCTAssertFalse(call.prefix(140 * 4).contains(where: { $0 != 0 }), pet.name)
      }
    }
  }
}
