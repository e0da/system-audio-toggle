# Repository guidance

- Use mise as the task front end: `mise run check` resolves the lightweight check graph; `mise run build` builds the app.
- Add mechanical checks for conventions whenever practical and make them dependencies of `check`, rather than relying on prose alone.
- Keep shell scripts POSIX sh with `#!/bin/sh`; the build script uses `set -eux`. The preamble check enforces these conventions.
- Run `mise run check` before committing. Enable the repository hook with `git config --local core.hooksPath .githooks`.
- Keep generated app bundles and build output out of Git. Preserve the standalone build script and the existing audio-routing behavior.
