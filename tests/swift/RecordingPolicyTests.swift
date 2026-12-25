@main
struct RecordingPolicyTests {
  static func main() {
    precondition(toggleDecision(for: .idle) == .start)
    precondition(toggleDecision(for: .starting) == .ignore)
    precondition(toggleDecision(for: .recording) == .stop)
    precondition(toggleDecision(for: .stopping) == .ignore)
    precondition(terminationDecision(for: .idle) == .now)
    precondition(terminationDecision(for: .starting) == .wait)
    precondition(terminationDecision(for: .recording) == .stopAndWait)
    precondition(terminationDecision(for: .stopping) == .wait)
  }
}
