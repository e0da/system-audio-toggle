import Foundation

@main
enum AudioInventoryTool {
  static func main() throws {
    let source: any AudioDeviceSource = CoreAudioDeviceSource()
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try encoder.encode(source.snapshot())
    FileHandle.standardOutput.write(data)
    FileHandle.standardOutput.write(Data([10]))
  }
}
