# Match setup: two-tab split workspace

**Date** 2026-11-14 · **Target** 2.31.0 · **Screen** `screen.setup` (`lib/screens/setup.dart`)

## Intent

Setup is the only screen between a thumb and a match. Today it is four banded
cards plus a bare button, and with tracking on the squad picker lives inside the
fourth card — choosing an XI means scrolling past everything, with both squads
stacked in one column, one open at a time, truncated at 8 rows (`MORE (n)`).

Split it: the shape of the match, then the people.

## Goals

- Format and rules legible without scrolling at 411×780.
- Squad picking gets the full viewport: switcher and search pinned, roster fills
  the rest, the picked XI never hidden behind the pool.
- Tracking OFF is one screen and one CTA — the fast path, made faster.
- Zero change to store bindings, validation, or cricket law.
- No new raw `Color(0x…)` outside `theme.dart` / `app_tokens.dart`.

## Non-goals

Scoring, scorecard, backup, club screen, sound, the mid-match settings sheet's
behaviour (its *components* are promoted, its behaviour is untouched).

## Anti-goals

- A tab that appears or disappears in a way that loses picks.
- A row that reorders under the thumb.
- A silent change to how `ADV EXTRAS` persists.

## Constraints

- `DESIGN.md` is normative and is amended by this change, not bypassed.
- Gates: `tool/check-master.sh`, `tool/check-ux.sh` (setup keeps an `EmptyState`
  and at least one `RectBtn`), `flutter analyze --no-pub`, `flutter test`.
- `MatchConfig` and `MatchStore` keep their public shape.

## Approaches

- **A — 2-up grid for everything, including players** (the original mockup).
  Rejected: half-width names truncate, and a roster is scanned down a column.
- **C — full-bleed roster, no card chrome.** Rejected: the two tabs stop reading
  as one screen and the rules grid loses its bands.
- **B — chosen.** 2-up bento for controls, one column for people. Density comes
  from dropping the row subtitle, not from halving the width.

## The build

### Frame

`RectAppBar('Match setup')` carries one compact `RuleChip` action —
`TRACK STATS ON/OFF`, 36dp tall inside a 48dp target. Below it `UnderlineTabs`,
rendered only when tracking is ON: `1. FORMAT & RULES` and `2. SQUADS (n/cap)`,
where n is both squads combined and cap is `playersPerSide × 2`. Instant switch.
`SafeArea` + `ResponsiveCenter` are retained so the Linux preview stays
phone-shaped; the footer is centred to the same 560dp.

Tracking OFF forces tab 0 and hides the strip. Flipping it ON reveals tab 2
without moving the user. Picks survive both directions — the sets are only
cleared by the user.

### Tab 1 — one `SingleChildScrollView`

1. `SectionBand('Teams & batting first')` + card: two `RectField`s with
   `TeamDot`s side by side, stacking under 360dp, `Required` errors kept. Below,
   two 48dp batting-first slabs — active `primaryFill`/`onPrimaryFill` reading
   `BAT 1ST`, inactive `surface` with a 1.5px `surfaceOutline` reading
   `BOWL 1ST`, each with its dot and current team name.
2. `SectionBand('Match format', trailing: sidesLabel)` + two `BentoTiles`:
   OVERS and PLAYERS / SIDE. 44×44 rect keys, `w900` 28px `tabularFigures`
   value between them, 10px tracked label above. Bounds unchanged (1–50, 2–15);
   keys lock at the ends.
3. `SectionBand('Gully rules')` + 2×3 `RuleChip` grid, 48dp, 8dp gap, each
   stating its state in words: `WIDE PENALTY +0/+1/+2` and `NO-BALL PENALTY
   +0/+1/+2` cycling, `FREE HIT ON/OFF`, `LAST MAN ON/OFF`, `ADV EXTRAS ON/OFF`
   tagged `PHONE`, `DOUBLE-SIDE NONE/+1`. Double-side keeps today's side effect
   exactly: raising bumps `playersPerSide` when under 15, lowering decrements and
   clears the shared picks from both squads.
4. `COMMON PLAYER` row under the grid when tracking is ON and double-side is
   +1: 48dp, label left, name (or `PICK ONE`) and chevron right, opening a
   `SheetHeader` sheet of eligible players. All three existing messages survive
   in words (none eligible / XI full / chosen + remove).

