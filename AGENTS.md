# Retro Arcade Cricket Utility Engine — Agent Guide

**Project:** CricScore — offline gully-cricket umpire scorer
**Repo:** https://github.com/sanjaydev0/cricket-scoring-flutter (branch `main`)
**Stack:** Flutter 3.47.7 / Dart 3.13.5 · Material 3 · `flutter_soloud` · `shared_preferences` · `intl` (100% offline — no network layer)
**Anchor:** `APP.md` (root) is the memory of what the app is. Read it before touching scoring/persistence/sound/screens. Feature change requires updating the relevant `APP.md` section + bumping `pubspec.yaml` in the same commit; `tool/check-master.sh` guards word count + version match and runs in `tool/release.sh`.
**UI contract:** `DESIGN.md` (root) is normative and is written in **theme roles**, not hex — read it before any UI change. New UI uses `context.spacing` / `context.colors` / `context.tokens` (`DesignTokens` is a `ThemeExtension` registered on both `UmpireTheme.light()` and `dark()`, so a role flips instead of a screen hardcoding a light-mode colour). Raw `Color(0x` stays in `theme.dart` (preset registry) and `app_tokens.dart` (role definitions) only. `.agents/skills/flutter-clean-ui/SKILL.md` is the softer rule; glare-first visuals win over flat M3 subtlety. Dart MCP (`opencode.jsonc`) + official flutter/dart skills are dev-loop only.
**Component index:** `docs/ui-inventory.html` maps every screen, sheet, widget and badge to a stable ID (`sheet.settings`, `scoring.keypad.grid`, `widget.playerrow`); `tool/ui-inventory.sh --no-open` verifies its refs. Paste an ID when asking for a UI change.
**Config:** `opencode.jsonc` (default agent `build`, formatter enabled, tool_output/watcher/permissions tuned)
**Verification:** run `flutter analyze --no-pub` and `flutter test`; do not record counts here.
**Design gates:** `tool/check-master.sh` runs in `tool/release.sh` and fails on APP.md drift, a returning `design-system/` tree, a role named in `DESIGN.md` that is missing from `app_tokens.dart`, ink dimmed by alpha, or bare bright green/amber in screens. `.impeccable/design.json` is `DESIGN.md`'s machine-readable sidecar.

---

## Role & Engineering Standards

You are an expert Flutter/Dart systems architect. You build deterministic, 100% offline-first
Android apps using Material Design 3 and retro arcade UI patterns.

## Technical Rules

1. **Zero Placeholders:** Provide complete, runnable code files. Include all imports, models and
   error handling. Never output `// TODO`, `...`, or truncated logic.
2. **Offline-First:** All assets (fonts, audio, state) must work without network connectivity.
   No runtime font/CDN fetches, no Firebase, no network permission. Fonts and SFX are bundled in
   `assets/fonts/` and `assets/audio/`.
   **No live rooms.** The sync/viewer/Supabase layer was removed in 2.27.0. Do not re-add
   network code without a new design review.
3. **Sound Architecture:** Arcade UI sounds (tap, boundary, wicket, extra, undo, confirm)
   play as short one-shot clips through `SoundService`, backed by `flutter_soloud` 5.2.1.
   - Initialize SoLoud once with low latency and `bufferSize: 1024`.
   - Preload every `.ogg` asset once at startup (`main.dart`).
   - Fire with `play(source, volume: perClipGain)`; the mixer handles overlap.
   - Use a 150 ms per-clip debounce so rapid `4-4-6-W-6` does not drop hits.
   - Per-clip playback gains live in `sound.dart` and level-match the assets.
   - Audio failure is silent; scoring must work with no sound device.
   - Do not use `audioplayers`, `AudioPool`, or `resume()` after `stop()`.
4. **Cricket Domain Rules:**
   - Score is derived from the sequence of ball deliveries; never mutate score fields directly.
   - Deliveries record: runs, extras (wide, no-ball, bye, leg-bye), wicket type (bowled, caught,
     run-out, lbw, stumped, hit-wicket), plus match-level rules.
   - Overs roll at 6 legal deliveries; **the completed over stays visible until the next delivery
     is recorded** (deferred rollover).
   - Extras never consume a legal ball; wides and no-balls are illegal deliveries.
   - Run-outs with completed runs record as `W+n` (e.g. `W+2`) and count those runs.
   - Free hit protects all dismissals except run-out; consumed by the next legal delivery.
   - Custom rules supported: overs limit, players per side, double-side player (odd-man), wide
     penalty, no-ball penalty, free hit, last-man-standing.
