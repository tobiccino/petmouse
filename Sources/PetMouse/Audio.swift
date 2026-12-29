import AppKit
import AudioToolbox
import CoreAudio

enum OutputVolume {
  static func defaultDevice() -> AudioDeviceID? {
    var device = AudioDeviceID(0)
    guard
      property(
        AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyDefaultOutputDevice,
        kAudioObjectPropertyScopeGlobal, &device), device != 0
    else { return nil }
    return device
  }

  static func read(_ device: AudioDeviceID) -> Float? {
    var volume: Float32 = 0
    var mute: UInt32 = 0
    let scope = kAudioDevicePropertyScopeOutput
    if property(device, kAudioDevicePropertyMute, scope, &mute), mute != 0 { return 0 }
    if property(device, kAudioDevicePropertyVolumeScalar, scope, &volume)
      || property(device, kAudioHardwareServiceDeviceProperty_VirtualMainVolume, scope, &volume)
      || property(device, kAudioDevicePropertyVolumeScalar, scope, &volume, channel: 1)
    {
      return volume
    }
    return nil
  }

  private static func property<T>(
    _ id: AudioObjectID, _ selector: AudioObjectPropertySelector,
    _ scope: AudioObjectPropertyScope, _ value: inout T,
    channel: UInt32 = 0
  ) -> Bool {
    var key = AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: channel)
    var size = UInt32(MemoryLayout<T>.size)
    return withUnsafeMutableBytes(of: &value) { bytes in
      AudioObjectGetPropertyData(id, &key, 0, nil, &size, bytes.baseAddress!) == noErr
    }
  }
}

final class VolumeMonitor {
  private var device: AudioDeviceID?
  private var subscriptions: [(AudioObjectPropertyAddress, AudioObjectPropertyListenerBlock)] = []
  private var last: Float?
  private var nextPoll = 0.0
  private var dirty = false

  func stop() {
    if let device {
      for (var key, block) in subscriptions {
        AudioObjectRemovePropertyListenerBlock(device, &key, .main, block)
      }
    }
    subscriptions.removeAll()
    device = nil
    nextPoll = 0
    last = nil
  }

  private func follow(_ id: AudioDeviceID) {
    device = id
    let keys: [AudioObjectPropertySelector] = [
      kAudioDevicePropertyMute, kAudioDevicePropertyVolumeScalar,
      kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
    ]
    for key in keys {
      for channel: UInt32 in [0, 1, 2] {
        var address = AudioObjectPropertyAddress(
          mSelector: key, mScope: kAudioDevicePropertyScopeOutput, mElement: channel)
        guard AudioObjectHasProperty(id, &address) else { continue }
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in self?.dirty = true }
        if AudioObjectAddPropertyListenerBlock(id, &address, .main, block) == noErr {
          subscriptions.append((address, block))
        }
      }
    }
  }

  func change(at now: Double) -> Float? {
    guard dirty || now >= nextPoll else { return nil }
    let output = OutputVolume.defaultDevice()
    if output != device {
      stop()
      if let output { follow(output) }
    }
    dirty = false
    nextPoll = now + 0.25
    let value = output.flatMap(OutputVolume.read)
    defer { last = value }
    guard let value, let last, abs(value - last) > 0.001 else { return nil }
    return value
  }
}

final class Voices {
  private var sounds: [Pet: NSSound] = [:]
  private var lastSound: TimeInterval = -1

  private var active: NSSound?

  func stop() {
    active?.stop()
    active = nil
    lastSound = -1
  }

  func call(_ pet: Pet, level: Float) {
    let now = ProcessInfo.processInfo.systemUptime
    guard level > 0 else {
      stop()
      return
    }
    if now - lastSound < 0.42 {
      active?.volume = level
      return
    }
    lastSound = now
    if sounds[pet] == nil { sounds[pet] = NSSound(data: Self.wave(pet)) }
    active = sounds[pet]
    active?.volume = level
    active?.play()
  }

  // Short synthetic animal calls. Build a mono PCM WAV in memory, no recordings.
  static func wave(_ pet: Pet) -> Data {
    let rate = 22050
    let count = rate * 2 / 5
    var data = Data()
    func put<T: FixedWidthInteger>(_ n: T) {
      withUnsafeBytes(of: n.littleEndian) { data.append(contentsOf: $0) }
    }
    data.append(contentsOf: "RIFF".utf8)
    put(UInt32(36 + count * 2))
    data.append(contentsOf: "WAVEfmt ".utf8)
    put(UInt32(16))
    put(UInt16(1))
    put(UInt16(1))
    put(UInt32(rate))
    put(UInt32(rate * 2))
    put(UInt16(2))
    put(UInt16(16))
    data.append(contentsOf: "data".utf8)
    put(UInt32(count * 2))
    var phase = 0.0
    // MeowCursor's yip and squeak pitch contours, synthesized locally.
    let imported = pet.meow
    let yip = pet.family == .dogs || pet == .fox
    let pitch: Double
    switch pet {
    case .fox: pitch = 380
    case .shiba: pitch = 345
    case .redPanda: pitch = 1150
    case .hamster: pitch = 1300
    case .bunny: pitch = 1220
    default: pitch = 360
    }
    for i in 0..<count {
      if imported {
        let time = Double(i) / Double(rate)
        let duration = yip ? 0.15 : 0.12
        if time >= duration {
          put(Int16(0))
          continue
        }
        let peak = yip ? 0.045 : 0.05
        let rise = yip ? 1.48 : 1.38
        let end = yip ? 0.65 : 0.95
        let ratio =
          time < peak
          ? 0.85 * pow(rise / 0.85, time / peak)
          : rise * pow(end / rise, (time - peak) / (duration - peak - 0.01))
        phase += 2 * .pi * pitch * ratio / Double(rate)
        let gain = time < 0.015 ? time / 0.015 : exp(-7 * (time - 0.015) / (duration - 0.015))
        let tone =
          yip ? sin(phase) - 0.48 * sin(2 * phase) + 0.24 * sin(3 * phase) : sin(phase) * 0.72
        put(Int16(13000 * gain * tone))
        continue
      }
      let u = Double(i) / Double(count)
      let f: Double
      switch pet.family {
      case .cats: f = 445 + 255 * sin(4.4 * u) + 12 * sin(36 * u)
      case .dogs: f = 290 + 115 * sin(11 * u) + 24 * sin(64 * u)
      case .wild: f = 245 + 170 * sin(u * 4.1) + 10 * sin(u * 60)
      case .small, .spiders: f = 520 + 108 * sin(17 * u)
      case .farm: f = 365 + 55 * sin(u * 4) + 28 * sin(u * 32)
      }
      phase += 2 * .pi * f / Double(rate)
      let envelope = min(1, u * 24) * min(1, (1 - u) * 5)
      let vibrato = pet == .sheep ? 0.76 + 0.22 * sin(u * 32) : 0.9 + 0.08 * sin(u * 90)
      let sample =
        sin(phase) + 0.44 * sin(phase * 2) + 0.23 * sin(phase * 3) + 0.18 * sin(phase * 5)
      put(Int16(14000 * envelope * vibrato * sample))
    }
    return data
  }
}