### Tab 2 — `Column[switcher, search, Expanded(CustomScrollView)]`

1. 52dp team slabs (`n/cap`), active in the team's solid fill with white ink,
   inactive outlined in the team colour. Tapping switches the squad being edited.
2. Search `RectField` + 48×48 `RectBtn` (`tooltip: 'Add player'`), pinned.
3. Roster scroll content, in order:
   - **Squad ledger**: `RectCard(soft: true)` with one line per team — dot, team
     name `w900` 11px, then names joined at 11.5px `w600` `mutedInk`, wrapping
     with no ellipsis. Empty side reads `—`. The "did I put Shiva on the right
     team?" answer.
   - **Selected block**: the current squad's picks, 48dp `PlayerRow`s, solid
     `primaryFill`, check right. Pinned while it fits the roster viewport;
     otherwise it scrolls with the list, still first. Opaque `surface` fill and a
     1.5px bottom `surfaceOutline` so names pass beneath it — no shadow
     (`DESIGN.md` §5).
   - **Pool**: every active club player not already in the other squad, 48dp
     rows, no subtitle at all. State word right: available, or `XI FULL` in
     `lockedInk` with no tap. No `MORE (n)`, no truncation.
4. Hierarchy: most innings played (`store.playerAppearances`) first, then name —
   in both the selected block and the pool. Selected rows stay in place; a tap
   never reorders anything.
5. Career figures move to long-press (`PlayerRow.onLongPress`), which must not
   change selection. Cross-exclusion logic is preserved verbatim; the empty
   roster keeps the existing `EmptyState`.

### Footer

`bottomNavigationBar`, surface fill, 1.5px top `surfaceOutline`, 60dp `RectBtn`.
Tracking OFF, or tab 2: `START SCORING`. Tab 1 with tracking ON:
`NEXT: PICK SQUADS` left and `5/6 • 5/6` right, both single-line.

NEXT validates names only, jumping back to tab 1 with the `Required` error
visible. START validates names, then the ≥2-per-side snackbar, then the existing
start sequence unchanged.

### State

Kept: `cfg`, `_track`, `_squadA/B`, `_qa/_qb`, `_searchCtrls`, `_triedSubmit`,
the rematch `presetSquads` carry-over. Removed: `_openTeam`, `_expanded`.
Added: `_tab`. Bug fixed in the same commit: `initState` never copied
`battingFirst` from the draft, so every rematch silently reset to BLUE batting.

### Kit

`_RuleChip` and `_bentoStepper`/`_bentoTile` are promoted out of `sheets.dart`
into `widgets.dart` as `RuleChip`, `BentoTile` and `BentoStepper` — one
component, one look. That also fixes the sheet's chips filling `accent` where
`DESIGN.md` §7 says `primaryFill`. `StepperRow` is deleted; `a11y_test.dart` is
repointed at the new 44dp keys.

### Docs

`DESIGN.md`: person rows may carry a right-side state word (never a pill, never
a chip); tabbed workspaces; one chip permitted in an AppBar; chips may cycle
three states and carry a `PHONE` tag; stepper keys restated at 44dp.
`.impeccable/design.json` mirrors it. `docs/ui-inventory.html`: `screen.setup`
rewritten, `screen.setup.format` and `screen.setup.squads` added,
`widget.stepperrow` removed. `APP.md` + `pubspec.yaml` to 2.31.0.

### Tests

Both setup tests rewritten (tracking on via the AppBar chip, tab 2, `Add
player`; RED slab switch). New: tracking OFF hides the strip and shows `START
SCORING`; tab 1 fits 411×780 without overflow; the pool keeps appearances order
and does not reorder on tap.

## Calls made (not user-decided)

- No auto-jump to RED when a squad hits its cap; the full slab just reads `FULL`.
- `ADV EXTRAS` keeps its global binding and gets a `PHONE` tag instead of
  becoming a match rule.
- The ledger scrolls rather than pinning: it is a glance, not a control.
- XI full shows the pool disabled and labelled `XI FULL` instead of hiding it.
- Within the selected block, order is appearances, not pick order, so nothing
  jumps.

## Left to the builder

Exact paddings and gaps inside tiles and chips; whether the rule grid is two
`Row`s or a `Table`; the common-player sheet's height.
