import Foundation

// A point-in-time snapshot. Missing values mean unavailable, not false.
struct AudioSystemSnapshot: Encodable {
  let schemaVersion: Int
  let defaults: AudioDefaults
  let devices: [AudioDeviceSnapshot]
}

struct AudioDefaults: Encodable {
  let inputUID: String?
  let outputUID: String?
  let systemOutputUID: String?
}

struct AudioDeviceSnapshot: Encodable {
  // Object IDs are transient handles, not persistent identities.
  let objectID: UInt32
  let uid: String?
  let name: String?
  let manufacturer: String?
  let modelUID: String?
  let transport: UInt32?
  let inputChannels: UInt32?
  let outputChannels: UInt32?
  let nominalSampleRate: Double?
  let alive: Bool?
  let running: Bool?
  let memberUIDs: [String]?
}

// Domain-facing port; implementations own the platform API.
protocol AudioDeviceSource {
  func snapshot() throws -> AudioSystemSnapshot
}
