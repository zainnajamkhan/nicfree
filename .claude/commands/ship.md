Prepare a NicFree release:
0. **Release gate.** Read the release section of TODO.md ("## Release <version> blockers"). If it is missing, stop and ask Zain to define it. If any item is still `[ ]`, stop: list the open items and wait. Zain either works on them or discards them himself. Never tick, discard or reword a blocker on your own; only he marks `[~] discarded (date)`. Proceed only when every item is `[x]` or `[~]`.
1. Run `tools/test.sh <simulator-udid>` (get the udid from `xcrun simctl list devices available`), with -derivedDataPath in the scratchpad.
2. Confirm version and build bump.
3. Check LAUNCH.md items are done or listed as open.
4. Draft release notes from `git log` since the last tag.
Report failures with output. Don't merge, tag or push.
