# Scorecard Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild the match scorecard as one flat card — a team band that is the innings switcher, only real participants in the tables, a Total row, and a derived fall of wickets.

**Architecture:** `MatchDetail` (`lib/screens/match_detail.dart`) keeps its job as the single scorecard view for four hosts, but its body becomes flat: two `InningsBand`s, the result line, then hairline-separated blocks. Fall of wickets is derived from `Innings.overs` in the model, never persisted. A new `InningsBand` widget lives beside `TeamPill` in `widgets.dart`.

**Tech Stack:** Flutter 3.47 / Dart 3.13, Material 3, `DesignTokens` theme roles, `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-11-15-scorecard-redesign-design.md`

## Global Constraints

- No new colour roles, no new tokens, no `StylePreset` read; ink comes from `context.tokens` only.
- Raw `Color(0x…)` stays in `theme.dart` / `app_tokens.dart`.
- `MatchDetail` has no flag: live card, archive, and both result pages get the same card.
- Unplayed squad members never get a row; they appear once in `Yet to bat: …`.
- Fall of wickets is omitted, never guessed, when the ball-derived count disagrees with `InningsSheet.fallOfWickets.length`.
- Version `2.31.1+106` → `2.32.0+107`; `APP.md` feature line rewritten in place (≤999 words).
- Gates: `dart analyze lib`, `flutter analyze --no-pub`, `flutter test --no-pub`, `tool/check-master.sh`, `tool/check-ux.sh`, `tool/ui-inventory.sh --no-open`.

## Review Focus

- **An innings with no player tracking** (`store.sheetFor(n) == null`): the card must still render both bands and the result line, with no crash and no empty tables.
- **The second innings not yet started**: its band reads `yet to bat`, is not tappable, and tapping it cannot switch the card to a null innings.
- **A retired-out dismissal** (falls a team wicket, records no ball): the ball-derived fall of wickets disagrees with the sheet, so the block is omitted rather than showing a score that skips a wicket.
- **A `W+2` run-out**: the score at that fall includes the two runs completed on the ball, matching the innings total.
- **Nobody left to bat** (all out or chase complete): the `Yet to bat:` line is absent, not an empty label.
- **Long names and 22-player squads at 320dp**: the name column ellipsizes, the five numeric columns never move, nothing overflows.

---

### Task 1: Fall of wickets derivation

**Files:**
- Modify: `lib/models.dart` (add `FallOfWicket`, add `Innings.fallsOfWicket`)
- Test: `test/scorecard_fow_test.dart` (create)

**Interfaces:**
- Produces: `class FallOfWicket { final int runs; final int wickets; final int legalBalls; const FallOfWicket({required this.runs, required this.wickets, required this.legalBalls}); }`
- Produces: `List<FallOfWicket> get fallsOfWicket` on `Innings`, oldest first, one entry per wicket **ball**.

- [ ] **Step 1: Write the failing test**

```dart
test('records runs and legal balls at each wicket ball', () {
  final inn = Innings(battingTeam: 'BLUE', bowlingTeam: 'RED');
  inn.overs.add(Over(overNumber: 1)..balls.addAll([
    Ball(runs: 4, isLegal: true),
    Ball(runs: 0, isLegal: true, isWicket: true, wicketType: 'bowled'),
    Ball(runs: 0, isLegal: false, extra: 'WD', extraRuns: 1),
    Ball(runs: 2, isLegal: true, isWicket: true, wicketType: 'runOut'),
  ]));
  final fow = inn.fallsOfWicket;
  expect(fow.length, 2);
  expect([fow[0].runs, fow[0].wickets, fow[0].legalBalls], [4, 1, 2]);
  // The wide costs no ball; the run-out's completed runs count.
  expect([fow[1].runs, fow[1].wickets, fow[1].legalBalls], [7, 2, 3]);
});
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test --no-pub test/scorecard_fow_test.dart`
Expected: FAIL — `fallsOfWicket` is not defined on `Innings`.

- [ ] **Step 3: Implement in `lib/models.dart`**

`FallOfWicket` as declared above. `Innings.fallsOfWicket` walks `overs` in order, adding `totalRuns` to a running total and `isLegal ? 1 : 0` to a running ball count, and on `isWicket` appends `FallOfWicket(runs: runningRuns, wickets: ++wickets, legalBalls: balls)`.

- [ ] **Step 4: Run it and watch it pass**

Run: `flutter test --no-pub test/scorecard_fow_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/models.dart test/scorecard_fow_test.dart
git commit -m "feat: derive the score at each fall of wicket"
```

---

### Task 2: `InningsBand`

**Files:**
- Modify: `lib/screens/widgets.dart` (add beside `TeamPill`)
- Test: `test/innings_band_test.dart` (create)

