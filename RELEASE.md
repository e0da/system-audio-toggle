# Release version guidance

Choose the version from the changes being released. This is a manual guide; the repository does not calculate versions.

## Review changes

Start from the latest stable `vMAJOR.MINOR.PATCH` release tag reachable from main. Review all changes from that tag to the intended release commit, including merged PRs and commits not represented by a PR. With no prior release, start at 0.1.0.

## Choose a version

While the project is in 0.x, its behavior may still change. Use a new minor version for features or incompatible changes and a patch for fixes and other compatible changes that warrant a release. Choose 1.0.0 deliberately when the project is ready for a stable contract, not automatically on the first breaking change.

From 1.0.0 onward, use a major increment for incompatible changes, a minor increment for backwards-compatible features, and a patch increment for backwards-compatible fixes. If several changes are included, use the highest applicable level. Reset components to the right of the increment to zero.

Conventional Commit markers are useful hints: `feat:` suggests a feature, `fix:` a fix, and `!` or `BREAKING CHANGE:` signals a potential incompatibility. Review actual effects on users, including commits without these markers. Documentation-only or internal changes need not trigger a release by themselves.

## Prepare a release

Review the target commit, run `mise run check`, and verify CI, the build, and relevant runtime behavior. Align the app's version metadata with the chosen version.

Prepare release notes from merged PRs and manually add relevant changes omitted from them. Describe breaking changes and migration steps. Use a new, strictly greater `vMAJOR.MINOR.PATCH` tag for the reviewed main commit; do not move or reuse a published tag.

Review the draft before publishing. Publishing a GitHub release triggers the release workflow to build and upload the zip. Verify the workflow and asset afterward. The current workflow uses ad-hoc signing; it does not notarize the app or choose the version.
