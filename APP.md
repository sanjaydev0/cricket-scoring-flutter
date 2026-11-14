# CricScore — App Anchor

Version: 2.31.1

> **How to read this:** this file is the memory of what CricScore *is*.
> Read it before touching scoring, persistence, sound, or screens.
> If it disagrees with code, the code is right and this file is wrong —
> fix this file in the same commit.

## What it is

CricScore is a 100% offline gully-cricket umpire scorer for Android and
Linux desktop. It scores one ball at a time, keeps a live scorecard with
optional per-player figures, archives finished matches on the device, and
backs them up to `Downloads/CricScore/cricscore-backup.json`. There is no
account, no server, and no network permission.

## Scoring invariants

- Score is derived from the ball sequence; never mutate totals directly.
- One method owns the Laws: `InningsSheet.applyDelivery`
  (`lib/domain/players.dart`); over ends via `closeOver`.
- Overs roll at 6 legal balls; the completed over stays visible until the
  next ball (deferred rollover).
- Extras never consume a legal ball. Run-outs with runs record as `W+n`.
  Wicket-grid "WICKET" records as Bowled ("b Ravi" on the card); run-out is
  two sheets — facts, then next batter — scored only after a pick (skipped
  on last ball / last wicket / chase won).
- Free hit protects all dismissals except run-out; consumed on the next
  legal delivery. Bowler changes go through `MatchStore.setBowler`
  (no consecutive overs).
- Innings start is three answers committed together: `MatchStore.startInnings`
  seats the pair and the bowler in ONE undo snapshot, so a mistap costs one
  UNDO. A picked name leaves the pool — never listed twice, never listed
  locked. Re-picking before ball one is a correction (the replaced cards are
  un-seated); after a ball it is refused, and mid-innings changes stay in
  PLAYERS.
- UI never mutates state — screens call `MatchStore` only. The store never
  imports widgets (except `services.dart` for haptics).

## Screens (routes in `lib/main.dart`)

- `/` Home: Start / **Rematch** (session-first, archive-fallback) / Resume / Archives,
  settings (sound, haptics, dark mode, ask-fielder, **battery saver**), data backup.
- `/setup`: two tabs. **1. FORMAT & RULES** is the shape of the match — 2-up
  team fields, a batting-first slab pair, OVERS / PLAYERS bento steppers, six
  rule chips (wide/no-ball cycle 0/1/2, `ADV EXTRAS` is a phone setting tagged
  `PHONE`), and the common-player row when double-side is on. **2. SQUADS** is
  the picker — team slabs, pinned search + add, a both-squads ledger, the
  picked XI pinned while it fits, then the pool by appearances (most innings,
  then name; a tap never reorders it; a player in the other XI is hidden; at
  cap the pool is hidden and one line reads `XI FULL · n OF n`). Picked rows
  are a team-colour spine plus a radio, never a plate. `TRACK STATS` in the
  AppBar turns tab 2 on; off, the footer starts the match.
- `/scoring` → mid-match config sheet (bento): OVERS / PLAYERS tiles, five
  rule chips, both XIs as side-by-side columns, one bench pool with `+TEAM`
  assignment and `＋ NEW` (create → club → bench), then DECLARE WINNER and
  ABANDON. Rules stay pending (UNSAVED badge, SAVE/discard prompt on exit,
  no drag-dismiss); squad ticks commit immediately.
- `/scoring`: keypad, undo, extras, over strip, hero scoreboard.
- `/break` / `/result`: 10-second handoff with NEXT; awards, WhatsApp share,
  full-width REMATCH primary + HOME / NEW MATCH secondaries, all single-line.
- `/history`: archives list → `ArchiveDetail` (one innings at a time + SUMMARY).
- `/club`: profiles (local PIN), clubs, roster, career figures.
- Every screen outside the score surface is built from one chrome kit in
  `lib/screens/widgets.dart`: `RectAppBar`, `RectCard` (plain or inverted),
  `SectionBand`, `FieldLabel`, `SettingsRow` + `RectToggle`, `RectField`,
  `SheetHeader`, `UnderlineTabs`, `DetailRow`, `PlayerRow`, `RectBtn`,
  `BentoTile` + `BentoStepper`, `RuleChip`.

## Data keys (`shared_preferences`, source of truth)

`cricket_active_match_v4` (live match), `cricket_sheets_v1` (live sheets),
`cricket_history_vault_v4` (archives as `{match, sheets, savedAt}`),
`cricket_roster_v1`, `cricket_clubs_v1`, `cricket_profiles_v1`,
`cricket_battery_saver` (setting). Backup copies every `cricket_*` key;
`userDataKeys` decides whether a snapshot is worth restoring.

## Battery discipline

- `_persist()` writes match + sheets immediately; roster/clubs/profiles
  only when dirty. Silent backup floor is 60 s (not mid-over); pause,
  over-end, and archive back up for real.
- SoLoud lazy-boots on first sound; sound-OFF never inits; `suspend()` on
  app pause stops voices.
- Battery Saver (Home toggle, default OFF): celebrations forced `off`,
  silent backup only when forced. Brightness and animation primitives
  (`Transform`/`Opacity`) never change — glare-first wins.

## Active decisions

- **No live rooms.** The entire sync layer (viewer, room codes, Supabase
  backend, share button, INTERNET permission) was removed. Do not
  re-add network code without a new design review.
- **Archives keep sheets.** A tracked match must archive with its sheets.
  Deleting one archive must never strip another's cards.
- **Design rules live in `DESIGN.md`.** Read it before any UI change. It is
  written in theme roles (`context.tokens.*`), not hex; the component ID index is
  `docs/ui-inventory.html`. One system, two faces: a cool blue-grey paper day
  and a pure-black night, one blue accent for selection and focus only, Inter for
  chrome, and depth drawn as a 3dp solid edge rather than a shadow.
- **A preset owns the score surface only.** `StylePreset` may set the hero tile,
  the keypad keys and the two style swatches; nothing else reads one, so Game Boy
  cannot turn the roster green.
- **One chrome kit.** `tool/check-master.sh` fails on a stock `Card`, `ListTile`,
  `SwitchListTile`, `ExpansionTile`, `FilledButton`, `ElevatedButton`,
  `OutlinedButton` or `TextButton` in `lib/screens` (`scoreboard.dart` and
  `scoring.dart` are allowlisted — the hero and keypad are the arcade surface),
  on a `StylePreset` leak, on ink dimmed by alpha, on bare bright green/amber, on
  a role named in `DESIGN.md` but missing from `app_tokens.dart`, and on a
  returning `design-system/` tree.

## Commands

```bash
export PATH="$HOME/flutter/bin:$PATH"
flutter analyze --no-pub      # must be clean
flutter test --no-pub         # unit/widget tests
bash tool/check-master.sh     # anchor word count + version match
./tool/release.sh VER "notes" # versioned universal APK + tag + install
./tool/fast-install.sh [serial] # arm64 dev install only
```

Keep this file under 1,000 words. Update the relevant section and bump
`pubspec.yaml` in the same commit as any feature change.