**Interfaces:**
- Produces: `class InningsBand extends StatelessWidget` with `const InningsBand({super.key, required String team, required int colorValue, required int? runs, required int? wickets, required int? balls, required bool selected, bool enabled = true, VoidCallback? onTap})`.
- `runs == null` renders `yet to bat` with no overs. Otherwise `'$runs/$wickets'` plus `(${CricketMath.ballsToOvers(balls!)})`.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('an unplayed innings is a locked band that cannot be tapped', (tester) async {
  var taps = 0;
  await tester.pumpWidget(MaterialApp(
    theme: UmpireTheme.light(),
    home: Scaffold(body: InningsBand(
      team: 'RED', colorValue: 0xFFD23B3B,
      runs: null, wickets: null, balls: null,
      selected: false, enabled: false, onTap: () => taps++,
    )),
  ));
  expect(find.text('RED'), findsOneWidget);
  expect(find.textContaining('yet to bat'), findsOneWidget);
  await tester.tap(find.text('RED'));
  expect(taps, 0);
});

testWidgets('a played innings reads score and overs', (tester) async {
  await tester.pumpWidget(MaterialApp(
    theme: UmpireTheme.light(),
    home: Scaffold(body: InningsBand(
      team: 'BLUE', colorValue: 0xFF1E6FD9,
      runs: 74, wickets: 6, balls: 44,
      selected: true, onTap: () {},
    )),
  ));
  expect(find.text('74/6'), findsOneWidget);
  expect(find.text('(7.2)'), findsOneWidget);
});
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test --no-pub test/innings_band_test.dart`
Expected: FAIL — `InningsBand` is not defined.

- [ ] **Step 3: Implement `InningsBand` in `lib/screens/widgets.dart`**

44dp min height, `radiusMd` (12) corners, 12h/8v padding. Selected: `Color(colorValue)` fill, white ink and white dot. Unselected: transparent, 1.5dp `surfaceOutline`, `onSurface` ink. Disabled: `lockedFill` / `lockedInk`, `onTap: null`. Team name `w900 14`; figure `w900 18` tabular; overs string 11 in `ink70` (white at 70% when selected). Wrap the content in a `Semantics` node labelled `'$team, $runs for $wickets, ${overs} overs'` (or `'$team, yet to bat'`), `button: enabled`, `selected: selected`.

- [ ] **Step 4: Run it and watch it pass**

Run: `flutter test --no-pub test/innings_band_test.dart`
Expected: PASS, both tests.

- [ ] **Step 5: Commit**

```bash
git add lib/screens/widgets.dart test/innings_band_test.dart
git commit -m "feat: add the innings band as the scorecard switcher"
```

---

### Task 3: The flat scorecard body

**Files:**
- Modify: `lib/screens/match_detail.dart` (replace `_header`, `_teamScore`, `_pills`, `_battingTable`, `_extrasRow`, `_bowlingTable`; keep `_resultLine`, `_resultInk`, `_nowLine`, `_dismissalLine`, `_hasBalls`, `_showBalls`, `_bowlerOfOver`)
- Test: `test/match_detail_test.dart` (extend)

**Interfaces:**
- Consumes: `InningsBand` (Task 2), `Innings.fallsOfWicket` (Task 1), `SectionBand`.
- Produces: nothing new for later tasks; the widget's public constructor is unchanged.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('lists only the batters who batted, and names the rest once', (tester) async {
  final s = fixture(overs: 2);
  final blue = s.squadForTeam('BLUE');
  s.setOpeners(blue[0].id, blue[1].id);
  s.setBowler(s.squadForTeam('RED')[0].id);
  s.score(action: 'RUNS', runs: 4);
  await phone(tester, ScorecardScreen(store: s, inningsNo: 1));

  // A1 and A2 batted; A3..A5 did not.
  expect(find.text('A5'), findsNothing);
  expect(find.textContaining('Yet to bat'), findsOneWidget);
  expect(find.textContaining('A5'), findsOneWidget); // once, inside that line
});

testWidgets('states the total once, under the extras', (tester) async {
  final s = fixture(overs: 2);
  final blue = s.squadForTeam('BLUE');
  s.setOpeners(blue[0].id, blue[1].id);
  s.setBowler(s.squadForTeam('RED')[0].id);
  s.score(action: 'RUNS', runs: 4);
  await phone(tester, ScorecardScreen(store: s, inningsNo: 1));
  expect(find.text('Total'), findsOneWidget);
  expect(find.textContaining('CRR'), findsWidgets);
});

testWidgets('heads both tables', (tester) async {
  final s = fixture(overs: 2);
  final blue = s.squadForTeam('BLUE');
  s.setOpeners(blue[0].id, blue[1].id);
  s.setBowler(s.squadForTeam('RED')[0].id);
  s.score(action: 'RUNS', runs: 4);
  await phone(tester, ScorecardScreen(store: s, inningsNo: 1));
  for (final h in ['R', 'B', '4s', '6s', 'SR', 'O', 'M', 'W', 'ECON']) {
    expect(find.text(h), findsWidgets, reason: 'missing column header $h');
  }
});
```

- [ ] **Step 2: Run them and watch them fail**

Run: `flutter test --no-pub test/match_detail_test.dart`
Expected: FAIL — `A5` is found twice (row + line), `Total` is absent, `ECON` is absent.

- [ ] **Step 3: Rewrite the tab body**

