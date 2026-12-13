# Decisions

Every non obvious call, and why. Read before changing behaviour: most of these look
arbitrary and are not.

## Product

**The hero is cumulative lifetime free days, not a streak.** Relapse is the normal path in
nicotine cessation and most people need several attempts. A streak resetting to zero turns
the app into a monument to failure at exactly the moment it is needed. Several 2026
competitors claim shame free relapse handling, but every one still resets a streak and keeps
consolation stats beside it. Nobody has moved the hero.

**A day record exists only for days nicotine was used.** Enforces the no check in promise in
the schema rather than the copy. A free day costs zero interactions and there is no blank
state to feel bad about.

**Intensity is coarse, never a count.** Cigarettes are discrete; vaping is continuous. Ask a
vaper how many puffs and you get a blank field or an invented number.

**Baseline is per week.** Vapers describe their use in devices or pods per week. Daily
figures are derived.

**Alcohol is excluded.** Withdrawal in physically dependent drinkers can be medically
dangerous, which is a duty of care an indie app should not take on. Nicotine carries no
equivalent risk.

**No body healing timelines.** Every "circulation improves at two weeks" figure derives from
cigarette cessation research. Applying it to vaping is unsourced, and it is precisely what
QuitNow is criticised for, being wrong by roughly fifteen years on lung cancer risk.

**No community or chat.** QuitNow's own users describe theirs as unmoderated and hostile,
nicknamed "nicotinder", with newcomers ignored. One developer cannot police that, and it is
a liability rather than a feature.

**Every statistic must survive the bad day test.** If a line would read as mockery on the
day someone relapsed, it does not ship. This is what separates evidence from encouragement,
and it is why the daily line is factual rather than cheerful. Cheer is allowed only where it
can't land on a bad day: the free day celebration, which only follows a finished free day.

**Pouches come first in onboarding (2026-11-10).** The listing, screenshots and video lead with
Zyn and nicotine pouches, so the first answer someone sees matches why they downloaded it.
Pouches is also the preselected choice, with 8 a day as the starting amount. Vapes and
cigarettes keep full support.

**Onboarding is one question per screen, ending on the plan it built (2026-11-15).** The
seven-step flow crowded up to four questions onto a screen, had four typing fields, and ended
on the same text for everyone. Now each screen asks one thing, nothing moves on by itself (auto-advance was tried and felt too sudden), reasons
are chips plus one optional line, and spend is skippable. The sprout screen is gone; the last
screen shows the person's own plan (moments, first three missions, yearly spend) right before
the paywall, which leads with that plan. More screens, but fewer taps and no required typing.
"Tap the strongest first" was dropped: nobody could see the order mattered. Tap order still
ranks the moments. NicFree has no analytics, so the bounce rate can't be measured in the app.

**A language picker in Settings (2026-11-10).** It writes the same `AppleLanguages` key as
iPhone Settings → NicFree → Language, so the two never disagree. iOS hides that row unless the
iPhone already has more than one language added, which is most people, so the app offers it
itself. The change shows on next launch; switching live would need every `String(localized:)`
and the layout direction swapped in place, and a half-switched screen is worse than a reopen.
The widget follows the iPhone's language.

**A guided 14-day plan of missions, different for every person (2026-11-13, rebuilt the same
day).** The tracker alone gave nobody a reason to open the app on an ordinary day, and a streak
would fix that by fear. The plan gives each day one mission: a small action done on screen in
about two minutes, not a page to read. Zain found the first version (a fixed order of reading
steps) too wordy and too samey, and asked for practical, research-backed, fully tailored plans.

