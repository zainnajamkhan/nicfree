# NicFree TODO

Shipped: **1.2 build 6**, live on the App Store. Uploaded 2026-11-25 01:00 from `feature/guided-plan` at `9a2b2fa` (tagged `v1.2-build6`, found 2026-12-11). Updated 2026-12-11.
Growth work (review gating, share message, ASO and monetization drafts) on `feature/growth`, 8 commits past the shipped tag, not shipped.
`main` is at `v1.2-build6` (fast-forwarded 2026-12-11). `tools/release-check.sh` keeps the tag, these lines, `main` and the live App Store version in step.

**First sale, 2026-12-10:** one unlock, United Kingdom, App Store Search, iPhone on iOS 27.2, downloaded and bought the same day, $9 proceeds, no refund as of 2026-12-11. Last 30 days: 388 impressions, 91 page views, 15 first-time downloads (4 from Pakistan), 10.6% conversion. Reach is the bottleneck, so ASO comes next.

## Release 1.3 blockers
Zain: everything ships as 1.3 (2026-12-12), not 1.2.1. DRAFT 2026-12-11: Zain to confirm, edit or discard each. Replaces 1.1.2, which the store won't accept now that 1.2 is live. On `release/1.2.1`, cut from `feature/growth` (shipped 1.2 plus the growth work).
- [x] Zain decides whether the growth code ships in 1.2.1: yes, release everything (2026-12-11)
- [x] Version 1.3 build 8 (app and widget; 1.2 shipped the widget as 1.1.1); Release archive builds clean
- [x] Zain picks name, subtitle and keywords: the `docs/aso.md` proposal, saved in the 1.3 draft (2026-12-13)
- [x] es-MX name drops "Zyn" (seen in App Store Connect 2026-12-13: `NicFree: Deja vape y bolsitas`)
- [x] Description and promo text checked against the chosen name and subtitle (2026-12-13)
- [x] Zain uploads and submits; tag `v1.3-build8` (submitted 2026-12-13 with NicFree Unlock, manual release)