5. **Glare-first visuals:** solid saturated fills, near-black/white text only, no pastels, no
   low-contrast greys. Every screen must stay readable in direct sunlight.
6. **Animation safety:** celebrations may only use `Transform`, `Opacity`, `ShaderMask`,
   `TextStyle` colour/shadow, or `Positioned` overlays. Nothing may change layout size — runs and
   wickets numerals animate independently, never the score tile.

## Architecture

```
lib/
  main.dart         MaterialApp, light/dark, routes; offline only (no network layer)
  models.dart       Rules, MatchConfig (+battingFirst), Ball, Over, Innings, Match
  store.dart        MatchStore (ChangeNotifier) — persistence, settings, delegates scoring
  scoring_engine.dart ScoringEngine — live match/sheets/counters, break timer, side effects
  undo_log.dart     UndoEnvelope — on-disk undo snapshot shape
  math.dart         CricketMath — overs, CRR/RRR, max wickets
  sound.dart        SoundService — SoLoud mixer, preload + per-clip gain/debounce
  theme.dart        UmpireTheme, StylePreset (12), ScoreFonts (10)
  core/debug/       android_frame_wrapper.dart (debug-only Android phone preview, desktop targets)
  domain/players.dart Player/Club/ClubProfile, DismissalType, BattingCard,
                      BowlingCard, FieldingCard, InningsSheet, Career aggregates
  screens/
    home.dart       Start / Resume / Archives + settings sections
    setup.dart      Teams (+batting-first pills), format, rules
    scoring.dart    Keypad + undo + extras + PLAYERS button; renders Scoreboard
    scorecard.dart  live innings scorecard (one innings at a time + summary tab)
    player_sheets.dart dismissal (one-tap), bowler picker, stats sheet, openers
    club.dart       profiles (local PIN), clubs, roster + search + career stats
    summary.dart    scorecard tables, awards, player-of-match, WhatsApp share
    scoreboard.dart Scoreboard (hero tile + over strip)
    sheets.dart     wicket/run-out dialogs, overs, extras, match settings, look sheet
    break_result.dart (undo-safe route guards), history.dart (dated archives + detail)
    widgets.dart    RectBtn, TeamDot, StepperRow, BallBadge, KeyBtn, Celebrate
```

Current feature inventory (keep compatible unless asked):
- 7 style presets (the shipped `StylePreset.presets` registry): Umpire Pro, Solar
  Flare, Pure White, Crimson Court, Nothing Mono, Game Boy, Pro Red
- 10 score fonts (bundled OFL) + 9 celebrations (Off, Pop, Flash, Glow, Shake, Blink,
  Glitch, CRT, Slow-Mo) — numerals-only, layout-frozen, split runs/wickets
- Run-out badges read `W+n`; complex/simple wicket toggle; double-side player None/One;
  advanced-extras master switch; declare-winner + abandon flows
- Deferred over rollover; 900ms strip glide; fade on forward rollover only, never on undo
- Full-squad scorecard: batting and bowling tables list every squad member, played
  rows first (by batting position / bowling impact), unplayed rows dimmed as
  'did not bat' / 'did not bowl'.
- Player names are rows, never pills: every name picker renders compact rows
  (name left, radio/check right) via one shared row layout. Chips stay only for
  non-name toggles (dismissal types, styles).
- Debug phone frame: `lib/core/debug/android_frame_wrapper.dart` wraps the app
  in a bezelled Android handset on desktop debug builds only; bypassed on
  physical Android and in release. Linux preview mirrors Android layout.
- Squad rules live in the store, never just the UI: XI cap = playersPerSide,
  cross-XI exclusion waived only for the shared pick when a common player is
  allowed, duplicates warn and are never created, mid-match removal only when
  uncapped.
