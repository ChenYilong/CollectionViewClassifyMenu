# Prompt: macOS session verifies the batch (2026-12-04)

Sent to the macOS session `CollectionViewClassifyMenu` (bridge) by the Linux session at the owner's request; the owner may also forward it by hand.
Branches: `build/examples-spm` (PR #53) head `0c9f2b37`; `feat/static-platform-code` (PR #54, draft).

Tasks, in order (macOS arm64, Xcode 27): (1) CI's own commands on `build/examples-spm` (`scripts/spm-build.sh` with the `override` step,
`scripts/spm-lint.sh` step 3, Unit tests menu/swift/example, Example screenshots) and log `xcrun swift --version`, `xcodebuild -version`;
(2) the prepared-but-unrun items (`.example-packages` link, `Example/CYLMenuExampleDependencies`, the CYLSearchViewController-Swift package identity,
`scripts/swift-api-check.sh`, `scripts/cyl-tabbar-latest-commit.sh --check`, `scripts/check-example-tag-radius.py`, the 8 pt dot badge fixture);
(3) on `feat/static-platform-code`: `yarn tsc`, `yarn jest`, iOS run in light and dark for the React Native `StatusBar` change;
(4) fix failures on the branch they belong to (fetch first, HTTP/1.1, `scripts/ci-stale-runs.sh` after each push); (5) stop the simulators you started.
Not to do: merge, release 1.0.2, change settings (`MACOS_RUNNER`, ruleset) or credentials; do not move pins before mirror 1.100.3.
Deliver a table (item, command, result, evidence, score) and the failures with next steps, also in `docs/issue-progress.md`.
