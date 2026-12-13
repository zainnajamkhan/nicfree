# ASO drafts, 2026-11-29

> **Decided 2026-12-13:** Zain picked the proposal at the bottom of this file. Its English name,
> subtitle and keywords, plus the es-MX keywords below, are saved in the 1.3 draft. `docs/LISTING.md`
> has the current fields; the en-US table below is history. Compare search impressions per day
> two to four weeks after 1.3 is live.

No `fastlane/metadata` in the repo, so the drafts live here. The live fields and their history
are in `docs/LISTING.md`; once these are pasted into App Store Connect, move them there.

**Why now:** App Store Connect, Aug 30 to Nov 27: 202 search impressions, 45 page views, 8
downloads. The listing converts well and visibility is the limit, so the job is to rank for more
terms. Product page and screenshots stay as they are.

## Rules these follow

- Apple indexes name, subtitle and keywords together. A word in one field is wasted in another.
- Singular forms only, comma separated, no spaces. Apple matches the plural itself.
- Title words are already indexed: **nicfree, quit, vape, pouches**. So `pouch` and `quit` are out.
- No trademarks (no Zyn, Juul, Elf Bar, competitor names) in subtitle or keywords.
- Nothing the app doesn't do (guideline 2.3.7): no dip, chew, hookah.
- The US store also indexes the **es-MX** fields, so en-US and es-MX share no words.

## en-US

| Field | Limit | Draft | Count |
|---|---|---|---|
| Name | 30 | NicFree: Quit Vape & Pouches (unchanged) | 28 |
| Subtitle | 30 | Nicotine & vaping tracker (unchanged) | 25 |
| Keywords | 100 | `withdrawal,craving,smoking,cigarette,counter,free,day,money,saved,habit,stop,tobacco,snus,puff,sober` | 100 |

**Subtitle: keep it.** It already covers *nicotine*, *vaping* and *tracker*, which are three of the
themes, and the page converts. An alternative to test only if impressions stay flat after the
keyword change: `Nicotine-free days & cravings` (29). It loses *vaping* and *tracker*, and
*craving* would then come out of the keywords.

**Keywords, against the current field**
(`free,counter,smoking,cigarette,snus,pouch,tobacco,cessation,stop,habit,sober,craving,saved,puff,log`):

| Added | Why |
|---|---|
| `withdrawal` | "nicotine withdrawal" is a real search, and the app has craving tools |
| `money` | with `saved`, covers "money saved" |
| `day` | with `free` and the subtitle's `nicotine`, covers "days nicotine free", "nicotine free days" |

| Removed | Why |
|---|---|
| `pouch` | already indexed from "Pouches" in the title |
| `cessation` | clinical, low volume, and 10 characters |
| `log` | weakest term; "puff log" still matches through `puff` plus the subtitle's tracker intent |

The themes and where each one comes from:

| Theme | Covered by |
|---|---|
| quit vaping | title `quit`, `vape` + subtitle `vaping` |
| nicotine | subtitle |
| cravings | `craving` |
| quit smoking | title `quit` + `smoking`, `cigarette`, `tobacco` |
| vape counter | title `vape` + `counter` |
| days nicotine free | `day`, `free` + subtitle `nicotine` |
| pouches | title |
| withdrawal | `withdrawal` |
| money saved | `money`, `saved` |
| habit tracker | `habit` + subtitle `tracker` |

## es-MX

Kept **Spanish only**. This field is also the whole listing in Mexico, and English words there
would cost Mexican searches to win a few US ones. In the US it adds the Spanish queries
("dejar de vapear", "dejar de fumar", "sin nicotina") at no cost to the en-US field.

Name and subtitle are unchanged: `NicFree: Deja el Vape y Zyn` (27), `Bolsitas de nicotina y vapeo` (28).

| Field | Limit | Draft | Count |
|---|---|---|---|
| Keywords | 100 | `vapear,dejar,fumar,cigarro,tabaco,antojo,contador,abstinencia,ahorro,libre,días,hábito,adicción,pod` | 99 |

Against the current es-MX field
(`vapear,dejar,fumar,bolsas,cigarro,tabaco,antojo,contador,snus,pod,libre,adicción,días,sin`):

| Added | Why |
|---|---|
| `abstinencia` | Spanish for withdrawal ("síndrome de abstinencia nicotina") |
| `ahorro` | money saved |
| `hábito` | habit tracker |

| Removed | Why |
|---|---|
| `snus` | now in the en-US field, and the US indexes both |
| `bolsas` | close to "Bolsitas" in the subtitle |
| `sin` | 3 letters of filler; "sin nicotina" still reads from the subtitle's `nicotina` |

Losing `snus` in Mexico is a small cost: snus is rare there. If Mexico downloads matter more than
US Spanish searches, put it back in place of `pod`.

## Pasting it in

1. App Store Connect → NicFree → the 1.2 version → English (U.S.) → Keywords. Paste the en-US
   line exactly.
2. Switch the localization to Spanish (Mexico) → Keywords. Paste the es-MX line.
3. Keywords only change with a new version, so these go out with 1.2.
4. Two to four weeks after release, compare search impressions per day against the old
   10 to 20 (App Store Connect → App Analytics → Sources → App Store Search).

## Apple Ads search popularity, US, 2026-12-10

Read from the Add Keywords screen of an unsaved Apple Ads draft (US only). Popularity is 1 to 5.

| Popularity | Terms |
|---|---|
| 3 | quit smoking, smoke free, zyn*, velo* |
| 2 | pouch tracker, quit zyn*, zyn tracker* |
| 1 | nicotine pouches, nicotine pouch, quit nicotine pouches, quit pouches, pouch counter, quit nicotine, nicotine, nicotine free, nicotine tracker, nicotine counter, nicotine withdrawal, nicotine cravings, nicotine addiction, quit snus, snus, quit vaping, quit vape, vape tracker, vape counter, puff counter, quit tracker, sober tracker, cravings, quit chewing tobacco, on pouches, zyn counter, quit zyn app, stop zyn |

\* Trademarks: out of every field.

Almost every niche term sits at the floor, so no single phrase carries the listing. The two
non-trademark terms above the floor are **smoke free** (no field has `smoke` today) and
**pouch tracker**. The current en-US keyword field repeats `vape` from the name.

### Proposal (picked by Zain 2026-12-13, goes out with 1.3)

First written for 1.1.2, which never shipped.

| Field | Limit | Proposal | Count |
|---|---|---|---|
| Name | 30 | NicFree: Quit Nicotine Pouches | 30 |
| Subtitle | 30 | Vape & smoke free day tracker | 29 |
| Keywords | 100 | `vaping,snus,smoking,cigarette,tobacco,counter,craving,withdrawal,habit,sober,puff,stop,money,saved` | 98 |

No word repeats across the three. The app supports cigarettes (onboarding), so "smoke free" is honest.