- Laws: `InningsSheet.applyDelivery` for balls, `closeOver` for over ends.
  Bowler changes go through `MatchStore.setBowler`, which enforces the consecutive-over law.
  Retired-out falls a team wicket; retired-hurt does not. Free-hit and armed no-ball
  route wicket flows to run-out only.
- 100% offline: no live rooms, no viewer, no Supabase. Do not re-add network code
  without a new design review (see rule 2).


Layering rule: **UI never mutates state directly** — screens call `MatchStore` methods only.
Store never imports Flutter widgets (except `package:flutter/services.dart` for haptics).

7. **Battery discipline:** `_persist()` writes match + sheets immediately; roster/clubs/
   profiles only when dirty. Silent backup floor is 60 s (pause/over-end/archive back up for
   real); SoLoud lazy-boots on first sound and suspends on pause. Battery Saver (opt-in)
   forces celebrations `off` and silences the backup floor — never dims glare-first visuals.

## Context policy (model-agnostic)

Classify every path before opening it:

- BINARY → metadata only
- GENERATED → never
- LOCK → grep only
- SOURCE → task scope
- REFERENCE → on demand
- NOISE → never

Rules:

- grep/glob only with `path:` = `lib`, `test`, `tool`, or one feature dir.
- Never pass `build`, `.dart_tool`, `.agents`, `.git`, or `assets` as `path:`.
- `pubspec.lock` and `.flutter-plugins-dependencies`: grep only, never read wholesale.
- `assets/` is binary: use `ls`, `file`, or `du`; one screenshot only for a visual bug.
- Read ±60 lines around a symbol, not a whole file.
- Never rewrite a whole file to change part of it; use `edit`.
- Never edit `*.g.dart` or `*.freezed.dart`.
- If blocked by an excluded path, name it, use the narrowest lookup, then ask.

## Change router

| Change | Read first | Test |
|---|---|---|
| Scoring law | `domain/players.dart` (`applyDelivery`, `closeOver`), `scoring_engine.dart`, `store.dart` (`setBowler`), `models.dart` | `store_test`, `match_sim_test`, `players_test` |
| UI / screen | `DESIGN.md`, `screens/<target>.dart`, `theme.dart`, `core/theme/app_tokens.dart`, `widgets.dart`, route in `main.dart` | `design_test`, `screens_layout_test` |
| Persistence / undo | save/load in `store.dart`, `undo_log.dart`, `backup.dart` | `backup_test`, `store_test` |
| Battery | `store.dart` (`_persist`, `_maybeBackup`), `sound.dart`, `screens/scoring.dart` | `store_test`, `screens_layout_test` |
| Sound | `sound.dart`, preload in `main.dart`, `assets/audio/` | `sound_test` |
| Release / APK | `tool/release.sh`, manifest, `gradle.properties`, `pubspec.yaml` | full analyze + test |

## Verification ladder

```bash
export PATH="$HOME/flutter/bin:$PATH"
dart analyze lib
flutter analyze --no-pub
flutter test --no-pub --reporter compact test/<target>_test.dart
git diff --stat && git diff -- <file>
```

No `flutter run`, build, APK, or full test suite unless the task is the daily Linux loop, release/deploy, or explicitly requested.

## Workflow: Linux first, APK last

Iterate on the **Linux desktop** build; cut an APK only once features and UI have settled.
Linux preview is the lowest-RAM loop; APK builds are 10-20 minutes.

**UI/UX iteration surface: `./tool/flutter-live.sh linux`, on request only.** Visual
checks are the user's call: they run the window, screenshot what is wrong, and paste
it. Then the fix is made in code and verified by analyze + tests — no self-driven
screenshot → fix → screenshot cycles, which burn time and tokens for one card. Run
this loop yourself only when the user asks for it explicitly. When you do, it is hot
reload on every `lib/*.dart` save, the debug phone frame at 412×915, and a screenshot
you can read:

```bash
./tool/flutter-live.sh linux &                                  # hot reload on save
id=$(xdotool search --onlyvisible --class cricket_scoring | head -1)
import -window "$id" /tmp/opencode/ui.png                       # look at it
xdotool mousemove --window "$id" 639 294 click 1                # window-relative tap
```

