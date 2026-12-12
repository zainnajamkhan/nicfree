# Build tooling (moved out of CLAUDE.md)

Read for store graphics, app preview videos, widget membership and debug launch flags.

- **The widget** (`NicFreeWidget/`) reads a `WidgetSnapshot` the app writes to the App Group,
  never the SwiftData store. It compiles four app files through a membership exception:
  `QuitStats`, `WidgetSnapshot`, `Sprout`, `Theme`. A new file the widget needs goes in that list.
- **Store graphics**, in Pip's style: `tools/store-art.sh <udid> screenshots/source/art` (sprout
  stages and share cards), `tools/screenshots.sh` for raw captures into `screenshots/source/cap`
  (`iphone-*`, `ipad-*`), then `tools/store-frames.sh` renders `screenshots/iphone-6.9`,
  `iphone-6.3`, `ipad-13` and `header/` from `source/frames.html` and `source/header.html`.
- **Videos**: `tools/app-preview.sh <udid> <raw.mov>` records the app walking through
  `testWalkForAppPreview`, then `tools/app-preview-edit.sh <raw.mov>` cuts
  `screenshots/preview/app-preview-iphone.mp4` (App Store, 15 to 30 s) and `teaser-6s.mp4`
  from `source/preview.html`. Cut points are seconds into the raw take, so a new take needs
  them checked; the walk prints a `MARK` line at each part. Needs ffmpeg (Homebrew), a local tool only.
- DEBUG-only launch flags: `-freshStoreForUITests` (UI tests never see each other's data),
  `-simulateDamagedStore`, `-forceDarkForUITests`, `-seedScreenshotData`,
  `-unlockForScreenshots`, `-simulateAwayForUITests`, `-celebrateForUITests`,
  `-celebrateMilestoneForUITests`, `-thirstyForUITests` (the last three with
  `-seedScreenshotData`), `-planDayForUITests N` (starts the plan N days in). For the store art: `-seedEarlyPlanForScreenshots`
  (with `-seedScreenshotData`: day 4 of the plan) and `-fixedPuzzleForScreenshots` (the same pipe
  board every time). Settings has
  DEBUG-only "Unlock everything" and celebration preview buttons.
