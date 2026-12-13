# Monetization plan, 2026-11-29 (investigation only, no code)

## Where it stands

NicFree already has a paid tier: **one non-consumable, `nicfree.unlock`, $19.99 US** ($9.99 until 2026-12-13), on StoreKit 2.
Product rule 8 is "no subscription", and the listing sells that ("One purchase. No subscription,
ever."), so a subscription isn't on the table here. It would break the rule and the positioning.

| Free | Paid (the unlock) |
|---|---|
| Hero total, sprout, Path, milestones, share cards | 14-day plan, days 4 to 14 (days 1 to 3 free) |
| Craving tool (wave timer), slip log, catch-up | Insights: triggers, times, how long cravings last |
| Widgets, Lock Screen and Control Centre shortcuts, Siri | Full history (the free view is cut short) |
| Milestone notifications, evening check-in | |

The paywall shows from the plan's locked days, Insights, History, and once at the end of
onboarding with a skip. Never after a slip.

**Volume is the limit, not price.** 13 downloads in three months. At any plausible conversion,
the next dollar comes from more installs (`docs/aso.md`, the review prompt, share links), not
from a bigger paywall. So the suggestions below go in that order: low effort first, and none
should ship until search impressions move.

## What would fit the paid tier

Ranked by how well each one matches "depth, not access", and by cost.

1. **Plan after the 14 days** (strong fit, medium cost). Days 15 to 30, then a light weekly mission
   to 90 days. Day 14 is a known drop-off, and the plan is the clearest reason to pay. Built on
   the same `QuitPlan` library and scoring, so it's mostly content plus six languages.
2. **More craving tools inside the craving screen** (good fit, low cost). Squeeze, Breathe,
   Peak curve and If-then already exist as plan missions (`PlanTools.swift`). Paid users could
   pick them during a live craving. The wave timer stays free: a person in a craving must never
   hit a paywall, so free keeps a working tool.
3. **Deeper Insights** (good fit, low cost). Pure `CravingInsights` additions: craving count by week,
   held-out time trend, trigger by time of day. Facts only, and each line has to pass rule 4
   (acceptable on the day of a slip).
4. **Export** (medium fit, low cost). CSV or PDF of the history, already on the Later list. Some
   people want it for a doctor. Could also be free, as a trust signal next to "can't lose your
   history".
5. **Extra sprout looks** (weak fit). Cosmetic pots or palettes. Cheap, but it shifts the product
   toward collecting. Only if 1 to 3 are done.

**Keep free, always:** the total and everything that shows it, the craving button's basic tool,
the slip log, catch-up, widgets and shortcuts, share cards and the link. Those carry the
product rules and the share loop, and putting them behind payment would read as a punishment
for not paying.

**Ruled out:** subscription (rule 8), community or coach chat (rule 6), streak-based rewards
(rule 3), anything that unlocks by sharing (the share loop has no rewards).

## How StoreKit 2 fits

It's already wired, and nothing structural needs to change:

- `PurchaseStore` (`Core/Store/PurchaseStore.swift`) is `@Observable` and in the environment. It
  reads `Transaction.currentEntitlements` at launch, listens to `Transaction.updates`, and
  exposes `isUnlocked`. Views gate with `store.isUnlocked`, and pure types take `unlocked:` as a
  parameter (`QuitPlan.isOpen`, `PlanTipScheduler`), so the rules stay testable.
- Options 1 to 4 above are **more content behind the same unlock**. That's the recommended path:
  no new product, existing buyers get it as an update, and the "one purchase" promise holds.
  Each needs only `isUnlocked` checks and unit tests on the pure gating, as `QuitPlanTests` does.
- If a **second** one-time product is ever wanted (say an "extended plan" add-on), the shape is:
  - add its ID next to `unlockID` and load both with `Product.products(for:)`
  - keep a `Set<String>` of owned product IDs from `currentEntitlements` instead of one Bool
  - expose one computed flag per feature (`hasExtendedPlan`) so views never check product IDs
  - add it to the `.storekit` file the Debug scheme uses, and to `PurchaseStoreTests`

  Not recommended now. Two prices for a product with 13 installs splits a tiny funnel, and
  "one purchase" is the line that sells it.
- **Price:** (superseded 2026-12-13, now $19.99) leave $9.99 until there are enough paywall views to test against.
  If one test is worth running, it's a launch-week introductory price through App Store Connect
  (no code). Price changes don't need a build.

## Order of work, if any of this goes ahead

1. Wait for the 1.2 keyword change to show in impressions (2 to 4 weeks).
2. Plan days 15 to 30 (option 1), same unlock.
3. Craving tools in the craving screen for paid users (option 2).
4. Re-check paywall conversion in App Store Connect before anything else.

Each would need Zain's go-ahead and an entry in `TODO.md`.