What the research supports, and what each became (sources in `QuitPlan`'s header):
- Any coping at the moment of a craving predicts not using, physical coping most (Shiffman's
  temptation studies): every mission leaves them with something to *do*, and the coping plans go
  on the craving screen.
- If-then plans have a medium to large effect on health behaviour, and picking a ready-made one
  works about as well as writing it (Gollwitzer and Sheeran; alcohol trial): plans are chips
  first, own words second.
- A few minutes of exercise, even isometric, eases cravings for a while (Taylor, Ussher and
  Faulkner 2007; Ussher et al. 2013): "Squeeze it out", a 60-second guided squeeze timer.
- Urge surfing cut use even though urges stayed as strong (Bowen and Marlatt 2009): "Ride one
  wave", a 60-second animated wave.
- The not-a-puff rule beats cutting down, and the first two weeks predict the outcome (NCSCT
  briefing 11): day 1 is always "not one", committed with a press and hold.
- Time to first use after waking is the best single sign of dependence (Heaviness of Smoking
  Index): a new onboarding question. Early users get "Win the first ten minutes" by day 3.
- A tailored, interactive programme raised teen vaping quit rates from 28% to 38% (This is
  Quitting, JAMA 2024): tailoring and doing over reading.

How it's tailored (`QuitPlan`, pure and tested): a library of about 18 missions, each scored
against the profile (product, up to three moments, tried before and what got in the way, time to
first use, whether they spend money). Some only exist for some people: a line for when someone
offers (social moments), the munchies plan (got hungrier last time), the morning mission (first
use within the hour). The top 11 fill days 2 to 6 and 8 to 13. Each day takes the most important
mission whose deadline has come (clear out by day 2, morning by 3, the withdrawal curve by 4, the
wave by 5, the slip plan by 6), else the most important left, so the strongest land in the free
days and nothing arrives after it helps. Days 1, 7 and 14 are fixed. The plan is labelled "Built
around" their moments. Two onboarding taps were added for this (time to first use; what made it
hard last time, only after "Yes, I have"). Ids are stable, so ticks survive a change of moments.

Psychology, kept inside the rules: the finish button wakes only once the thing is done (a timer
run, a box ticked, a plan picked); their own words come back to them (coping plans and the note
on the craving screen, the slip plan right after logging a slip); missions are under two
minutes; nothing ever counts a missed mission and nothing is a streak. Health claims stay at the
conservative end (cravings pass in minutes; withdrawal usually peaks in the first days and eases
over two to four weeks).

**Only people within six days of their quit day get the plan (2026-11-13, widened from three on
2026-11-15).** It's about the first days. Someone who stopped a week or more ago would get "clear
it out" and "what's coming" long after they help. No second plan for them; they keep every tool
(craving screen, if-then plans in Settings). `QuitPlan.offersPlan`; `latestStart = 6`.

**The plan's days are saved, and a changed answer refills only the days ahead (2026-11-24).**
The plan used to be rebuilt from the answers every time it was read, so changing a moment in
Settings moved missions between days: a ticked one could jump ahead, today's could change, and
an if-then for a removed moment vanished. Now the day order is saved when the plan starts
(`Habit.planOrder`). A changed answer keeps every day already reached and every mission done,
and refills only the open days still ahead (`QuitPlan.replan`). Before the quit day nothing has
been reached, so only done missions stay put.

**A late start joins on its own day number (2026-11-15).** Someone who set up 5 days after quitting
lands on day 6, not day 1, so the plan matches their free-day total and day 7 and 14 fall on
their real week and fortnight (`QuitPlan.anchor`, `firstDay`). Their first three days from there
are free, and so is anything before it (the days they missed), so nothing is locked on day one.
The paywall only lists the plan for someone who has one: before this it promised it to people
past `latestStart` and to anyone after day 14, which was misleading.

**Days 1 to 3 of the plan are free; 4 to 14 come with the unlock (2026-11-13).** Zain chose this
over a fully paid or fully free plan, so the plan proves itself before it asks for money. The
tracker, craving flow and slip log stay free (rule 8 holds: one purchase). The price is unchanged
at 9.99 USD. The audit's idea of a higher price once the plan has proven itself is parked.

**A quit day can be ahead (2026-11-13).** Many people download before they stop. "A day coming up"
in onboarding takes a date up to 60 days out. `QuitStats.hasStarted` is false until then, so
free days, finished free days and the current run are all 0, and nothing is counted for days
before they stopped. Home says "Your quit day's coming up", the plan shows one getting-ready
step a day, and milestone notes move back by the days until the quit day. The plan's day 1 is
the quit day when it's ahead, and the day it was set up otherwise.

**The one onboarding permission is a toggle that starts off (2026-11-13).** The earlier call was
no permission at onboarding, because a cold refusal is permanent. The morning plan tip needs one
to reach people who never start a craving, so the last step has a toggle, off by default. The
system prompt appears only if they switch it on. Settings has the same toggle and time.
The tip is the step's title only, never mentions a step not done, and leaves out steps behind
the unlock until it's owned.

**The paywall opens with a fact about now (2026-11-13).** When weekly spend was given, it shows
"What it costs you now" as a yearly and monthly amount, and the plan leads the feature list.
It states what they spend today. It isn't a promise of savings and doesn't say what they'd lose.

**A card on Home replaces the full screen celebration (2026-11-13).** `Celebration.isEnabled`
stays off. Instead, when Home opens on a new day and the day before was free, a card says "Another
free day!" (or the milestone's title), with a quiet "Log a slip for yesterday" and a cross. It never
covers the screen, it needs yesterday to have been free, and it hides while the sprout is thirsty,
so it can't sit beside a slip.