The Linux window is titled with the binary name (`cricket_scoring`), not `CricScore`, and
`--onlyvisible` matters: the plain search also returns a 10×10 helper window. The frame's
own toolbar (Bezel / SafeArea / Native) sits above the phone, so crop when it gets in the
way: `magick ui.png -crop 320x660+480+55 +repage phone.png`.

Never iterate through `fast-install.sh`: a full arm64 release build plus install is 3-4
minutes per look, and it is the slowest possible way to answer "does this row look right".

```bash
# Daily UI loop: Linux desktop + watchexec auto hot reload
./tool/flutter-live.sh linux

# Phone install (this repo's own device): arm64-only, backup-first, ~3 min
./tool/fast-install.sh RZCRC04358J

# Release: universal APK, only when feature/UI work is done
./tool/release.sh 2.9.0 "notes"
```

**The phone is arm64-v8a (SM-G781B).** `tool/fast-install.sh` builds a single-ABI
APK (~27 MB, ~3 min) instead of the universal 72 MB one, pulls the on-device backup
first, installs with `adb install -r`, then prints the version and the `STORE:`
boot line. It never uninstalls and never tags. `tool/release.sh` stays the universal,
versioned, tagged path for the GitHub release.

**What the Linux loop cannot check** — these are part of "done" at release, not optional:
sounds (verify on Linux/Android), haptics (absent on desktop), and anything release-only
(see the offline pre-flight gate below).

**Only one compile at a time.** A Gradle daemon can hold 2.4 GB, so a parallel
build on this 7.6 GB box can die with `Could not start thread: Resource
temporarily unavailable`. `tool/release.sh` refuses to run while a `flutter run`
dev server is alive.

## Commands

```bash
flutter pub get          # deps
dart format .            # formatting
flutter analyze --no-pub # lint — must be clean before commit
flutter test --no-pub    # unit/widget tests
./tool/flutter-live.sh linux
./tool/fast-install.sh [serial]  # phone: arm64-only build + backup-first install
./tool/release.sh VER NOTE  # analyze, test, pre-flight, apk, install, gh release
flutter build apk --release
$HOME/Android/Sdk/platform-tools/adb devices -l
```

## Machine notes

- Flutter SDK: `~/flutter/bin` (export PATH); Android SDK `~/Android/Sdk`, JDK 17.
- Flutter is on a 3.47 candidate branch. Do not upgrade or switch channels mid-task.
- Zed binary is `zeditor`; watchexec 2.8 drives hot reload.
- Web is not a target: the repo has no `web/` directory. Android APK + Linux desktop only.
- Linux preview requires `cmake` and `ninja` (`sudo pacman -S --needed cmake ninja`);
  they are not installed by default on a fresh CachyOS box.
- Data-safe tooling: `tool/fast-install.sh` (arm64 phone reinstall), `tool/safe_update.sh`
  (pull backup + install), `tool/restore_backup.sh` (fresh install), `tool/release.sh`
  (analyze, test, pre-flight, APK, tag, install).
- Never build the phone APK with `--split-per-abi`. ABI splits rewrite the
  versionCode to `abiOffset * 1000 + base` (arm64 → 2101 vs universal 101), so the
  next universal release APK is refused as a downgrade and only an uninstall would
  clear it — which deletes the data. `tool/fast-install.sh` uses
  `--target-platform android-arm64` alone and fails if a built APK reports a
  versionCode ≥ 1000.
- Wireless deploy: `adb connect <ip>:<port>` — the phone's port changes each session;
  rediscover with `avahi-browse -r _adb-tls-connect._tcp`.
- Use `$HOME/Android/Sdk/platform-tools/adb`, not `/usr/bin/adb`.
- Waydroid is installed but its IP is unreachable from the host; Linux desktop is the preview path.
- Release flow: `./tool/release.sh <version> "<notes>"` — analyze, test, pre-flight gate, APK,
  tag/release, install. It refuses a duplicate tag and a live dev server.
- The pre-flight gate is not optional ceremony: it asserts no Supabase
  references survive in the build (offline proof). Both faults are invisible
  in debug.
