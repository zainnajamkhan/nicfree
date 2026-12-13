# ASO review request: NicFree (current build, not the live App Store listing)

> **Snapshot from before 1.2 shipped (Nov 2026).** Since then 1.2 (build 6) is live with the
> guided plan, onboarding and craving shortcuts that this file lists as unreleased, and 1.3 changes
> the name, subtitle, keywords, description and price (`docs/LISTING.md`). Update the
> status sections before sending it to anyone.

You are an experienced App Store Optimization consultant. Review the app below as it is **now**
(version 1.1.1 build 5 plus unreleased work on the branch `feature/guided-plan`), not as the live
App Store listing shows it. Some of what follows is already live, some is shipped in the binary but
not yet reflected in the listing, and some is not released at all. I have marked which is which.

I want a blunt, specific review. Rank your recommendations by expected impact on **impressions,
product page conversion, and download-to-paid conversion**, and say what you would change first.
Where you are guessing because I haven't given a number, say so rather than inventing one.

## 1. What the app is

NicFree is an iOS app (iPhone and iPad, universal; iOS 26.0 minimum; Swift/SwiftUI; no third-party
packages) for quitting **nicotine pouches (Zyn-style), vapes and cigarettes**. Solo developer.
Bundle ID `com.zainnajamkhan.nicfree`. Price model: **free core app plus one non-consumable
purchase, $9.99 (US), no subscription.** Product ID `nicfree.unlock`, display name "Unlock NicFree".

### Positioning (the one sentence)
A quitting tracker that never punishes you for slipping, never asks you to check in, and cannot
lose your history.

### The product rules that make it different (these are the pitch)
1. **The hero number is cumulative lifetime free days and can never go down.** A slip adds a used
   day; it never removes a free one. There is no streak that resets to zero.
2. **No daily check-in.** Every day counts as free unless you log a slip. If you're away for days,
   the app asks once when you return. An evening check-in exists but is off by default.
3. **No shame.** Banned from all copy: fail, failed, broke, lost, streak, start over, relapse (as a
   verb). Slips are never red; used days are clay-coloured and a different shape.
4. **Private by design.** No account, no tracking, no analytics SDK, nothing leaves the iPhone.
   App Privacy label: Data Not Collected.
5. **No subscription, no community/chat, no ads.** The category's incumbents are disliked for
   subscription traps (Kwit), unmoderated chat (QuitNow) and wrong health claims.
6. **No health claim without a source**, at the conservative end of the range.
7. Local first, additive-only data migrations, so history is never lost (the category's angriest
   reviews are about lost stats after sync/updates).

### Features, by status

**Live in the App Store build (1.1.1, build 5):**
- Onboarding (seven steps): product (pouches first, then vape: disposables/pods, then cigarettes),
  amount and spend, craving moments, quit date and "tried before", reasons in the user's own words,
  a sprout-growing animation, a ready screen, then the paywall.
- Home: three stat chips (free days all time, cravings beaten, money saved), the **sprout** mascot
  that grows with every finished free day through stages (leaves, bud, flowers, golden bloom) and
  gets "thirsty" after a slip but never shrinks, a daily factual observation line, a week row, one
  big craving button, a small slip link.
- **Craving flow:** one tap, breathe with a circle, the user's own written reason on screen, a
  timer, then outcome ("It passed"). Cravings are logged so the app can show how long theirs last.
- Slip log: coarse intensity, trigger, optional note, for today or yesterday.
- Path tab: milestones at 1, 3, 7, 14, 30, 60, 90, 180 days and a year, with notifications and
  shareable milestone cards.
- History: year grid of free/used days, event list, total-over-time chart (**paid**).
- Insights: what sets cravings off, busiest hours, average craving length (**paid**).
- Free day celebration card, catch-up question after time away, optional evening check-in.
- Settings: reasons, quit date, weekly spend, notifications, language picker, support/privacy links.
- **Sprout widget** (free days and the sprout).
- Languages: English, Swedish, German, Spanish, French, Arabic (RTL), with an in-app language picker.
- Paywall: one price, restore button, "Not now", no countdown, no fake discount, no trial.
- In-app event for the Great American Smokeout (see Appendix A): "24-Hour Quit Challenge", Nov 19, 2026.

**Built, not yet on the store (uncommitted; planned for 1.1.2):**
- Lock Screen / Home Screen **Craving widget**, a **Control Centre control**, an **Action Button /
  Siri / Shortcuts** intent ("I'm having a craving in NicFree") and the `nicfree://` URL scheme, all
  opening straight onto the breathing exercise. Rationale: being on your phone is a top vaping
  trigger, so the craving tool has to be one tap away without finding the app.

