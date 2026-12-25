// Recording lifecycle abstraction of RecordingPolicy.swift and Recorder callbacks.
// Assumes callbacks occur only for the corresponding outstanding operation.
module recording {
  type State = { mode: str, quitting: bool, terminated: bool }
  var state: State
  action init = state' = { mode: "idle", quitting: false, terminated: false }
  action toggle = any {
    all { not(state.terminated), state.mode == "idle", state' = { mode: "starting", quitting: state.quitting, terminated: false } },
    all { not(state.terminated), state.mode == "recording", state' = { mode: "stopping", quitting: state.quitting, terminated: false } },
    all { not(state.terminated), Set("starting", "stopping").contains(state.mode), state' = state },
  }
  action terminate = any {
    all { not(state.terminated), state.mode == "idle", state' = { mode: "idle", quitting: state.quitting, terminated: true } },
    all { not(state.terminated), state.mode == "recording", state' = { mode: "stopping", quitting: true, terminated: false } },
    all { not(state.terminated), Set("starting", "stopping").contains(state.mode), state' = { mode: state.mode, quitting: true, terminated: false } },
  }
  action didStart = any {
    all { not(state.terminated), state.mode == "starting", not(state.quitting), state' = { mode: "recording", quitting: false, terminated: false } },
    all { not(state.terminated), state.mode == "starting", state.quitting, state' = { mode: "stopping", quitting: true, terminated: false } },
  }
  action startFailed = all {
    not(state.terminated), state.mode == "starting",
    state' = { mode: "idle", quitting: state.quitting, terminated: state.quitting },
  }
  action didFinish = all {
    not(state.terminated), Set("starting", "recording", "stopping").contains(state.mode),
    state' = { mode: "idle", quitting: state.quitting, terminated: state.quitting },
  }
  action done = all { state.terminated, state' = state }
  action step = any { toggle, terminate, didStart, startFailed, didFinish, done }
  invariant validMode = Set("idle", "starting", "recording", "stopping").contains(state.mode)
  invariant terminatedIsIdle = not(state.terminated) or state.mode == "idle"
  invariant quittingIsNotRecording = not(state.quitting) or state.mode != "recording"
  run finishDuringStartTest = init.then(toggle).then(didFinish).expect(state.mode == "idle")
  run finishWhileQuittingTest = init.then(toggle).then(terminate).then(didFinish).expect(state.terminated)
}
