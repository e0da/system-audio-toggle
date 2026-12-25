# System Audio Toggle

A macOS Dock app that toggles system-audio recording through BlackHole 2ch.

## Requirements

Install BlackHole 2ch and create a Multi-Output Device in Audio MIDI Setup named `System Audio + Speakers`, containing BlackHole 2ch and the speakers you want to hear. The app requests microphone access for BlackHole.

<!-- markdownlint-disable-next-line MD033 -->
<img src="docs/screenshots/audio-midi-setup.png" alt="Audio MIDI Setup showing a Multi-Output Device with speakers and BlackHole 2ch enabled" width="531">

Building requires the Xcode Command Line Tools.

## Install

Download the app from [GitHub Releases](https://github.com/e0da/system-audio-toggle/releases). Releases are ad-hoc signed and not notarized, so macOS may block them on first launch.

## Build

Run `sh build.sh` from this directory. The ad-hoc-signed app is written to `build/System Audio Toggle.app`; the existing app in the project root is not replaced. This build is not notarized.

For Xcode development, open `SystemAudioToggle/SystemAudioToggle.xcodeproj`. The Xcode target uses macOS 12.0; the standalone universal build targets macOS 11.0. Configure signing locally.

## Use

Launch the app to start recording. Click its Dock icon to stop and save; click again to start. Red REC indicates recording and gray indicates idle. Use the Dock icon's Options menu to keep it in the Dock.

Idle and recording Dock icons:

<!-- markdownlint-disable-next-line MD033 -->
<img src="docs/screenshots/dock-idle.png" alt="System Audio Toggle Dock icon in the idle state" width="120"> <img src="docs/screenshots/dock-recording.png" alt="System Audio Toggle Dock icon while recording" width="120">

Recordings are saved as timestamped M4A files in `Documents/Skydive/System Audio Recordings`. While recording, the app selects `System Audio + Speakers` and restores the previous output on stop if that device is still selected.

For example, in System Settings → Sound → Output:

<!-- markdownlint-disable-next-line MD033 -->
<img src="docs/screenshots/output-idle.png" alt="Sound output with the previous device selected while idle" width="475">

<!-- markdownlint-disable-next-line MD033 -->
<img src="docs/screenshots/output-recording.png" alt="Sound output with the multi-output device selected while recording" width="475">

## Automated builds

GitHub Actions builds an ad-hoc-signed, non-notarized app on macOS and uploads a zip artifact on pushes and pull requests. It can also be run manually.

## License

MIT; see LICENSE.

## Dock artwork

Editable SVGs and their runtime PNG exports live in `SystemAudioToggle/SystemAudioToggle/Icons`. After editing an SVG, export a 1024 x 1024 transparent PNG with the same base name (`idle.png` or `recording.png`). The app loads the PNGs from its bundle; macOS supplies the REC badge separately.

## Development checks

With mise, Xcode (including swift-format), and ShellCheck available, run `mise run check` for the lightweight check graph and `mise run build` for the universal app. To enable the repository pre-commit hook, run `git config --local core.hooksPath .githooks`. The hook runs the same check against the working tree. See AGENTS.md for repository conventions.

## Community

See [SUPPORT.md](SUPPORT.md) for help and [CONTRIBUTING.md](CONTRIBUTING.md) to contribute or suggest improvements.
