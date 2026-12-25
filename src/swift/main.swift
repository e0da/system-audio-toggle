import AVFoundation
import AppKit
import CoreAudio
import Foundation

enum AppNotice: Error {
  case microphoneAccess, multiOutputMissing, blackHoleMissing, captureConfigurationFailed,
    outputSwitchFailed
  case recordingFailed(String)
  case unexpected(String)

  static let title = "System Audio Toggle"
  static let dismissButton = "OK"
  static let moreInfoButton = "More Info"

  var message: String {
    switch self {
    case .microphoneAccess:
      return
        "Microphone access is needed to record BlackHole 2ch. Allow System Audio Toggle in System Settings > Privacy & Security > Microphone, then retry."
    case .multiOutputMissing:
      return
        "System Audio + Speakers was not found. In Audio MIDI Setup, create a Multi-Output Device with BlackHole 2ch and your speakers, then name it System Audio + Speakers."
    case .blackHoleMissing:
      return "BlackHole 2ch was not found. Install BlackHole 2ch and retry."
    case .captureConfigurationFailed:
      return "Could not configure audio capture."
    case .outputSwitchFailed:
      return "Could not switch the audio output."
    case .recordingFailed(let detail):
      return "Recording failed: \(detail)"
    case .unexpected(let detail):
      return detail
    }
  }

  var helpURL: URL? {
    switch self {
    case .microphoneAccess, .multiOutputMissing, .blackHoleMissing:
      return URL(string: "https://github.com/e0da/system-audio-toggle/issues/1")
    default:
      return nil
    }
  }
}

final class Recorder: NSObject, NSApplicationDelegate, AVCaptureFileOutputRecordingDelegate {
  var session: AVCaptureSession?
  var output: AVCaptureAudioFileOutput?
  var previous: AudioObjectID = kAudioObjectUnknown
  var aggregate: AudioObjectID = kAudioObjectUnknown
  var mode: RecordingMode = .idle
  var quitting = false

