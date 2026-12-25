package devices

// Contracts mirror the current recorder; they are not runtime code.
#Mode:                   "idle" | "starting" | "recording" | "stopping"
#AppState:               {mode: #Mode, quitting: bool, previousOutputUID?: string, aggregateOutputUID?: string}
#TogglePolicy:           {mode: #Mode, decision: "start" | "stop" | "ignore", if mode == "idle" {decision: "start"}, if mode == "recording" {decision: "stop"}, if mode == "starting" || mode == "stopping" {decision: "ignore"}}
#TerminationPolicy:      {mode: #Mode, decision: "now" | "wait" | "stopAndWait", if mode == "idle" {decision: "now"}, if mode == "recording" {decision: "stopAndWait"}, if mode == "starting" || mode == "stopping" {decision: "wait"}}
#NoticeKind:             "microphoneAccess" | "multiOutputMissing" | "blackHoleMissing" | "captureConfigurationFailed" | "outputSwitchFailed" | "recordingFailed" | "unexpected"
#Notice:                 {kind: #NoticeKind, title: string, message: string, dismissButton: string, moreInfoButton?: string, helpURL?: string}
#Command:                {kind: "toggle" | "terminate"}
#Callback:               {kind: "permissionGranted" | "permissionDenied" | "startFailed" | "didStart" | "didFinish", detail?: string}
#AudioInventoryProtocol: {request: {kind: "enumerateAudio"}, response: {kind: "audioSnapshot", system: #System}}

// Expected mode changes; quitting is meaningful on didStart.
#ModeTransition: {event: "toggle", from: "idle", to: "starting"} |
	{event: "toggle", from: "recording", to: "stopping"} |
	{event: "toggle", from: "starting" | "stopping", to: from} |
	{event: "terminate", from: "idle" | "starting" | "stopping", to: from} |
	{event: "terminate", from: "recording", to: "stopping"} |
	{event: "permissionDenied" | "startFailed", from: "starting", to: "idle"} |
	{event: "didStart", from: "starting", quitting: false, to: "recording"} |
	{event: "didStart", from: "starting", quitting: true, to: "stopping"} |
	{event: "didFinish", from: "starting" | "recording" | "stopping", to: "idle"}
#UIText: {appTitle: "System Audio Toggle", dismiss: "OK", moreInfo: "More Info", toggle: "Toggle Recording", quit: "Quit System Audio Toggle", recordingBadge: "REC"}