**Also built on the unreleased branch `feature/guided-plan` (nothing committed yet):**
- Slip can now be logged for **any past day** since the quit date, not only today or yesterday.
- **A guided 14-day plan.** One two-minute mission a day, tailored from onboarding answers: product,
  how soon after waking the first use is, the up to three moments cravings hit (stress, coffee,
  drinking, phone, after meals, etc.), whether they've tried to quit before and what made it hard.
  About 17 mission types (clear it out, if-then plans per trigger, "win the first ten minutes", a
  60-second urge-surfing timer, a 60-second exercise burst, 4-4-6 breathing, "if one happens"
  slip plan, tell someone, say no, money goal, a note to your future self, and more). Based on
  published ideas (if-then plans, urge surfing, exercise easing cravings, the not-a-puff rule).
  Days 1 to 3 are free; the rest come with the unlock. Only people within six days of their quit
  day get a plan; others keep every other tool.
- Rebuilt onboarding: nine screens, one question each, ending on "Here's your plan" built from the
  answers, with an optional morning-tip notification toggle (off by default).
- **Locked History and Insights show crisp, clearly labelled "Example" previews** with an unlock
  button instead of empty screens.
- Optional morning plan tip notifications.
- Paywall copy now only mentions the plan to people who actually have one.

**On the later list (not built):** Apple Watch, Live Activity, iCloud sync, export, more than one
product per person, an optional supporter tip, possibly a higher price once the plan is established.

### What the paid unlock contains
- Today (live build): **Insights and the full History**. IAP description "Insights and your full
  history, for good."
- With the unreleased branch: **plus plan days 4 to 14** (days 1 to 3 free). **The IAP name,
  description, screenshots and listing text do not mention the plan yet.**

## 2. Current listing (English, the draft that is live or next to go live)

| Field | Limit | Value | Count |
|---|---|---|---|
| Name | 30 | NicFree: Quit Vape & Pouches | 28 |
| Subtitle | 30 | Nicotine & vaping tracker | 25 |
| Keywords | 100 | `free,counter,smoking,cigarette,snus,pouch,tobacco,cessation,stop,habit,sober,craving,saved,puff,log` | 99 |
| Promotional text | 170 | Now in English, Svenska, Deutsch, Español, Français and العربية. Your free days only ever add up, and a slip never wipes them out. One purchase, no subscription. | 161 |

Rules I've applied: Apple indexes name, subtitle and keywords together so no word repeats across
them; **"Zyn" is a trademark and is kept out of English fields** (it appears in some localized
names/subtitles, see Appendix A); keywords for products the app doesn't support ("dip", "chew")
were removed to avoid guideline 2.3.7 problems.

Full English description, the localized names/subtitles/keywords/promotional text/descriptions for
Swedish, German, Spanish (Mexico and Spain), French and Arabic, the IAP fields, App Review notes
and the in-app event are all in **Appendix A, verbatim**.

### Screenshots and video (English captions over the English app, reused in every locale)
Seven iPhone 6.9" frames (also rendered at 6.3"), iPad 13" frames, plus a 16-second App Preview
video and a 6-second teaser. Caption headline then subline, in the order they're built:
1. **Quit Zyn & nicotine pouches.** Vapes and cigarettes too. Every free day counts, forever.
2. **Ride out the craving.** Breathe with the circle, with your own reason on screen.
3. **One purchase. No subscription.** The core app is free. Everything stays on your phone.
4. **Slipped? Free days stay.** A slip adds a used day. It never takes the ones you've had.
5. **Grow a sprout, bloom by bloom.** New leaves, a bud, then flowers. It never loses one.
6. **Hit a milestone? Share it.** A card for every milestone, made to send to a friend.
7. **Know your triggers.** See what sets off your cravings, and when they show up.
(Please check the actual frame order in the images I send. The captions above come from the
source file, not from the upload order. **None of the screenshots show the guided plan, the
Lock Screen craving widget, Control Centre or Action Button**, which are the newest and arguably
strongest features.)

Other store facts: support URL and privacy policy URL are live on a public GitHub Pages site.
Export compliance is set to no non-exempt encryption. I do not have the resulting age rating or
the primary/secondary category recorded in this file (see section 4).

## 3. Market and competitor context

Research done before building, from App Store autocomplete, top-10 results and review analysis.
Treat numbers as a snapshot from October to November 2026.

- Incumbents and what they're disliked for: **Kwit** (4.5M users, levels/badges/streak, three-day trial
  that converts to an annual charge, lost stats after sync), **QuitNow** (unmoderated chat,
  wrong health claims), **Smoke Free** (tiered Pro, subscriptions, a $49.99 "money back guarantee"
  tier), **QuitVape** ($4.99/mo, $29.99/yr), **I Am Sober** ($17.99 to $39.99/yr, $64.99
  lifetime), **QuitSure** (paid programme), and a wave of small pouch apps (PouchLess, Pouchly,
  Pouched, NOBUZZ, Velm, Quitory) mostly on weekly or annual subscriptions, with lifetime options
  from $9.99 to $149.99 clustering at $35 to $60.
