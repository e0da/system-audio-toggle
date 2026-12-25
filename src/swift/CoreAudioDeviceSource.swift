import AudioToolbox
import CoreAudio
import Foundation

enum AudioInventoryError: Error {
  case deviceList(OSStatus)
  case unexpectedDeviceListSize
}

// Core Audio is isolated here. The snapshot is best-effort and not atomic.
struct CoreAudioDeviceSource: AudioDeviceSource {
  private let system = AudioObjectID(kAudioObjectSystemObject)

  func snapshot() throws -> AudioSystemSnapshot {
    let ids = try deviceIDs()
    let defaults = AudioDefaults(
      inputUID: defaultUID(kAudioHardwarePropertyDefaultInputDevice),
      outputUID: defaultUID(kAudioHardwarePropertyDefaultOutputDevice),
      systemOutputUID: defaultUID(kAudioHardwarePropertyDefaultSystemOutputDevice)
    )
    let devices = ids.map { id in
      AudioDeviceSnapshot(
        objectID: id,
        uid: string(id, kAudioDevicePropertyDeviceUID),
        name: string(id, kAudioObjectPropertyName),
        manufacturer: string(id, kAudioObjectPropertyManufacturer),
        modelUID: string(id, kAudioDevicePropertyModelUID),
        transport: uint32(id, kAudioDevicePropertyTransportType),
        inputChannels: channels(id, kAudioDevicePropertyScopeInput),
        outputChannels: channels(id, kAudioDevicePropertyScopeOutput),
        nominalSampleRate: sampleRate(id),
        alive: uint32(id, kAudioDevicePropertyDeviceIsAlive).map { $0 != 0 },
        running: uint32(id, kAudioDevicePropertyDeviceIsRunning).map { $0 != 0 },
        memberUIDs: memberUIDs(id)
      )
    }
    return AudioSystemSnapshot(schemaVersion: 1, defaults: defaults, devices: devices)
  }

  private func address(
    _ selector: AudioObjectPropertySelector,
    _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
  ) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(
      mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
  }

  private func deviceIDs() throws -> [AudioObjectID] {
    var property = address(kAudioHardwarePropertyDevices)
    var size: UInt32 = 0
    let sizeStatus = AudioObjectGetPropertyDataSize(system, &property, 0, nil, &size)
    guard sizeStatus == noErr else { throw AudioInventoryError.deviceList(sizeStatus) }
    let stride = MemoryLayout<AudioObjectID>.size
    guard Int(size) % stride == 0 else { throw AudioInventoryError.unexpectedDeviceListSize }
    guard size > 0 else { return [] }
    var ids = [AudioObjectID](repeating: 0, count: Int(size) / stride)
    let status = ids.withUnsafeMutableBytes { buffer in
      AudioObjectGetPropertyData(system, &property, 0, nil, &size, buffer.baseAddress!)
    }
    guard status == noErr else { throw AudioInventoryError.deviceList(status) }
    guard Int(size) % stride == 0, Int(size) / stride <= ids.count else {
      throw AudioInventoryError.unexpectedDeviceListSize
    }
    return Array(ids.prefix(Int(size) / stride))
  }

  private func defaultUID(_ selector: AudioObjectPropertySelector) -> String? {
    guard let id = uint32(system, selector), id != kAudioObjectUnknown else { return nil }
    return string(id, kAudioDevicePropertyDeviceUID)
  }

  private func uint32(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector) -> UInt32? {
    var property = address(selector)
    var value: UInt32 = 0
    var size = UInt32(MemoryLayout<UInt32>.size)
    guard AudioObjectGetPropertyData(id, &property, 0, nil, &size, &value) == noErr,
      size == MemoryLayout<UInt32>.size
    else { return nil }
    return value
  }

  private func string(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector) -> String? {
    var property = address(selector)
    var value: Unmanaged<CFString>?
    var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(id, &property, 0, nil, &size, &value) == noErr,
      let value
    else { return nil }
    return value.takeRetainedValue() as String
  }

  private func sampleRate(_ id: AudioObjectID) -> Double? {
    var property = address(kAudioDevicePropertyNominalSampleRate)
    var value: Float64 = 0
    var size = UInt32(MemoryLayout<Float64>.size)
    guard AudioObjectGetPropertyData(id, &property, 0, nil, &size, &value) == noErr else {
      return nil
    }
    return value
  }

  private func memberUIDs(_ id: AudioObjectID) -> [String]? {
    var property = address(kAudioAggregateDevicePropertyFullSubDeviceList)
    guard AudioObjectHasProperty(id, &property) else { return nil }
    var value: Unmanaged<CFArray>?
    var size = UInt32(MemoryLayout<Unmanaged<CFArray>?>.size)
    guard AudioObjectGetPropertyData(id, &property, 0, nil, &size, &value) == noErr,
      let value
    else { return nil }
    return value.takeRetainedValue() as? [String]
  }

  private func channels(_ id: AudioObjectID, _ scope: AudioObjectPropertyScope) -> UInt32? {
    var property = address(kAudioDevicePropertyStreamConfiguration, scope)
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(id, &property, 0, nil, &size) == noErr,
      size >= UInt32(MemoryLayout<AudioBufferList>.size)
    else { return nil }
    let storage = UnsafeMutableRawPointer.allocate(
      byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
    defer { storage.deallocate() }
    guard AudioObjectGetPropertyData(id, &property, 0, nil, &size, storage) == noErr else {
      return nil
    }
    let buffers = UnsafeMutableAudioBufferListPointer(
      storage.assumingMemoryBound(to: AudioBufferList.self))
    let total = buffers.reduce(UInt64(0)) { $0 + UInt64($1.mNumberChannels) }
    guard total <= UInt32.max else { return nil }
    return UInt32(total)
  }
}
