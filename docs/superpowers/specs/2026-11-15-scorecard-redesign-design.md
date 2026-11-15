# Scorecard: one flat card, one statement per figure

**Date** 2026-11-15 · **Target** 2.32.0 · **Screen** `screen.scorecard` (`lib/screens/match_detail.dart`)

## Intent

The scorecard is the screen an umpire opens to answer "what happened". Today it
says the same thing three times — both scores in a header, both scores again in
the innings pills 20dp lower, and the total only in the header — while burying
the figures under a squad list. A side that has lost three wickets scrolls past
eight dimmed `did not bat` rows before it reaches the bowlers.

Make it a printed card: every figure stated once, only real participants
listed, and the innings total where the eye looks for it.

## Goals

- One score per innings. The team band **is** the innings switcher, so the
  header and the pill row collapse into it.
- Only players who batted (`position > 0`) or bowled (`balls > 0 || wickets > 0`)
  get a row. Everyone else is one `Yet to bat: …` line.
- A real Total row — `74/6 (7.2) · CRR 10.09` — after Extras.
- Fall of wickets, derived from the ball sequence, no save change.
- Numeric columns the same width across both tables.
- The same widget for the live card, the archive detail and both result pages.

## Non-goals

- The `SUMMARY` tab, `TopPerformersView`, `AwardsView` and the WhatsApp share.
- No new colour roles and no new tokens. No `StylePreset` read.
- No change to scoring, to the save format or to the backup format.
- No minutes-played column. The reference has one; this app does not record
  minutes on a ball, and inventing the figure would be a lie.

## Anti-goals

- Two layouts behind a flag. One card, four hosts.
- A `Yet to bat` line that repeats a name already in the table.
- Fall of wickets shown when it cannot be trusted. Omit, never guess.

## Constraints

- `MatchDetail` renders into `scorecard.dart`, `history.dart` and
  `break_result.dart` (twice). All four hosts get the new card.
- `DESIGN.md` is normative and is amended by this change, not bypassed.
- `APP.md` is at 995 of 999 words: the feature line is **rewritten in place**.
- Version `2.31.1+106` → `2.32.0+107`.

## Approaches considered

**A. Flat page, band as the switcher — chosen.** Two stacked team bands, the
selected one solid; every block below separated by a hairline; no card inside a
card. Removes the duplication, keeps every figure visible without a tap, and is
one widget for four hosts.

**B. Accordion per innings, like the reference.** Closest to the screenshot and
the natural shape for a future "full match" view, but it hides figures behind a
tap — an umpire checking a figure has to expand first — and adds expand state
that has to stay sane while a wicket is falling.

**C. Minimal diff.** Keep header, pills and tabs; fix the bowling headers, add
the total, the yet-to-bat line and fall of wickets. Smallest risk, but the
duplicate header and the card-in-card survive, so the screen reads as patched
rather than rebuilt.

Rejected B and C for the reasons above. A was chosen.

## The card, top to bottom

1. **Innings band** ×2, stacked, 8dp apart. New `InningsBand` in
   `lib/screens/widgets.dart`.
   - 12dp radius (segmented-switcher class, `DESIGN.md` §6), 44dp min height,
     12h / 8v padding.
   - Selected: solid team colour fill, white ink, white `TeamDot`.
   - Unselected: transparent, 1.5dp `surfaceOutline`, `onSurface` ink.
   - No second innings yet: `lockedFill` / `lockedInk`, figure `yet to bat`,
     not tappable.
   - Contents: `TeamDot` · team name `w900 14` · spacer · `74/6` `w900 18`
     tabular · `(7.2)` 11 in `ink70` (white70 when selected).
   - One semantic node per band: "Surya Sports, 74 for 6, 7.2 overs", button,
     with `selected` state.
2. **Result line** — `BLUE WON BY 6 RUNS` / `NEED 12 OFF 8 • RRR 9.0` /
   `BLUE BATTING FIRST`, centred `w900 13`, keeping today's ink ladder
   (`onSurface` when decided, `statWarnInk` for a live chase, `ink70`
   otherwise). It sits under the bands because it is the answer to the two
   scores above it.