- Several 2026 entrants (QuitSmoke Coach, QuitMate, Streaks: Sober Day Tracker) advertise
  shame-free relapse handling, but in every case the streak still resets. None made a cumulative
  number the hero, none removed the daily check-in.
- Findings I used: "nicotine pouch" and "quit zyn" had no established app on the store (the biggest
  real pouch app had about 420 ratings); "vape tracker" is winnable; "quit vaping" and "quit
  smoking" are crowded so I didn't lead with them. Apple suppresses autocomplete for "nicotine",
  so its demand can't be read from suggestions. Sunnyside and Reframe can outbid any paid keyword,
  so **paid acquisition is closed**; channels are organic App Store search and genuine participation
  in quit communities (r/stopsmoking about 193k members) with no promotional posts.
- Keyword research data is in **Appendix B**.

## 4. Metrics

**I have no analytics in the app by design**, so I can't give you in-app funnel or retention numbers.
The only real data is in App Store Connect and I have not pasted it into this file. **Please treat
all of these as unknown unless I've filled them in below, and tell me which ones you'd need.**

- Impressions (last 30 / 90 days): [FILL IN]
- Product page views: [FILL IN]
- Conversion rate (impressions to downloads; page views to downloads): [FILL IN]
- Downloads / first-time downloads by territory: [FILL IN]
- Paid unlock conversions (and proceeds): [FILL IN]
- Ratings count and average, by territory: [FILL IN]
- Current search rankings for target keywords (vape tracker, quit vaping, quit zyn, nicotine
  pouch tracker, smoking tracker, cigarette counter): [FILL IN]
- Search terms driving impressions (App Store Connect keyword report): [FILL IN]
- App Store category (primary / secondary) and resulting age rating: [FILL IN]
- Release date of 1.0 and of 1.1.1: [FILL IN]
- Any Product Page Optimization or custom product page experiments run: [FILL IN. I recently looked at PPO for the first time and have not run one]

## 5. Constraints on any recommendation (please respect these)

- No health claims that aren't sourced and conservative. No medical claims at all in the listing.
- No "streak", "fail", "lost", "start over" in any copy. Tone is simple, friendly, grade-8 words,
  contractions, a little playful, never shaming.
- No fake urgency, countdowns or discounts, no subscription, no trial that becomes a subscription.
- "Zyn" and "Great American Smokeout" are third-party trademarks: no use of them in the
  subtitle/keywords (English) or in the event text.
- Keywords must be for things the app really does (guideline 2.3.7).
- Every new string must work in six languages (English, Swedish, German, Spanish, French, Arabic).
- Solo developer: favour changes I can make in an afternoon over a re-brand.

## 6. What I want back

