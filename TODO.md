# NicFree TODO

Branch: feature/guided-plan (uncommitted work). Shipped: 1.1.1 build 5. Updated 2026-11-29.
Growth work (review gating, share message, ASO and monetization drafts) on `feature/growth`, branched from `feature/guided-plan`.

## Release 1.1.2 blockers
Metadata-only release on `release/1.1.2`, cut from tag `v1.1.1-build5` so none of the 1.2 work ships. DRAFT 2026-12-10: Zain to confirm, edit or discard each.
- [x] Version 1.1.2 build 7 (app and widget); Release archive builds clean
- [ ] Zain picks name, subtitle and keywords (proposal and Apple Ads popularity in `docs/aso.md`, 2026-12-10)
- [ ] es-MX name drops "Zyn" (trademark in a field the US store indexes)
- [ ] Description and promo text checked against the chosen name and subtitle
- [ ] Zain uploads build 7 and submits; tag `v1.1.2-build7`; merge `release/1.1.2` to main

## Release 1.2 blockers
DRAFT from recent commits: Zain to confirm, edit or discard each. Not release-ready until every item is `[x]` or `[~] discarded (date)` by Zain.
- [ ] Guided 14-day plan finished and merged (daily missions, first three days free): commit the current uncommitted work
- [ ] Onboarding one-question-per-screen ends on the plan: device check
- [x] Craving shortcuts (Lock Screen widget, Control Centre, Action Button, Siri) tested on a real device
- [x] All new strings in the six languages (en, sv, de, es, fr, ar); `ToneTests` pass
- [ ] `tools/test.sh <udid>` passes (unit, purchase, UI)
- [ ] Version and build bump; listing What's New and screenshots refreshed (`docs/LISTING.md`)
- [x] VoiceOver pass on a real device (still open from v1)

## Next
- [x] Commit the guided plan work (2 commits on this branch, 2026-11-25). Merge to main is still open, blocker 1.
- Done 2026-11-25: unit pass (79 tests) and UI pass (31, 3 skipped) green on iPhone 17 Pro; purchase pass not run, so blocker 5 stays open. All 498 app and 23 widget strings have sv, de, es, fr, ar.
- Done 2026-11-25: version 1.2 build 6, What's New drafted in `docs/LISTING.md` (six languages, for Zain to approve). Screenshots still to refresh.
- [x] Widget small size: check on device that the number no longer overlaps "free days".
- [ ] Zain on device: onboarding (shortcuts, VoiceOver and widget checked 2026-11-25).

## Later
- [ ] Growth (`feature/growth`, 2026-11-29). Zain to decide whether any of these become 1.2 blockers:
  - [ ] Fill in `AppLinks.appStore` (`NicFree/NicFree/App/AppLinks.swift`). Until then shares carry no link.
  - [ ] Paste the keyword drafts from `docs/aso.md` into App Store Connect (en-US and es-MX) with 1.2, then move them into `docs/LISTING.md`.
  - [ ] On device: share from a reached milestone on Path and from Home's milestone card. Check the message and link in Messages.
  - [ ] Read `docs/monetization-plan.md`. No code until search impressions move.
- [ ] CloudKit sync, export, Live Activity, Apple Watch
- [ ] More than one product per person (pick-all-that-apply onboarding)
- [ ] USPTO check on "NicFree" (confirm done)