3. **Now line** — live only, unchanged (`striker 12* • bowler 1-18`).
4. **Batting table** — header band (`primaryFill` / `onPrimaryFill` micro-label
   11 `w800`, +1.2 tracking) `BATTER · R · B · 4s · 6s · SR`, then a row per
   batter with `position > 0`. Name `w700 14` with the dismissal `w600 11`
   `ink70` beneath; `*` marks the striker. Unplayed squad members do not appear
   in this table.
5. **Extras** — `Extras` `w800 13` left; `9` right with the breakdown
   `(wd 8, nb 1)` in `ink70 12`.
6. **Total** — 1px `borderRow` above, `Total` `w800 13`, figure
   `74/6 (7.2)` `w900 15` tabular, then `CRR 10.09` in `ink70 12`.
7. **Yet to bat** — one wrapped line: `Yet to bat:` `w700 12`, then the names
   `12 ink70`. Omitted when nobody is left.
8. **Bowling table** — header band `BOWLER · O · M · R · W · ECON`, a row per
   bowler with `balls > 0 || wickets > 0`. The `incl n penalty` subline stays.
9. **Fall of wickets** — micro-label, then one wrapped line of
   `11-1 · 37-2 · 38-3 · 38-4 · 58-5 · 61-6` in tabular `ink70`. Omitted when
   there are no wickets, or when the derivation does not line up (below).
10. **BALLS** link — unchanged.

**Column widths, one set for both tables:** `34 / 34 / 34 / 34 / 50`. The name
column takes the remainder (≈210dp at 412dp). Today the two tables use
`30/30/26/26/46` and `32/28/32/28/46`, which breaks `DESIGN.md` §7's
"same width across tables".

## Data: fall of wickets

Derived, never persisted. Walk `inn.overs` in ball order, accumulating
`totalRuns` and legal deliveries; each wicket ball's score-at-fall is
`runs` and the ball count at that moment. A `W+n` run-out includes its n runs,
which matches how the innings total already counts that delivery.

**Honesty rule.** If the number of wicket balls in `inn.overs` does not equal
`sheet.fallOfWickets.length` (a retired-out that fell a team wicket records no
ball, and a legacy save may be incomplete), the block is omitted rather than
showing a wrong score. No new field, no migration; archives just work.

## Components

- `InningsBand` — new, in `widgets.dart`, next to `TeamPill`. `TeamPill` stays:
  it is still the innings switcher on the pickers sheet.
- `SectionBand` is reused for the two table header bands.

## Hosts

- `scorecard.dart` — drop the `RectCard` and the 12dp inner padding; the body
  is the flat card. Page padding `14 / 4 / 14 / 24` moves to the screen.
- `break_result.dart` (×2) — drop the `RectCard` wrapper, add a 1px
  `borderRow` above the card so it separates from the hero.
- `history.dart` — already flat; no change.

## Files

- `lib/screens/match_detail.dart` — the tab body, the bands, the tables, the
  derived fall of wickets.
- `lib/screens/widgets.dart` — `InningsBand`.
- `lib/screens/scorecard.dart`, `lib/screens/break_result.dart` — host cleanup.
- `DESIGN.md` §7 Tables — band-as-switcher, total row, yet-to-bat line, fall of
  wickets line, one width set.
- `docs/ui-inventory.html` — new `screen.scorecard`, updated `summary.scorecard`.
- `APP.md` — the scorecard line, rewritten in place.
- `pubspec.yaml` — `2.32.0+107`.

## Verification

- `dart analyze lib`, `flutter analyze --no-pub`, `flutter test --no-pub`.
- Score-at-fall unit test: each figure matches the running innings score, a
  `W+2` run-out includes its runs, a mismatch omits the block.
- Widget tests: unplayed names absent from the batting rows and present in the
  yet-to-bat line; the total row carries CRR; both header bands read `R B 4s 6s
  SR` and `O M R W ECON`; 320dp renders without overflow.
- `./tool/flutter-live.sh linux` at 412×915 — live innings, innings break,
  archive, light and dark.
- `tool/check-master.sh`, `tool/check-ux.sh`, `tool/ui-inventory.sh --no-open`.