1. **A teardown of the current English listing:** name, subtitle, keywords, promotional text,
   description, IAP name/description, screenshots (order, captions, what's missing), video. For
   each: keep, change or cut, with the replacement text and its character count.
2. **Keyword strategy:** am I spending the 160 indexed characters (name + subtitle + keywords)
   well? Which terms would you add, drop or move, in English and in each localization? Flag
   anything wrong in the localized fields (for example "Zyn" in localized names and subtitles, risk
   of rejection, or words I've repeated).
3. **Positioning on the page:** is "no streak, free days only go up" communicated fast enough in the
   first two screenshots and the first lines? Does leading with "Quit Zyn & nicotine pouches" fit
   the name "Quit Vape & Pouches"?
4. **Screenshots and video:** what order and captions would you use, and which of the new
   features (14-day plan, Lock Screen/Control Centre/Action Button craving tools, locked-screen
   examples) should become screenshots and what should the captions say?
5. **Conversion to paid:** the price ($9.99 one-time vs the audit suggestion of $14.99 to $19.99
   once the plan is in), what the free tier should show on the page, and whether the listing
   promises the right things about the unlock now that the plan exists.
6. **Localization:** priority territories and languages beyond the six, and whether the
   Spanish (Mexico vs Spain) and French (France vs Canada) splits are right.
7. **The 24-Hour Quit Challenge in-app event:** is the card and copy good, and should I plan more
   events (New Year, Dry January, Quit Smoking Day)?
8. **What to test first,** as a prioritized experiment list (Product Page Optimization and
   custom product pages), with the hypothesis, the variant and how long to run it.
9. **What data you'd need from me** that I've left blank in section 4, in order of importance.
10. **Risks:** anything likely to cause rejection, limited search visibility, or an Apple health /
    tobacco-category flag.

If something here contradicts itself or looks wrong, say so rather than guessing.

---

# Appendix A: `docs/LISTING.md` (verbatim)

Note: this is the listing source of truth. Its English description and IAP copy pre-date the guided plan,
the Lock Screen / Control Centre / Action Button craving tools and the rebuilt onboarding.

# App Store listing (draft for Zain to approve)

Character counts checked against Apple's limits on 2026-10-22. Subtitle and keywords revised
2026-10-26 from App Store autocomplete and top-10 competition data
(`~/Desktop/Non-Work/app-keyword-research/nicfree_results.csv`). Combinations they cover:
vape tracker, quit vaping tracker, quit vape free, quit vaping counter, quit nicotine,
smoking tracker, cigarette counter, puff log. Apple suppresses autocomplete for "nicotine",
so its demand can't be read from suggestions; "quit nicotine" has 5 weak apps in its top 10.

| Field | Limit | Draft | Count |
|---|---|---|---|
| Name | 30 | NicFree: Quit Vape & Pouches | 28 |
| Subtitle | 30 | Nicotine & vaping tracker | 25 |
| Keywords | 100 | `free,counter,smoking,cigarette,snus,pouch,tobacco,cessation,stop,habit,sober,craving,saved,puff,log` | 99 |
| Promotional text | 170 | Your free days only ever add up. A slip never wipes them out. One purchase, no subscription, and nothing leaves your iPhone. | 124 |

Apple indexes the name, subtitle and keywords together, so no word appears twice across
them. "Zyn" is a trademark and stays out of every field. "dip" and "chew" were dropped on
2026-10-25: the app doesn't support those products, and keywords for things an app doesn't do
can be rejected under guideline 2.3.7.

## Description

*Promotional text for the 1.1.1 launch, changeable any time without review (161/170):* Now in English, Svenska, Deutsch, Español, Français and العربية. Your free days only ever add up, and a slip never wipes them out. One purchase, no subscription.


Quit vaping, nicotine pouches or cigarettes without the guilt trip.

Most quit apps count a streak, and a streak resets to zero the moment you slip. NicFree
counts your free days instead. That number only ever goes up. A slip adds a used day; it
never takes your free days away.

WHEN A CRAVING HITS
Tap one button. Breathe with the circle, see the reason you wrote in your own words, and
watch the timer. Most cravings pass in minutes, and NicFree shows you how long yours
actually last.

WATCH IT ADD UP
• Free days, cravings beaten, and money saved, all on one screen
• A sprout that grows with every free day, and gets a little thirsty after a slip
• A milestone path: 1 day, 3, 7, 14, 30, 60, 90, 180, a year

NOTHING TO KEEP UP WITH
Every day counts as free unless you log a slip. Away for a few days? NicFree asks once
about them when you're back. An evening check-in is there if you want one, off unless you
turn it on.

PRIVATE BY DESIGN
No account. No tracking. No data collected. Everything stays on your iPhone.

ONE PURCHASE, NO SUBSCRIPTION
The core app is free. One purchase unlocks Insights (what sets your cravings off, when
they come, how long they last) and your full history.

IN YOUR LANGUAGE
NicFree is in English, Svenska, Deutsch, Español, Français and العربية. Switch any time in the app's Settings, without changing your iPhone's language.

NicFree is not a medical device and does not give medical advice. If you are worried
about nicotine withdrawal, talk to a doctor or pharmacist.

## In-app purchase

| Field | Limit | Value |
|---|---|---|
| Type | | Non-consumable |
| Reference name | 64 | NicFree Unlock |
| Product ID | | `nicfree.unlock` (must match `PurchaseStore.unlockID`) |
| Price | | $9.99 (US), other storefronts auto-equalised |
| Display name | 30 | Unlock NicFree (14) |
| Description | 45 | Insights and your full history, for good. (41) |
| Review screenshot | | The paywall: History tab → Unlock, on the 6.9" simulator |

## App Review notes

No account or sign-in. The free app is fully usable. The one purchase (`nicfree.unlock`)
unlocks Insights and full History; both tabs show an Unlock button, and the paywall has
Restore purchase. NicFree helps people stop using nicotine. It does not sell or promote
nicotine products, and it gives no medical advice.

## Still needed from Zain

- Approve or edit the copy above
- Support URL: https://zainnajamkhan.github.io/nicfree-site/ (live)
- Privacy policy URL: https://zainnajamkhan.github.io/nicfree-site/privacy.html (live)
- Screenshots: 6.9" iPhone and 13" iPad, both required since the app is universal
- Age rating questionnaire: answer honestly about tobacco references

## Localized listings (added 2026-11-09, ship with the app's translations)

The app ships in Swedish, German, Spanish, French and Arabic from 1.1.1. Each App Store
localization below needs the same screenshots for now (English captions over the English
app is acceptable; localized captions are a later pass). Counts checked; no word repeats
across a locale's name, subtitle and keywords. "Zyn" appears in names only, never in keywords.

| Locale | Name (30) | Subtitle (30) | Keywords (100) |
|---|---|---|---|
| Swedish | NicFree: Sluta snusa & vejpa | Zyn, vitt snus & nikotinpåsar | `nikotin,påse,vape,röka,cigarett,sug,räknare,fri,abstinens,nikotinfri,dagar,snusfri,e-cigg,portion` |
| German | NicFree: Zyn & Vape aufhören | Nikotinbeutel & Snus Tracker | `rauchfrei,nikotin,dampfen,e-zigarette,rauchen,verlangen,zähler,entzug,frei,beutel,pouch,stopp,tage` |
| Spanish (Mexico) | NicFree: Deja el Vape y Zyn | Bolsitas de nicotina y vapeo | `vapear,dejar,fumar,bolsas,cigarro,tabaco,antojo,contador,snus,pod,libre,adicción,días,sin` |
| Spanish (Spain) | NicFree: Deja el vapeo y Zyn | Bolsas de nicotina y vapers | `vapear,dejar,fumar,bolsitas,cigarrillo,tabaco,ansiedad,contador,snus,pod,libre,adicción,días` |
| French (France, also Canada) | NicFree: Arrêter Zyn et Vape | Sachets de nicotine & puff | `vapoter,cigarette,tabac,sachet,snus,envie,compteur,sevrage,fumer,libre,jours,arrêt,pouch` |
| Arabic | NicFree: الإقلاع عن الفيب | أكياس النيكوتين والسجائر | `تدخين,نيكوتين,ترك,اقلاع,رغبة,عداد,سنوس,سحبة,فيبات,بدون,أيام,إدمان,سيجارة` |

### Promotional text (170)

- **Swedish:** Varje fri dag räknas, och ett snedsteg tar aldrig bort dem. Låt din planta växa, stå emot suget och håll allt privat i mobilen. Inget konto, ingen prenumeration.
- **German:** Jeder freie Tag zählt, und ein Ausrutscher nimmt dir keinen weg. Lass dein Pflänzchen wachsen, steh Verlangen durch, alles bleibt privat. Kein Konto, kein Abo.
- **Spanish:** Cada día sin nicotina cuenta, y un desliz nunca te lo quita. Haz crecer tu brote, supera los antojos y todo queda en tu teléfono. Sin cuenta, sin suscripción.
- **French:** Chaque jour sans nicotine compte, et un écart ne te l’enlève jamais. Fais grandir ta pousse, surmonte tes envies, tout reste sur ton téléphone. Sans abonnement.
- **Arabic:** كل يوم بلا نيكوتين يُحسب، والزلة لا تأخذه منك أبدًا. اجعل نبتتك تكبر، وتجاوز رغباتك، وكل شيء يبقى على هاتفك. بلا حساب، بلا اشتراك.

### Description

**Swedish**

Sluta med Zyn, nikotinpåsar, vape eller cigaretter, utan skuldkänslor.

De flesta appar räknar en svit som nollställs när du snubblar. NicFree räknar dina fria dagar i stället, och den siffran går bara uppåt. Ett snedsteg lägger till en dag med nikotin. Det tar aldrig bort dina fria dagar.

NÄR SUGET KOMMER
Tryck på en knapp. Andas med cirkeln, se din egen anledning och följ timern. De flesta sug går över på några minuter.

SE DET VÄXA
• Fria dagar, sug du stått emot och sparade pengar på en skärm
• En planta som växer för varje fri dag
• Milstolpar: 1 dag, 3, 7, 14, 30, 60, 90, 180, ett år

PRIVAT
Inget konto. Ingen spårning. Allt stannar på din iPhone.

ETT KÖP, INGEN PRENUMERATION
Grundappen är gratis. Ett köp låser upp Insikter och hela din historik.

PÅ DITT SPRÅK
NicFree finns på svenska, engelska, tyska, spanska, franska och arabiska. Byt när du vill i appens inställningar, utan att ändra språket på din iPhone.

NicFree är ingen medicinteknisk produkt och ger inga medicinska råd.

**German**

Hör mit Zyn, Nikotinbeuteln, Vapes oder Zigaretten auf, ohne schlechtes Gewissen.

Die meisten Apps zählen eine Serie, die bei einem Ausrutscher auf null fällt. NicFree zählt stattdessen deine freien Tage, und diese Zahl geht nur nach oben. Ein Ausrutscher fügt einen Tag mit Nikotin hinzu. Deine freien Tage nimmt er dir nie.

WENN DAS VERLANGEN KOMMT
Ein Tipp genügt. Atme mit dem Kreis, sieh deinen eigenen Grund und behalte den Timer im Blick. Das meiste Verlangen ist nach ein paar Minuten vorbei.

SIEH, WIE ES WÄCHST
• Freie Tage, ausgehaltenes Verlangen und gespartes Geld auf einen Blick
• Ein Pflänzchen, das mit jedem freien Tag wächst
• Meilensteine: 1 Tag, 3, 7, 14, 30, 60, 90, 180, ein Jahr

PRIVAT
Kein Konto. Kein Tracking. Alles bleibt auf deinem iPhone.

EIN KAUF, KEIN ABO
Die App ist kostenlos. Ein Kauf schaltet Einblicke und deinen ganzen Verlauf frei.

IN DEINER SPRACHE
NicFree gibt es auf Deutsch, Englisch, Schwedisch, Spanisch, Französisch und Arabisch. Wechsle jederzeit in den Einstellungen der App, ohne die Sprache deines iPhones zu ändern.

NicFree ist kein Medizinprodukt und gibt keinen medizinischen Rat.

**Spanish**

Deja Zyn, las bolsitas de nicotina, el vape o el cigarro, sin culpa.

La mayoría de las apps cuentan días seguidos y vuelven a cero con un desliz. NicFree cuenta tus días sin nicotina, y ese número solo sube. Un desliz suma un día con nicotina. Nunca te quita tus días sin nicotina.

CUANDO LLEGA UN ANTOJO
Toca un botón. Respira con el círculo, mira tu propia razón y sigue el temporizador. La mayoría de los antojos pasan en minutos.

MÍRALO CRECER
• Días sin nicotina, antojos superados y dinero ahorrado en una sola pantalla
• Un brote que crece con cada día sin nicotina
• Logros: 1 día, 3, 7, 14, 30, 60, 90, 180, un año

PRIVADO
Sin cuenta. Sin rastreo. Todo se queda en tu iPhone.

UN SOLO PAGO, SIN SUSCRIPCIÓN
La app es gratis. Un pago desbloquea Análisis y tu historial completo.

EN TU IDIOMA
NicFree está en español, inglés, sueco, alemán, francés y árabe. Cámbialo cuando quieras en los ajustes de la app, sin cambiar el idioma de tu iPhone.

NicFree no es un dispositivo médico y no da consejos médicos.

**French**

Arrête Zyn, les sachets de nicotine, la vape ou la cigarette, sans culpabiliser.

La plupart des apps comptent des jours d’affilée qui retombent à zéro au moindre écart. NicFree compte tes jours sans nicotine, et ce nombre ne fait que monter. Un écart ajoute un jour avec nicotine. Il ne t’enlève jamais tes jours sans nicotine.

QUAND UNE ENVIE ARRIVE
Touche un bouton. Respire avec le cercle, relis ta propre raison et suis le minuteur. La plupart des envies passent en quelques minutes.

REGARDE-LE GRANDIR
• Jours sans nicotine, envies surmontées et argent économisé sur un seul écran
• Une pousse qui grandit à chaque jour sans nicotine
• Étapes : 1 jour, 3, 7, 14, 30, 60, 90, 180, un an

PRIVÉ
Pas de compte. Pas de suivi. Tout reste sur ton iPhone.

UN SEUL ACHAT, SANS ABONNEMENT
L’app est gratuite. Un achat débloque les Analyses et tout ton historique.

DANS TA LANGUE
NicFree existe en français, anglais, suédois, allemand, espagnol et arabe. Change quand tu veux dans les réglages de l’app, sans changer la langue de ton iPhone.

NicFree n’est pas un dispositif médical et ne donne pas de conseils médicaux.

**Arabic**

توقف عن Zyn وأكياس النيكوتين والفيب والسجائر، دون شعور بالذنب.

معظم التطبيقات تعدّ أيامًا متتالية تعود إلى الصفر عند أول زلة. NicFree يعدّ أيامك بلا نيكوتين، وهذا الرقم يزيد فقط. الزلة تضيف يومًا مع نيكوتين، ولا تأخذ منك أيامك بلا نيكوتين أبدًا.

عندما تأتي الرغبة
اضغط زرًا واحدًا. تنفّس مع الدائرة، واقرأ سببك بكلماتك، وتابع المؤقت. معظم الرغبات تمرّ خلال دقائق.

شاهده يكبر
• الأيام بلا نيكوتين، والرغبات التي تجاوزتها، والمال الموفَّر في شاشة واحدة
• نبتة تكبر مع كل يوم بلا نيكوتين
• محطات: يوم، 3، 7، 14، 30، 60، 90، 180، سنة

خاص
لا حساب. لا تتبع. كل شيء يبقى على الـ iPhone.

شراء واحد، بلا اشتراك
التطبيق مجاني. شراء واحد يفتح الرؤى وسجلك الكامل.

بلغتك
NicFree متوفر بالعربية والإنجليزية والسويدية والألمانية والإسبانية والفرنسية. غيّر اللغة متى شئت من إعدادات التطبيق، دون تغيير لغة iPhone.

NicFree ليس جهازًا طبيًا ولا يقدّم نصائح طبية.

## In-app event: 24-Hour Quit Challenge (Nov 19, 2026)

Timed to the Great American Smokeout. The name is the American Cancer Society's trademark,
so it stays out of the event text. Media: `screenshots/event/` (rendered from
`screenshots/source/event.html`).

| Field | Limit | Value |
|---|---|---|
| Reference name | 64 | NicFree 24-Hour Quit Challenge Nov 2026 |
| Event name | 30 | 24-Hour Quit Challenge (22) |
| Short description | 50 | Go one full day nicotine-free on Nov 19. (40) |
| Long description | 120 | Nov 19 is the day the US quits together. Go 24 hours without Zyn, vapes or cigarettes. One tap helps with each craving. (119) |
| Badge | | Challenge |
| Purpose | | Attract new users |
| Event start / end | | Nov 19 12:00 AM to Nov 20 3:00 AM, US Eastern, so the whole Pacific day is covered |
| Publish start | | As soon as it's approved (up to 14 days before the start) |
| Priority | | High |
| In-app purchase required | | No |
| Deep link | | `nicfree://challenge`. The scheme ships in 1.1.2 (build 6), not 1.1.1 |
| Card media | | `event-card-1920x1080.png` |
| Details media | | `event-detail-1080x1920.png` |


---

# Appendix B: keyword research (top 70 rows by score)

Collected from App Store search and top-10 results for the seed words zyn, vape, pouch,
cigarette, puff, craving, quit, smoke free, etc. Columns: keyword; score (a composite from my research script, higher is better); demand_proof (a relative search-demand signal from autocomplete
and related results, not a real volume); weak_slots (how many of the top 10 results are weak
competitors); title_match (how many top-10 apps have it in the title); median_ratings and avg_stars
of those top-10 apps; ac_rank (autocomplete position, lower is better); top_app (the #1 result).

keyword,score,demand_proof,weak_slots,title_match,median_ratings,avg_stars,ac_rank,top_app
zyn tracker,8.75,189673,9,1,8,4.62,6,Pouch Buddy Nicotine Tracking
cigarette counter tracker,8.59,11443,9,1,28,4.63,7,Cigarette Counter Tracker
vape game,8.48,90158,8,0,800,3.74,7,iSmoke Weed HD - Colorado Edition
cigarette tracker app,8.21,57279,8,1,14,4.31,3,Smoking-Log
craving sandwich runner game,8.1,136392,9,1,1180,4.4,11,Craving Sandwich Runner Game
puff log,8.1,207263,9,1,2,4.51,11,Puff Log
pooch a,8.0,53774,8,0,67,4.07,11,Weather Puppy Forecast + Radar
vape simulator,7.98,87250,7,0,437,4.16,3,Avoid Smoking
cigarette lighter,7.97,4612,8,0,16,4.29,6,Lighter Simulator Concert Mode
vape tracker,7.43,189673,7,1,30,4.21,1,Puff Count: Quit Vaping Now
zyn pro app,7.2,30494,8,1,135,3.85,11,ZYN Pro App
quit vape free,7.08,11661,6,0,285,4.68,1,Escape the Vape - Quit Vaping
cigarette simulator,7.08,30922,6,0,3776,4.42,1,Avoid Smoking
cigarette counter,7.04,57279,8,2,28,4.63,5,Smoking-Log
puffco connect app,6.84,29636798,6,0,26,4.3,3,Path Browser
vape,6.72,87250,6,0,2498,4.2,4,Non-Smoking Smoke Breaks
craving crush,6.4,14731,8,2,533,4.72,12,Craving Crush
pouch room,6.3,304240,7,1,5,3.76,11,Pouch Room
craving halal to go,6.3,49171,7,1,60,4.52,11,Craving Halal To Go
craving smasher,6.3,109286,7,1,176,4.32,12,Craving Smasher
quit kratom,6.3,5791,7,1,5,4.87,11,KratomFree: Quit Kratom
puff pass,6.3,5334,7,1,486,4.35,11,puff pass
my last cigarette timer,6.3,13626,7,1,1383,4.6,14,My last Cigarette Timer
cigarette,6.27,11443,7,2,199,4.4,4,Avoid Smoking
fake vape app,6.0,87250,6,0,5341,4.05,11,Avoid Smoking
vape hit counter,6.0,189673,6,0,329,4.68,11,Puff Count: Quit Vaping Now
vape n pod trick simulator,6.0,90158,6,0,3776,4.28,11,iSmoke Weed HD - Colorado Edition
zyn word,6.0,1140366,6,0,269991,4.64,11,Zen Word® - Relax Puzzle Game
cigarette app,6.0,57279,6,0,3776,4.44,11,Avoid Smoking
quit vaping counter,5.83,19566,6,1,219,4.63,6,Puffless - Quit Vaping
quit vape less,5.83,13626,6,1,219,4.52,6,Quit Vape Less
no vape tracker,5.8,189673,5,0,1017,4.78,2,No Vape Today
smoking tracker free,5.8,57279,5,0,305,4.51,2,Smoke Free - Quit Smoking Now
smoking tracker,5.66,189673,6,2,68,4.64,1,Smoke Free - Quit Smoking Now
quit vaping tracker free,5.6,57279,5,0,1115,4.69,4,Vape Free: Quit Tracker
smoke free tracker,5.6,189673,5,0,517,4.78,4,Smoke Free - Quit Smoking Now
vape quitting tracker,5.4,19566,6,1,183,4.33,11,Quit Vaping
vape count,5.4,19566,6,1,51,4.6,12,Puff Count: Quit Vaping Now
quit smoking - don't smoke,5.4,13626,6,1,847,4.15,11,Quit Smoking - I Don't Smoke
smoke free forever,5.4,57279,6,1,1931,4.59,11,Smoke Free Forever
pouch loyalty,5.4,56868,6,1,780,4.2,11,Pouch Loyalty
cigarette count,5.4,5510,9,4,22,4.29,15,Cigarette Count
time smoke free,5.2,189673,5,0,1427,4.79,8,Smoke Free - Quit Smoking Now
free stop smoking tracker,5.1,57279,5,0,620,4.71,9,Smoke Free - Quit Smoking Now
vape escape,5.0,119565,5,0,1941,4.63,11,Escape the Vape - Quit Vaping
vape prank,5.0,150487,5,0,30816,4.64,11,iBeer - Drink from your phone
vape app,5.0,87250,5,0,3776,4.12,12,Non-Smoking Smoke Breaks
puff count,4.99,11661,8,4,18,4.67,8,Puff Count: Quit Vaping Now
vape counter,4.9,19566,7,3,13,4.6,10,Puff Count: Quit Vaping Now
zyn,4.87,11137561,7,4,21,4.18,2,iZyns
quit gambling,4.8,189673,8,4,93,4.77,11,Quit Gambling: Bet Breaker
vape delivery,4.64,4856868,4,0,168126,4.58,2,Gopuff - Grocery Delivery
quit vaping free,4.56,57279,4,0,637,4.67,3,Escape the Vape - Quit Vaping
quit vaping now - vapefree,4.5,13626,5,1,526,4.58,12,Quit Vaping Now - VapeFree
quit smoking - pro,4.5,13626,5,1,955,4.56,11,Quit Smoking - Pro
smoke-free day counter,4.5,189673,5,1,452,4.73,12,Smoke-Free Day Counter
puff fish,4.5,387764,5,1,6878,4.74,11,Puff Fish
quit smoking tracker - coach,4.5,13626,5,1,1224,4.58,11,Quit Smoking Tracker - Coach
quit smoking tracker - smoki,4.5,13626,5,1,2294,4.48,12,Quit Smoking --~ Smoke Free
free quit vaping app,4.4,57279,4,0,637,4.73,5,Escape the Vape - Quit Vaping
quit smoking tracker nicotina,4.4,57279,4,0,7050,4.67,5,Smoke Free - Quit Smoking Now
smoke free weed,4.4,297384,4,0,5025,4.61,5,Grounded: Quit Weed Smoking
quit vaping tracker,4.25,189673,4,1,2299,4.72,1,Smoke Free - Quit Smoking Now
cigarette quit,4.08,57279,4,0,2177,4.67,9,Smoke Free - Quit Smoking Now
quit smoking weed,4.03,189673,4,1,2585,4.79,4,Grounded: Quit Weed Smoking
vape free tracker,4.0,189673,4,0,6692,4.7,11,I Am Sober
nicotine g,4.0,57279,4,0,1754,4.38,11,Smoke Free - Quit Smoking Now
quit it,4.0,189673,5,2,1469,4.75,11,Quit it: Gambling Blocker
quit nic,4.0,189673,4,0,6801,4.84,11,Days Since: Quit Habit Tracker
puff dispensary,4.0,297384,4,0,3031,4.85,11,PUFF Bucks