- Low-RAM Gradle settings: 2 GB heap, daemon off, parallel off, VFS watch off, 2 workers.
  Close memory-heavy apps before an APK build and run `free -h` first.
- **Signing key must not move.** On Linux, AGP 8 defaults the debug keystore to
  `~/.config/.android/debug.keystore`, while the phone's install was signed with
  `~/.android/debug.keystore`. Two keys means `adb install -r` fails with
  `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, and the only "repair" is uninstalling —
  which destroys the club, roster and archives. `tool/release.sh` exports
  `ANDROID_USER_HOME=$HOME/.android`; keep that export on any manual
  `flutter build apk`. Check with `./gradlew -q :app:signingReport` (expect SHA-256
  `7F:6F:77:B4:…`) or `apksigner verify --print-certs` on the APK.

## Data preservation (critical)

- **NEVER `adb uninstall`, `pm clear`, or "reinstall to fix".** The only copy of the
  club, roster, live match and archives lives in app storage; uninstalling deletes it.
- Update with `adb install -r` only. Run `./tool/safe_update.sh` first: it pulls the
  on-device backup to `~/backups/cricscore/`, installs over the top, and prints the
  `STORE:` boot line.
- The app writes two snapshots after every change (10 s floor):
  `/sdcard/Android/data/com.gully.cricket.cricket_scoring/files/backups/cricscore-backup.json`
  and `/sdcard/Download/CricScore/cricscore-backup.json`. The public copy is updated
  in place; MediaStore may have renamed it to `cricscore-backup (N).json`, and the
  app reads any of those names.
- Fresh install: install, then `./tool/restore_backup.sh <newest.json>` before the
  first launch. It pushes the app-specific copy, so auto-restore is automatic.
- If only the public copy remains, Android scoped storage can stop a new install
  from reading it. The app then shows `RESTORE A BACKUP?`; tap
  `RESTORE FROM FILE…` and pick `Downloads/CricScore/cricscore-backup.json`.
  Never promise an unattended restore from Downloads alone.
- When uninstalling through Android Settings, choose **Keep app data** if offered
  (`hasFragileUserData`). `adb uninstall` still deletes everything.
- The app auto-restores only when no `cricket_*` preference exists, so it can never
  overwrite a live store. Existing data is replaced only via Settings → Data backup.
- Verify after every install:
  `adb logcat -d | grep "STORE:"` → either `roster=N clubs=N ... match=...` or
  `restored backup ...` with the expected counts.
- Backup format is versioned (`BackupSnapshot.format`, currently 1). Keep older
  versions readable; never change a preference key without migrating its backup.
- A backup failure must never block scoring or boot. Prefs remain the source of truth.

## Rules

- NEVER hand-edit `build/`, `.dart_tool/`, `*.g.dart` (generated).
- Dart style: 2-space, format-on-save.
- Keep changes minimal; update `test/` whenever scoring logic changes.
- Commit messages: `type: short description` (feat/fix/chore).
- Ask before removing features, renaming public storage keys, or changing badge colours.

## Player tracking (shipped)

- `Ball` carries nullable `strikerId/nonStrikerId/bowlerId/fielderName`: old saves
  decode untouched, tracked balls attribute. `MatchConfig.trackPlayers` (default
  OFF) + `squadA/squadB` select XIs from the CLUB roster.
- One method owns the Laws: `InningsSheet.applyDelivery`. UI never attributes.
- Undo snapshots carry `{match, sheets}` envelopes; legacy plain-match entries
  still decode. New batter joins in the same commit as the wicket.
- Overs stored as balls, displayed `4.3`-style; undefined stats render `—`.
- Fielder picker (caught/stumped/run-out) is optional behind `askFielder`
  (default OFF); scorecards degrade gracefully (`c b Ravi`, `run out`).

## Known gaps (open work)

- None currently tracked; all planned v2.x features have shipped. Next roadmap TBD.

## Credits

- SFX: Kenney.nl Interface Sounds + Digital Audio (CC0)
- Fonts: Anton, Archivo Black, IBM Plex Mono, Chakra Petch, Bebas Neue, Alfa Slab One,
  Orbitron-class tech face, Barlow Condensed, Fjalla (SIL OFL)