Order inside `_scorecardTab`: `InningsBand` (innings 1), 8dp, `InningsBand` (innings 2, `enabled: m.innings2 != null`), result line, live now-line, batting table, extras row, total row, yet-to-bat line, bowling table, fall of wickets, BALLS link. Both tables use one width set `34 / 34 / 34 / 34 / 50` and a `SectionBand` header (`BATTER` / `BOWLER` title, numeric labels right-aligned inside it). Batting rows from `sheet.battingCards` only; bowling rows from `sheet.bowlingCards` only. Build the fall-of-wickets line from `inn.fallsOfWicket` and render nothing when its length differs from `sheet.fallOfWickets.length`.

- [ ] **Step 4: Run them and watch them pass**

Run: `flutter test --no-pub test/match_detail_test.dart`
Expected: PASS. The existing `switches innings with the pills` test keeps passing because the bands carry the team names it taps.

- [ ] **Step 5: Commit**

```bash
git add lib/screens/match_detail.dart test/match_detail_test.dart
git commit -m "feat: one flat scorecard with a total and a fall of wickets"
```

---

### Task 4: Hosts and the small phone

**Files:**
- Modify: `lib/screens/scorecard.dart`, `lib/screens/break_result.dart` (two call sites)
- Test: `test/screens_layout_test.dart` (extend)

**Interfaces:**
- Consumes: `MatchDetail` (Task 3). No signature change.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('the scorecard fits a 320dp phone', (tester) async {
  tester.view.physicalSize = const Size(960, 1600);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  final s = fixture();
  final blue = s.squadForTeam('BLUE');
  s.setOpeners(blue[0].id, blue[1].id);
  s.setBowler(s.squadForTeam('RED')[0].id);
  s.score(action: 'RUNS', runs: 4);
  await tester.pumpWidget(MaterialApp(
    theme: UmpireTheme.light(),
    home: ScorecardScreen(store: s, inningsNo: 1),
  ));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
});
```

- [ ] **Step 2: Run it and watch it fail or pass for the wrong reason**

Run: `flutter test --no-pub test/screens_layout_test.dart`
Expected: incompletes until the host stops double-padding the card; a `RenderFlex overflowed` here is the real failure.

- [ ] **Step 3: Flatten the hosts**

`scorecard.dart`: remove the `RectCard` and the `Padding(all: 12)`; the scroll view's padding becomes `14 / 4 / 14 / 24` and `MatchDetail` is the direct child. `break_result.dart`: replace each `RectCard(padding: EdgeInsets.zero, child: Padding(all: 12, child: MatchDetail(...)))` with a 1px `Container(height: 1, color: context.tokens.borderRow)` above a bare `MatchDetail(...)`.

- [ ] **Step 4: Run it and watch it pass**

Run: `flutter test --no-pub test/screens_layout_test.dart`
Expected: PASS, no overflow exception.

- [ ] **Step 5: Commit**

```bash
git add lib/screens/scorecard.dart lib/screens/break_result.dart test/screens_layout_test.dart
git commit -m "refactor: render the scorecard flat on every host"
```

---

### Task 5: Contract, inventory, notes, version

**Files:**
- Modify: `DESIGN.md` §7 Tables, `docs/ui-inventory.html`, `APP.md`, `pubspec.yaml`

- [ ] **Step 1: Amend `DESIGN.md` §7 Tables**

Record: the team band is the innings switcher and states a score once; batting and bowling share the width set `34/34/34/34/50`; a Total row follows Extras; unplayed players are one `Yet to bat:` line, never rows; fall of wickets is a wrapped `score-wicket` line, omitted when the ball sequence disagrees with the sheet.

- [ ] **Step 2: Update the inventory**

Add a `screen.scorecard` card with the new layout mock; rewrite `summary.scorecard`'s paragraph to the new table contract.

- [ ] **Step 3: Rewrite the `APP.md` feature line in place**

The existing line already names the full-squad tables; change it to say only played players are listed with a `Yet to bat:` line, plus the total row and fall of wickets. Do not add a new bullet — the file is at 995/999 words.

- [ ] **Step 4: Bump the version**

`pubspec.yaml`: `version: 2.32.0+107`.

- [ ] **Step 5: Run every gate**

```bash
dart analyze lib
flutter analyze --no-pub
flutter test --no-pub
sh tool/check-master.sh
sh tool/check-ux.sh
./tool/ui-inventory.sh --no-open
```

Expected: all clean, `APP.md ok (v2.32.0)`.

- [ ] **Step 6: Look at it in the Linux loop**

```bash
./tool/flutter-live.sh linux &
id=$(xdotool search --onlyvisible --class cricket_scoring | head -1)
import -window "$id" /tmp/opencode/scorecard.png
```

Check the live innings, the innings break and the archive in light and dark at 412×915. Fix what the look shows before the phone install.

- [ ] **Step 7: Commit**

```bash
git add DESIGN.md docs/ui-inventory.html APP.md pubspec.yaml
git commit -m "docs: record the flat scorecard contract (2.32.0)"
```