Redesign, added 2026-12-12 (Zain: "everything needs to go out in the next release"). On `feature/redesign`. Design: https://claude.ai/artifact/EBReRg6CxBtKFJGxp7HeSt
- [x] Three tabs (Today, Plan, Progress) with the craving button on all of them (ticked at Zain's request 2026-12-13)
- [x] Today: the free day card fixed, milestone card and progress agree, "Your day", the after-a-slip state (ticked at Zain's request 2026-12-13)
- [x] Settings as a plain iOS list, with export, widgets guide and a milestone notes switch (ticked at Zain's request 2026-12-13)
- [x] Plan tab, and the plan extended to day 90 (ticked at Zain's request 2026-12-13)
- [x] Progress tab (Path, History and Insights merged), with the savings goal (ticked at Zain's request 2026-12-13)
- [x] Craving tools (breathe, pipe puzzle, squeeze, my plan) and a Live Activity (ticked at Zain's request 2026-12-13)
- [x] Heads-up before a tough moment, and the optional evening note (ticked at Zain's request 2026-12-13)
- [x] Paywall updated for what the unlock now holds (ticked at Zain's request 2026-12-13)
- [x] New strings in all six languages; `ToneTests` pass
- [x] Unit and UI tests pass; largest text, dark, Arabic and iPad checked (102 unit, 37 UI with 3 capture tests skipped; purchase test skipped, 2026-12-13)
- [x] Zain on device: update over 1.2 keeps all history, notifications, Live Activity, widget (Zain, 2026-12-13)
- [x] Store screenshots, What's New and the preview video redone for the new design (approved by Zain 2026-12-13)
  - Made 2026-12-12 on `feature/store-art-1.3`, for Zain to approve: 9 iPhone and 9 iPad frames, a 24.5 s preview, a 6 s teaser, What's New in six languages (`docs/LISTING.md`).
- 2026-12-13: Zain checked largest text, dark, Arabic and iPad.
- Tests 2026-12-12: 102 unit pass. UI pass, with 2 tests rerun after another run on the same simulator killed them. Purchase test not run. Largest text, dark, Arabic and iPad still to look over.
- 2026-12-13: unlock price raised $9.99 -> $19.99 in App Store Connect (live immediately). Build 8 archived from `feature/store-art-1.3` and uploaded. 1.3 draft created with build 8, What's New in all store languages, new iPhone screenshots + preview and iPad screenshots. NOT submitted; release is set to "automatically release". Tag `v1.3-build8` on submit.
- Check before submitting: screenshot 1 says "Quit Zyn" (trademark), left as it is for now (Zain, 2026-12-13).
- 2026-12-13: promo text and description rewritten for 1.3 and saved in the draft, all seven store languages (`docs/LISTING.md`). New English name, subtitle and keywords, es-MX keywords and App Review notes saved too.
- 2026-12-13: purchase review screenshot replaced with the 1.3 paywall at $19.99. Support and privacy pages updated and published to `nicfree-site`. The unused "24-Hour Quit Challenge" event (Nov 19) is still a draft in App Store Connect.
- 2026-12-13: 1.3 (8) and NicFree Unlock submitted, waiting for review. **After approval: press Release in App Store Connect.** `release-check.sh` shows DRIFT until 1.3 is live.
- The purchase (NicFree Unlock) has a new description saved as "Prepare for Submission". It needs its own "Add for Review" on the In-App Purchases page when 1.3 is submitted.

## Release 1.1.2 blockers
Can't ship anymore: 1.2 is live and the store only accepts a higher version. Items moved to 1.2.1 above. Only Zain discards these.
Metadata-only release on `release/1.1.2`, cut from tag `v1.1.1-build5` so none of the 1.2 work ships. DRAFT 2026-12-10: Zain to confirm, edit or discard each.
- [x] Version 1.1.2 build 7 (app and widget); Release archive builds clean
- [~] discarded (2026-12-13, Zain) Zain picks name, subtitle and keywords (proposal and Apple Ads popularity in `docs/aso.md`, 2026-12-10)
- [~] discarded (2026-12-13, Zain) es-MX name drops "Zyn" (trademark in a field the US store indexes)
- [~] discarded (2026-12-13, Zain) Description and promo text checked against the chosen name and subtitle
- [~] discarded (2026-12-13, Zain) Zain uploads build 7 and submits; tag `v1.1.2-build7`; merge `release/1.1.2` to main

## Release 1.2 blockers
**1.2 shipped (build 6, 2026-11-25) with the open items below.** Zain to tick, or discard with a date, what still matters; anything that does goes into 1.2.1.
DRAFT from recent commits: Zain to confirm, edit or discard each. Not release-ready until every item is `[x]` or `[~] discarded (date)` by Zain.
- [~] discarded (2026-12-13, Zain) Guided 14-day plan finished and merged (daily missions, first three days free): commit the current uncommitted work
- [~] discarded (2026-12-13, Zain) Onboarding one-question-per-screen ends on the plan: device check
- [x] Craving shortcuts (Lock Screen widget, Control Centre, Action Button, Siri) tested on a real device
- [x] All new strings in the six languages (en, sv, de, es, fr, ar); `ToneTests` pass
- [~] discarded (2026-12-13, Zain) `tools/test.sh <udid>` passes (unit, purchase, UI)
- [~] discarded (2026-12-13, Zain) Version and build bump; listing What's New and screenshots refreshed (`docs/LISTING.md`)
- [x] VoiceOver pass on a real device (still open from v1)

## Next
- [x] Commit the guided plan work (2 commits on this branch, 2026-11-25). Merge to main is still open, blocker 1.
- Done 2026-11-25: unit pass (79 tests) and UI pass (31, 3 skipped) green on iPhone 17 Pro; purchase pass not run, so blocker 5 stays open. All 498 app and 23 widget strings have sv, de, es, fr, ar.
- Done 2026-11-25: version 1.2 build 6, What's New drafted in `docs/LISTING.md` (six languages, for Zain to approve). Screenshots still to refresh.
- [x] Widget small size: check on device that the number no longer overlaps "free days".
- [ ] Zain on device: onboarding (shortcuts, VoiceOver and widget checked 2026-11-25).

## Later
- [ ] More "Water it" games (Zain, 2026-12-12): six proposed, waiting for his OK on the list, which are free, and which release.
- [ ] Cut-down mode (Zain, 2026-12-12: not yet). It changes how days are counted, so it needs its own plan.
- [ ] Growth (`feature/growth`, 2026-11-29). Zain to decide whether any of these become 1.2 blockers:
  - [x] Fill in `AppLinks.appStore`: `https://apps.apple.com/app/id6826886983` (2026-12-11, ships in 1.2.1)
  - [ ] Paste the keyword drafts from `docs/aso.md` into App Store Connect (en-US and es-MX) with 1.2, then move them into `docs/LISTING.md`.
  - [ ] On device: share from a reached milestone on Path and from Home's milestone card. Check the message and link in Messages.
  - [ ] Read `docs/monetization-plan.md`. No code until search impressions move.
- [ ] CloudKit sync, export, Live Activity, Apple Watch
- [ ] More than one product per person (pick-all-that-apply onboarding)
- [ ] USPTO check on "NicFree" (confirm done)