**One tap to a craving from outside the app (2026-11-13).** `nicfree://craving` opens the
craving screen, from a Lock Screen widget (circular, rectangular, small) and a Control Centre
control. `StartCravingIntent` does the same from the Action Button, Siri and Shortcuts. All of
them set `LaunchRouter.pendingCraving`, which Home reads and clears. Cleared on onboarding, so a
shortcut used before there's a habit opens nothing. Siri phrases are English only for now.

**The days after the free ones are blurred, not hidden (2026-11-13).** Zain asked for everything
after day 3 to be blurred with a prompt to buy. The path shows them blurred under one "The rest of
your 14 days are part of the unlock" card (no numbers, because a late start's free days differ); a locked mission on Home opens the paywall.

**Locked History and Insights show crisp examples, not blurred data (2026-11-14).** The first try
(real charts drawn from made-up numbers, blurred, with a "Sample data" label) looked broken and
read as misleading to someone who had just opened the app. Zain asked for something that makes
the pages look full without that. What shipped is a hybrid, chosen from three mock-ups:
History shows a tidy example of what it holds (the year grid with two used days as clay squares,
a line that holds flat on a used day, a longest run), tagged "Example" in the header row. Insights
keeps the mystery: the bars are there but their names are "?", the clock is a dashed outline, the
average length is "–", because "what sets off *my* cravings" is the thing worth unlocking. Nothing
is anyone's data, so rule 4 is not in play. A pinned "See what unlocks" button sits under both
(`UnlockBar`). Not built: showing the person's own real numbers as a free taste (mock-up B), or a
line that carries on dashed to week 1, 2 and 4 (mock-up C); both stay options if conversion is low.

**Home's plan card opens only today's mission (2026-11-13).** Finishing or closing it goes straight
back to Home. "All 14 days" pushes the path for anyone who wants it. Settings opens the path.

**A slip can be logged for any day since the quit date (2026-11-13).** Zain: someone who downloads
after 14 days, with one used Tuesday, should be able to record it. The slip sheet has Today,
Yesterday and "Another day" (a calendar from the quit date to today).

**Not built, on purpose (2026-11-13).** A plan for people who joined before it existed
(they'd need the moments question first). A taper mode for people cutting down before stopping,
which conflicts with "a record only on used days" and needs a decision first. A supporter tip.
A higher price.

## Design

**Calm, not Kwit.** The references given were Kwit and QuitNow, both competitors. Kwit's
look is gradients, mascots and badge animations. An app that celebrates loudly has nothing
decent to say when things go wrong, and that is the day the product exists for. A calm
interface is the differentiation made visible.

**A slip is never red.** Red is alarm and alarm is shame. Used days are weathered clay, and
they differ in shape as well as tone so colour is never the only signal.

**Palette from the object the app is named after**: wet slate, lichen, clay. Cold blue
biased neutrals so a single green accent reads as chosen rather than decorative.

**The craving button is large, the slip link is small.** It should never be easier to record
giving in than to sit with it. Expressed in hierarchy, never in a sentence telling someone
off.

**One animation in the entire app**, the breathing circle, which is a paced exercise rather
than an ornament. No confetti, ever.

**The success haptic is never used for logging a slip.**

**Sprout replaced the calm look (2026-10-22).** The app is now bright, rounded and playful,
in the spirit of Duolingo: chunky buttons, stat chips, a mascot, a milestone path. The earlier
"calm, not Kwit" and "one animation only" decisions are superseded. What did not change is
every product rule in CLAUDE.md. Playful is fine; shaming is not.

~~**The mascot never wilts, frowns or reacts to a slip.**~~ Replaced on 2026-10-25 by "The
sprout reacts to a slip" below: it now gets thirsty, but still never loses a leaf. It gains
leaves as free days add up (1 leaf, 2 at 3 days, 3 at 7, 4 at 30).

**Borrowed from Duolingo: the fun. Not borrowed: the streak.** No streak counter, no streak
freeze, no "don't break it" copy. Every number on Home only grows: free days, cravings beaten,
money not spent. Used days stay clay rounded squares, never red, and differ in shape from
free circles.

**Home's free-day number is now a chip, not a giant hero.** The hero rule (cumulative, cannot
decrease) still holds, and the chip is first and labelled for VoiceOver as "Free days, all
time". Revisit if the number should be larger.

**Palette tokens keep their old names.** `ground`, `ink`, `accent`, `clay` and the rest
stayed so every screen restyled from `Theme.swift` alone. New tokens: `accentDeep`,
`onAccent`, `leaf`, `sky*`, `sun*`, `calm*`, `pot*`.

