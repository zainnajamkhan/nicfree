Prepare a NicFree release:
0. **Release gate.** Read the release section of TODO.md ("## Release <version> blockers"). If it is missing, stop and ask Zain to define it. If any item is still `[ ]`, stop: list the open items and wait. Zain either works on them or discards them himself. Never tick, discard or reword a blocker on your own; only he marks `[~] discarded (date)`. Proceed only when every item is `[x]` or `[~]`.
1. Run `tools/test.sh <simulator-udid>` (get the udid from `xcrun simctl list devices available`), with -derivedDataPath in the scratchpad.
2. Confirm version and build bump.
3. Check LAUNCH.md items are done or listed as open.
4. Draft release notes from `git log` since the last tag.
Report failures with output. Don't merge, tag or push yet.

After Zain says the build is uploaded (or approved), record it straight away, because an untagged upload is how 1.2 drifted:
5. Tag the archived commit `v<version>-build<build>` (annotated, with the upload date).
6. Set CLAUDE.md's Status line to "<version> (build <build>) is the shipped version" and TODO.md's first line to "Shipped: **<version> build <build>**".
7. With Zain's OK, fast-forward or merge `main` to the tag.
8. Run `tools/release-check.sh` once the version is live on the store; it must print "Release state in step."
