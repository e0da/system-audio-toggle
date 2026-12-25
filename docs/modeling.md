# Models and inventory

Source is grouped by language: `src/swift` contains the app and the read-only inventory port and Core Audio adapter; `src/cue` contains data contracts; `src/quint` contains the recording lifecycle model. Tests and fixtures are under `tests/swift` and `tests/cue`.

## Setup and checks

Install the pinned tools with `mise install`, then insstall the pinned Quint dependency with `mise exec -- bun install --frozen-lockfile`. Run `mise run check` for the Swift checks, CUE fixture validation, Quint typecheck, and bounded randomized simulation.

## Audio snapshot

`mise run inventory` compiles the inventory tool and prints a point-in-time JSON snapshot. The domain-facing `AudioDeviceSource` port is implemented by `CoreAudioDeviceSource`. Omitted properties mean unavailable, not false or zero. Object IDs are transient; UIDs identify devices across snapshots where available. The snapshot is observational and may change while it is being collected.

To validate a saved snapshot:

```sh
mkdir -p build
mise run inventory > build/inventory.json
mise exec -- cue vet -c -d '#System' src/cue/*.cue build/inventory.json
```

Snapshots can contain local device names and identifiers. The inventory does not select or change devices; the running app still uses its existing name-based routing.

## Model scope

CUE describes the snapshot and app contracts, including policy decisions, messages, text and allowed mode transitions. It does not execute the app. Quint models the recording lifecycle and its invariants, assuming callbacks occur only for the corresponding operation. Its bounded randomized simulation is not exhaustive verification. Keep both models and their fixtures aligned with `RecordingPolicy.swift` and the recorder when behavior changes.