  func deviceName(_ id: AudioObjectID) -> String {
    var address = AudioObjectPropertyAddress(
      mSelector: kAudioObjectPropertyName, mScope: kAudioObjectPropertyScopeGlobal,
      mElement: kAudioObjectPropertyElementMain)
    var value: Unmanaged<CFString>? = nil
    var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr, let value else {
      return ""
    }
    return value.takeRetainedValue() as String
  }
  func devices() -> [AudioObjectID] {
    var address = AudioObjectPropertyAddress(
      mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal,
      mElement: kAudioObjectPropertyElementMain)
    var size: UInt32 = 0
    guard
      AudioObjectGetPropertyDataSize(
        AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size) == noErr
    else { return [] }
    guard size > 0, Int(size) % MemoryLayout<AudioObjectID>.size == 0 else { return [] }
    var result = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
    let status = result.withUnsafeMutableBytes { buffer -> OSStatus in
      guard let baseAddress = buffer.baseAddress else { return kAudioHardwareUnspecifiedError }
      return AudioObjectGetPropertyData(
        AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, baseAddress)
    }
    return status == noErr ? result : []
  }
  func defaultOutput() -> AudioObjectID {
    var address = AudioObjectPropertyAddress(
      mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal,
      mElement: kAudioObjectPropertyElementMain)
    var id: AudioObjectID = kAudioObjectUnknown
    var size = UInt32(MemoryLayout<AudioObjectID>.size)
    _ = AudioObjectGetPropertyData(
      AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &id)
    return id
  }
  func setOutput(_ id: AudioObjectID) -> Bool {
    var address = AudioObjectPropertyAddress(
      mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal,
      mElement: kAudioObjectPropertyElementMain)
    var value = id
    return AudioObjectSetPropertyData(
      AudioObjectID(kAudioObjectSystemObject), &address, 0, nil,
      UInt32(MemoryLayout<AudioObjectID>.size), &value) == noErr
  }
  func restoreOutput() {
    if previous != kAudioObjectUnknown && defaultOutput() == aggregate { _ = setOutput(previous) }
    previous = kAudioObjectUnknown
  }
  func icon(_ active: Bool) {
    let image = NSImage(size: NSSize(width: 512, height: 512), flipped: false) { _ in
      (active ? NSColor.systemRed : NSColor.darkGray).setFill()
      NSBezierPath(
        roundedRect: NSRect(x: 24, y: 24, width: 464, height: 464), xRadius: 104, yRadius: 104
      ).fill()
      NSColor.white.setFill()
      if active {
        NSBezierPath(
          roundedRect: NSRect(x: 164, y: 164, width: 184, height: 184), xRadius: 24, yRadius: 24
        ).fill()
      } else {
        NSBezierPath(ovalIn: NSRect(x: 146, y: 146, width: 220, height: 220)).fill()
      }
      return true
    }
    NSApp.applicationIconImage = image
    NSApp.dockTile.badgeLabel = active ? "REC" : nil
    NSApp.dockTile.display()
  }
  func alert(_ notice: AppNotice) {
    let a = NSAlert()
    a.messageText = AppNotice.title
    a.informativeText = notice.message
    if notice.helpURL != nil {
      a.addButton(withTitle: AppNotice.dismissButton)
      a.addButton(withTitle: AppNotice.moreInfoButton)
    }
    let response = a.runModal()
    if response == .alertSecondButtonReturn, let url = notice.helpURL {
      NSWorkspace.shared.open(url)
    }
  }
  func applicationDidFinishLaunching(_ notification: Notification) {
    let menu = NSMenu()
    let root = NSMenuItem()
    menu.addItem(root)
    let appMenu = NSMenu()
    let toggleItem = appMenu.addItem(
      withTitle: "Toggle Recording", action: #selector(toggleMenu), keyEquivalent: "t")
    toggleItem.target = self
    appMenu.addItem(NSMenuItem.separator())
    appMenu.addItem(
      withTitle: "Quit System Audio Toggle", action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q")
    root.submenu = appMenu
    NSApp.mainMenu = menu
    icon(false)
    start()
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    toggle()
    return false
  }
  @objc func toggleMenu() { toggle() }
  func toggle() {
    switch toggleDecision(for: mode) {
    case .start: start()
    case .stop:
      mode = .stopping
      output?.stopRecording()
    case .ignore: break
    }
  }
  func start() {
    guard mode == .idle else { return }
    mode = .starting
    AVCaptureDevice.requestAccess(for: .audio) { granted in
      DispatchQueue.main.async {
        if granted {
          self.beginCapture()
        } else {
          self.mode = .idle
          self.alert(.microphoneAccess)
          if self.quitting { NSApp.reply(toApplicationShouldTerminate: true) }
        }
      }
    }
  }
  func beginCapture() {
    do {
      guard let target = devices().first(where: { deviceName($0) == "System Audio + Speakers" })
      else {
        throw AppNotice.multiOutputMissing
      }
      let audioDeviceTypes: [AVCaptureDevice.DeviceType]
      if #available(macOS 14.0, *) {
        audioDeviceTypes = [.microphone, .external]
      } else {
        audioDeviceTypes = [.builtInMicrophone, .externalUnknown]
      }
      guard
        let device = AVCaptureDevice.DiscoverySession(
          deviceTypes: audioDeviceTypes, mediaType: .audio, position: .unspecified
        ).devices.first(where: {
          $0.localizedName == "BlackHole 2ch"
        })
      else {
        throw AppNotice.blackHoleMissing
      }
      let input = try AVCaptureDeviceInput(device: device)
      let capture = AVCaptureSession()
      let file = AVCaptureAudioFileOutput()
      guard capture.canAddInput(input) && capture.canAddOutput(file) else {
        throw AppNotice.captureConfigurationFailed
      }
      capture.addInput(input)
      capture.addOutput(file)
      let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
        "Documents/Skydive/System Audio Recordings", isDirectory: true)
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      let formatter = DateFormatter()
      formatter.dateFormat = "yyyy-MM-dd HH-mm-ss"
      let url = folder.appendingPathComponent(
        "System Audio \(formatter.string(from: Date())) \(UUID().uuidString.prefix(8)).m4a")
      session = capture
      output = file
      capture.startRunning()
      aggregate = target
      previous = defaultOutput()
      guard setOutput(target) else {
        throw AppNotice.outputSwitchFailed
      }
      file.startRecording(to: url, outputFileType: .m4a, recordingDelegate: self)
    } catch {
      restoreOutput()
      session?.stopRunning()
      session = nil
      output = nil
      mode = .idle
      icon(false)
      alert((error as? AppNotice) ?? .unexpected(error.localizedDescription))
      if quitting { NSApp.reply(toApplicationShouldTerminate: true) }
    }
  }
  func fileOutput(
    _ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL,
    from connections: [AVCaptureConnection]
  ) {
    DispatchQueue.main.async {
      self.mode = .recording
      self.icon(true)
      if self.quitting {
        self.mode = .stopping
        output.stopRecording()
      }
    }
  }
  func fileOutput(
    _ output: AVCaptureFileOutput, didFinishRecordingTo fileURL: URL,
    from connections: [AVCaptureConnection], error: Error?
  ) {
    DispatchQueue.main.async {
      self.restoreOutput()
      self.session?.stopRunning()
      self.session = nil
      self.output = nil
      self.mode = .idle
      self.icon(false)
      if let error = error { self.alert(.recordingFailed(error.localizedDescription)) }
      if self.quitting { NSApp.reply(toApplicationShouldTerminate: true) }
    }
  }
  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    switch terminationDecision(for: mode) {
    case .now:
      restoreOutput()
      return .terminateNow
    case .stopAndWait:
      quitting = true
      mode = .stopping
      output?.stopRecording()
      return .terminateLater
    case .wait:
      quitting = true
      return .terminateLater
    }
  }
  func applicationWillTerminate(_ notification: Notification) { restoreOutput() }
}
let app = NSApplication.shared
let recorder = Recorder()
app.delegate = recorder
app.setActivationPolicy(.regular)
app.run()