**Today counts as free until a slip is logged for it (2026-10-22).** A day with no record is
free, today included, so logging a slip today lowers the total by one. Zain chose to keep that
arithmetic and make the copy true instead: the slip confirmation says "Every free day you've
already had is still there", not "Your total is unchanged", which was false on the day it
mattered. Days already finished never lose their free status.

**No required check-in, but a catch-up when you come back (2026-10-23).** A day without a
record still counts as free, so missing a day is never a loss. Two additions close the gaps
Zain found in testing: when the app opens after one or more full days away it asks "Any
nicotine since <day>?" (All free / Yes, on some days, then pick the days), so forgotten slips
can be recorded; and an opt-in evening reminder, off by default, asks how the day went. It
never says "you have not logged".

**One product per person in v1 (2026-10-23).** Mixed use (cigarettes and vapes, pouches and
vapes) is real, but it moves to v1.1. The total is unaffected either way: a day is
nicotine-free or it is not.

**Friendly, simple copy (2026-10-23).** Zain asked for plain, warm, slightly playful words at
about a grade 8 reading level, with contractions everywhere ("That's it", not "That is
everything"). The banned words and the never-shame rule still apply.

**Cigarettes in onboarding; no refillable option (2026-10-23).** Cigarettes are counted per
day, like pouches. "Refillable, by the millilitre" confused people and is gone from
onboarding; the `millilitre` unit stays in the model so older data still reads.

**The amount question names the product (2026-10-23).** "Roughly how many disposables do you
use in a week?", not a generic "how much", so the second step reads as a follow-on.

**Custom triggers (2026-10-23).** "+ Something else" takes the person's own words, stored in
the same `triggerRaw` field as the listed triggers, so no migration was needed. Words typed
before come back as chips, matched without caring about case.

**A slip can be removed (2026-10-23).** Logged by mistake is common. "Remove this slip" deletes
the day record and the craving it wrote (the one that ended in use on that day), after a
confirm. Past slips open from History's Events. Editing a slip now also saves its trigger.

**A celebration for every finished free day (2026-10-23).** When Home opens on a new day, the
free days since the last celebration get a full screen moment: the sprout pops, leaves burst,
the total ticks up. Milestones get the milestone title and a bigger burst. Only finished days
count, never today, so a slip tonight can't follow a party this morning. Days away are
celebrated together, after the catch-up question. The first look after install or update only
sets the starting point. Reduce Motion gets the finished screen with no motion.

**The celebration is switched off for now (2026-10-23).** Someone opening the app to log a
slip would be greeted by a full screen "Another free day! Yay!", and the slip they came to log
is often last night's, the very day being celebrated. Zain chose to switch it off, not remove
it: `Celebration.isEnabled` is false, Home still tracks `lastCelebratedThrough`, and the
Settings preview buttons and UI tests still run it. Ideas if it comes back: celebrate inline on
Home rather than over it, and let a slip be logged for yesterday.

**The sprout reacts to a slip (2026-10-25).** Zain wanted the plant to carry emotional
weight: grow on free days, and visibly suffer when nicotine is used. Shame and lost leaves
were considered and turned down, because guilt after a lapse tends to turn one slip into
several (the abstinence violation effect) and a leaf that falls off is a streak reset with a
face. What shipped: the plant grows a little every free day (full size at 60) and gains
leaves at 3, 7 and 30; a slip today or yesterday makes it **thirsty** (leaves droop, colours
fade to olive, the smile turns down, and Home says "Your sprout's a bit thirsty. A free day
will perk it up."); a full free day restores it. It never loses a leaf or shrinks, because
the total never goes down. The thirsty colours are dry greens, never clay or red.

**Milestones count finished free days (2026-11-06).** Today is never included. A milestone is
announced at 10:00 the morning after its last free day ends, and a slip today moves every note
a day later. Before this, the 3-day note could arrive at 10:00 on day 3, after a slip not yet
logged, and a milestone ticked off in the morning could un-tick after an evening slip. The hero
number still counts today; milestones, Path, the sprout and the review prompt use finished days.

**A slip can be logged for yesterday (2026-11-06).** The slip sheet offers Today / Yesterday,
but not when it opens from "I used", which is always now.

**The sprout grows up (2026-11-06).** It changes at every milestone: leaves at 3 and 7, a bud at
14, a flower and rosy cheeks at 30, more flowers at 60 and 90, a painted pot at 180, gold at a
year. It's drawn from finished free days, so a slip today can't take anything away. A new stage
grows on screen the next time Home opens, with a swelling haptic that pops as it opens. Tapping
it pets it (a leafy rustle; a slow, soft bump when thirsty). Path shows the stage, the next one,
and "Watch it grow", which replays its life so far.

**Share cards, not social (2026-11-06).** A milestone or the total renders as a 1080 by 1350
image for the share sheet. Nothing is posted by the app.

**Review prompt after milestones of a week or more (2026-11-06)**, never with a slip today or
yesterday. The first look at Home only records where someone already is.
2026-11-29: it also waits while anything is open over Home (a craving from the Lock Screen, a
slip, any sheet), and the milestone is only marked as asked once the prompt is actually
requested. 1 and 3 days stay out: iOS shows it three times a year at most, and asking at 1, 3
and 7 would use all three in the first week.
2026-12-11 (Zain): it asks from day 3. With about 15 downloads a month most people never reach
day 7, so they were never asked. Day 1 still stays out. iOS's three-a-year cap means the asks
land on 3, 7 and 14, and 30 usually gets none.

**Widget reads a snapshot, never the store (2026-11-06).** Moving the SwiftData store into an
App Group container would be a migration, which rule 10 says not to risk for a widget.

## Technical

**No third party packages.** Avoids supply chain risk, keeps launch fast, removes third
party privacy manifest obligations, and earns a **Data Not Collected** badge on the listing
that almost nothing else in the category can show.

**Design tokens in Swift, not the asset catalog.** Version controlled, diffable, and both
themes are authored side by side rather than one being an inversion of the other.

**Pure types for every derived number.** Testable without a store. `QuitStats` and
`CravingInsights` are the pattern; feature code never does arithmetic.

**Enums persist as raw strings.** SwiftData stores `Codable` values as opaque blobs, unusable
in `#Predicate` and awkward to mirror through CloudKit.

**No `fatalError` on a failed model container.** The app's value is an accumulated record, so
a crash loop is the worst outcome: the user cannot even open the app to export. Falls back to
an in memory store.

**Migrations are additive only.** Kwit's angriest reviews are lost stats after sync and
version migrations. You cannot give someone their months back.

**Milestones rebuild rather than schedule once.** They count free days, not elapsed days, so
a slip moves the next one, and a local notification cannot re-evaluate itself on delivery.

**Notification permission asked after the first successful craving.** Asking at onboarding
trades a permanent refusal for a moment of convenience. (Exception since 2026-11-13: the morning
tip toggle on the last onboarding step, off by default, asks only if switched on.)

**A slip's trigger is stored as a `CravingEvent` with `resisted: false`**, not as a field on
`DayRecord`, so trigger analysis covers both outcomes rather than only the survived ones.

**The average hold excludes cravings that ended in use; the total hold includes them.**
Averaging in the failures drags the figure down exactly when it matters. Counting effort
regardless is what makes the total a second number that can only grow.

**One reason per craving session, not rotating.** Cycling text at someone trying to calm down
is noise.

**`DailyObservation`, not `Observation`.** `Observation` is a standard library module and
SwiftData's `@Model` macro expands to `Observation.Observable`. A type of that name anywhere
in the module breaks every `@Model` in the target, with errors pointing at generated files.

**`FlowLayout` has no initialiser parameters.** A `Layout` used as `FlowLayout { ... }`
becomes ambiguous against `callAsFunction` if it does.

**The slip sheet is raised from the craving cover's `onDismiss`.** Presenting a sheet while a
full screen cover is still animating away silently drops it.

## Commercial

**Free core with one purchase, no subscription.** The category is full of subscription traps
that reviewers openly resent, so honest pricing is a marketing position competitors cannot
copy without wrecking their own revenue. Recommended at 9.99 USD.

**The paywall appears once, at the end of onboarding (2026-11-06), never at launch or after a
slip. Since 2026-11-13 it opens on what they spend now and sells the plan first.** It used to be held back until someone had been in the app, to avoid asking before they
had seen anything. Zain moved it to the last step of onboarding: they've just seen
the plan their answers built (the sprout reveal until 2026-11-15) and it's the moment they've decided to stay. It's a full screen with a plain
"Not now" and a Close button, it's skipped for anyone who already owns the unlock, and the
habit is saved when it closes either way. After a slip it stays indefensible.

**Paid acquisition is closed.** Sunnyside and Reframe can outbid any keyword indefinitely.
The channels are organic long tail search and genuine community participation over months.

## 2026-12-13: unlock price is $19.99

Zain raised the one-time unlock from $9.99 to $19.99 (US), other storefronts auto-equalised. It
replaces the earlier $9.99 recommendation.
