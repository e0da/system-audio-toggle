enum RecordingMode {
  case idle, starting, recording, stopping
}

enum ToggleDecision {
  case start, stop, ignore
}

enum TerminationDecision {
  case now, wait, stopAndWait
}

func toggleDecision(for mode: RecordingMode) -> ToggleDecision {
  switch mode {
  case .idle: return .start
  case .recording: return .stop
  case .starting, .stopping: return .ignore
  }
}

func terminationDecision(for mode: RecordingMode) -> TerminationDecision {
  switch mode {
  case .idle: return .now
  case .recording: return .stopAndWait
  case .starting, .stopping: return .wait
  }
}
