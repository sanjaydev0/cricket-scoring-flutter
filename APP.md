# CricScore — App Anchor

Version: 2.33.0

> **How to read this:** this file is the memory of what CricScore *is*.
> Read it before touching scoring, persistence, sound, or screens.
> If it disagrees with code, the code is right and this file is wrong —
> fix this file in the same commit.

## What it is

CricScore is a 100% offline gully-cricket umpire scorer for Android and
Linux desktop. It scores one ball at a time, keeps a live scorecard with
optional per-player figures, archives finished matches on the device, and
backs them up to `Downloads/CricScore/cricscore-backup.json`. No account, no
server, no network permission.

## Scoring invariants

- Score is derived from the ball sequence; never mutate totals directly.
- One method owns the Laws: `InningsSheet.applyDelivery`
  (`lib/domain/players.dart`); over ends via `closeOver`.
- Overs roll at 6 legal balls; the completed over stays visible until the
  next ball (deferred rollover).
- Extras never consume a legal ball. Run-outs with runs record as `W+n`.
  WICKET records as Bowled ("b Ravi"); run-out is two sheets when tracked,
  one `W+n` tap when not, scored only after a pick.
- Gully rules are binary: a rule is 0 or +1, never +2, and never cycles
  through values.
- Free hit protects all dismissals except run-out, consumed on the next
  legal ball. `MatchStore.setBowler` enforces no consecutive overs.
- Innings start is three answers in ONE snapshot: `startInnings` seats the
  pair and the bowler, so a mistap costs one UNDO. A picked name leaves the
  pool; re-picking before ball one is a correction, after it refused, and
  mid-innings changes stay in PLAYERS.
- UI never mutates state — screens call `MatchStore` only. The store never
  imports widgets (except `services.dart` for haptics).

## Screens (routes in `lib/main.dart`)

- `/` Home: Start / **Rematch** (session-first, archive-fallback) / Resume /
  Archives, settings (sound, haptics, dark mode, ask-fielder, **battery
  saver**), data backup.
- `/setup`: two tabs. **1. FORMAT & RULES** — 2-up team fields, a
  batting-first slab pair, OVERS / PLAYERS bento steppers, six rule chips
  (wide/no-ball toggle `+0`/`+1` with a hint line; `ADV EXTRAS` tagged
  `PHONE`), the common-player row when double-side is on. **2. SQUADS** — a
  dual-team draft: `⇄` swaps a player across, `✕` drops him to the bench,
  and the strip under the board names the last move beside `UNDO`, so a
  mistap is fixed where it happened. Picked rows are a team-colour spine
  plus a radio, never a plate; the XI caps at PLAYERS/SIDE, the other XI's
  names hide, and at cap the pool reads `XI FULL · n OF n`. `TRACK STATS` in
  the AppBar turns tab 2 on; off, the footer starts the match.
- `/scoring`: hero scoreboard, over strip, a live crease strip (striker /
  non-striker / bowler; tap any row to change it), the keypad, and one
  four-key utility dock — PLAYERS / UNDO / EXTRAS / CONFIG. `CONFIG` opens
  the mid-match sheet: steppers, rule chips, both XIs, one bench pool with
  `+TEAM` and `＋ NEW`, DECLARE WINNER, ABANDON. Rule edits stay pending
  behind UNSAVED; squad ticks commit at once.
- `/break` / `/result`: 10-second handoff with NEXT; awards, WhatsApp share,
  REMATCH + HOME / NEW MATCH.
- `/history`: archives → `ArchiveDetail` (one innings at a time + SUMMARY).
- Scorecard (`MatchDetail`, on live, break, result, archive): the innings
  band switches innings and states each score once; only players who batted
  or bowled get rows, the rest are one `Yet to bat:` line; Extras → Total
  with CRR; fall of wickets derived from the balls; the over-by-over
  shortcut is the kit's `BALLS` key, not a Material text button.
- `/club`: profiles (local PIN), clubs, roster with career figures. Search
  sits above two full-width keys, `+ ADD PLAYER` and `BULK ADD`, and the
  roster itself is on the first paint. Creation opens in a sheet, and a
  name clash offers the existing player (rename / delete that player)
  instead of a dead end.
- Every screen outside the score surface is built from one chrome kit in
  `lib/screens/widgets.dart`: `RectAppBar`, `RectCard` (plain or inverted),
  `SectionBand`, `FieldLabel`, `SettingsRow` + `RectToggle`, `RectField`,
  `SheetHeader`, `UnderlineTabs`, `DetailRow`, `PlayerRow`, `RectBtn`,
  `RaisedPlate`, `BentoTile` + `BentoStepper`, `RuleChip` + `RuleChipRow`,
  `ChoiceSlab`, `AssignTeamBtn`.

## Data keys (`shared_preferences`, source of truth)

`cricket_active_match_v4`, `cricket_sheets_v1`, `cricket_history_vault_v4`,
`cricket_roster_v1`, `cricket_clubs_v1`, `cricket_profiles_v1`,
`cricket_battery_saver`. A backup copies every `cricket_*` key;
`userDataKeys` decides whether a snapshot is worth restoring.

## Battery discipline

- `_persist()` writes match + sheets immediately; roster/clubs/profiles
  only when dirty. Silent backup floor is 60 s (not mid-over); pause,
  over-end, and archive back up for real.
- SoLoud lazy-boots on first sound; sound-OFF never inits; `suspend()` on
  app pause stops voices.
- Battery Saver (Home toggle, default OFF): celebrations forced `off`,
  silent backup only when forced. Brightness and animation primitives never
  change — glare-first wins.

## Active decisions

- **No live rooms.** The sync layer (viewer, room codes, Supabase, share
  button, INTERNET permission) was removed in 2.27.0. Do not re-add network
  code without a new design review.
- **Archives keep sheets.** A tracked match archives with its cards;
  deleting one archive never strips another's.
- **Design rules live in `DESIGN.md`** — theme roles (`context.tokens.*`),
  not hex; the component index is `docs/ui-inventory.html`.
- **A preset owns the score surface only.** `StylePreset` may set the hero
  tile, the keypad keys and the two style swatches; nothing else reads one.
- **One chrome kit.** `tool/check-master.sh` fails on stock Material chrome
  in `lib/screens` — `ChoiceChip`, `SegmentedButton`, `DropdownButton`,
  `Card`, `ListTile`, `TextButton` and kin; `ChoiceSlab` is the selector
  and `PlayerRow` the person picker — on a `StylePreset` leak, ink dimmed by
  alpha, bare bright green/amber, a role named in `DESIGN.md` but missing
  from `app_tokens.dart`, a returning `design-system/` tree, or a retired
  claim left in the docs. `scoreboard.dart` and `scoring.dart` are
  allowlisted: the hero and keypad are the arcade surface.

## Commands

Dev loop and release live in `AGENTS.md`; `./tool/release.sh VER "notes"`
runs analyze, tests, these checks, then the APK. Keep this file under 1,000
words and bump `pubspec.yaml` with any feature change.
