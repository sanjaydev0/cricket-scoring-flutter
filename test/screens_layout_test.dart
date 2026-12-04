import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cricket_scoring/core/theme/app_tokens.dart';
import 'package:cricket_scoring/domain/players.dart';
import 'package:cricket_scoring/models.dart';
import 'package:cricket_scoring/screens/player_sheets.dart';
import 'package:cricket_scoring/screens/club.dart';
import 'package:cricket_scoring/screens/history.dart';
import 'package:cricket_scoring/screens/home.dart';
import 'package:cricket_scoring/screens/scorecard.dart';
import 'package:cricket_scoring/screens/scoring.dart';
import 'package:cricket_scoring/screens/setup.dart';
import 'package:cricket_scoring/screens/sheets.dart';
import 'package:cricket_scoring/screens/widgets.dart';
import 'package:cricket_scoring/store.dart';

/// The new screens must survive a narrow phone. A RenderFlex overflow is an
/// exception in a widget test, so these fail loudly instead of shipping a
/// screen with clipped rows.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  MatchStore fixture({int players = 6, bool openers = true}) {
    final s = MatchStore();
    s.hapticsOn = false;
    s.createClub(name: 'Gully Kings');
    final a = [
      for (var i = 1; i <= players; i++) s.addPlayer(name: 'Player $i')!.id,
    ];
    final b = [
      for (var i = 1; i <= players; i++) s.addPlayer(name: 'Batter $i')!.id,
    ];
    s.draft = MatchConfig(
      teamA: 'BLUE',
      teamB: 'RED',
      totalOvers: 3,
      playersPerSide: players,
      trackPlayers: true,
      squadA: a,
      squadB: b,
    );
    s.startMatch(s.draft);
    if (openers) {
      s.setOpeners(a[0], a[1]);
      s.setBowler(b[0]);
    }
    return s;
  }

  Future<void> phone(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: child));
    await tester.pumpAndSettle();
  }

  /// Scrolls the setup list until [finder] is on screen.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      250,
      scrollable: find.byType(Scrollable).first,
    );
  }

  testWidgets('the setup screen fits a phone with both squads', (tester) async {
    final s = fixture();
    await phone(tester, SetupScreen(s));
    // Tracking lives in the AppBar; turning it on reveals the squads tab.
    await tester.tap(find.text('TRACK STATS'));
    await tester.pumpAndSettle();
    expect(find.text('1. FORMAT & RULES'), findsOneWidget);
    expect(find.text('NEXT: PICK SQUADS'), findsOneWidget);
    await tester.tap(find.textContaining('2. SQUADS'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add player'), findsOneWidget);
    expect(find.text('START SCORING'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a player drafted to one squad leaves the pool', (tester) async {
    final s = fixture();
    await phone(tester, SetupScreen(s));
    await tester.tap(find.text('TRACK STATS'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('2. SQUADS'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PlayerRow, 'Batter 1'));
    await tester.pumpAndSettle();
    // He is on the BLUE board with his own escape hatches...
    expect(find.byTooltip('Remove from BLUE'), findsOneWidget);
    expect(find.byTooltip('Move to RED'), findsOneWidget);
    // ...and gone from the pool, so nobody can be drafted twice.
    expect(find.text('Batter 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a picked player is a spine and a radio, not a dark plate', (
    tester,
  ) async {
    final s = fixture();
    await phone(tester, SetupScreen(s));
    await tester.tap(find.text('TRACK STATS'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('2. SQUADS'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PlayerRow, 'Batter 1'));
    await tester.pumpAndSettle();

    final row = find.widgetWithText(PlayerRow, 'Batter 1');
    // The affordance is a radio on the right, and it is filled once picked.
    expect(
      find.descendant(
        of: row,
        matching: find.byIcon(Icons.radio_button_checked),
      ),
      findsOneWidget,
    );
    // The pool offers two named assign keys per row instead of a bare radio:
    // "which team?" is answered at the row, not by remembering the open tab.
    expect(find.byType(AssignTeamBtn), findsWidgets);

    final box = tester.widget<Container>(
      find.descendant(of: row, matching: find.byType(Container)).first,
    );
    final deco = box.decoration! as BoxDecoration;
    // Selection never inverts the row: no primaryFill plate behind the name.
    expect(deco.color, isNot(DesignTokens.light.primaryFill));
    // It is a 4dp solid spine in the active team's colour instead, painted
    // over the row rule so a stack of picks reads as one continuous bar.
    final border =
        (box.foregroundDecoration! as BoxDecoration).border! as Border;
    expect(border.left.width, 4);
    expect(border.left.color, const Color(MatchStore.teamAColor));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a full XI disables its key and a full match hides the pool', (
    tester,
  ) async {
    final s = fixture();
    s.draft.playersPerSide = 2;
    await phone(tester, SetupScreen(s));
    await tester.tap(find.text('TRACK STATS'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('2. SQUADS'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PlayerRow, 'Batter 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PlayerRow, 'Batter 2'));
    await tester.pumpAndSettle();

    // The board grew, so bring the pool back into view before reading it.
    Future<void> revealPoolRow(String name) => tester.scrollUntilVisible(
      find.widgetWithText(PlayerRow, name),
      160,
      scrollable: find.byType(Scrollable).first,
    );

    AssignTeamBtn keyFor(String tag) => tester
        .widgetList<AssignTeamBtn>(find.byType(AssignTeamBtn))
        .firstWhere((b) => b.label == tag);

    await revealPoolRow('Player 1');
    expect(keyFor('+BLUE').enabled, isFalse, reason: 'BLUE is at cap');
    expect(keyFor('+RED').enabled, isTrue, reason: 'RED still has room');

    // One full XI does not close the pool: the other side still drafts.
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(PlayerRow, 'Player 1'),
        matching: find.text('+RED'),
      ),
    );
    await tester.pumpAndSettle();
    await revealPoolRow('Player 2');
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(PlayerRow, 'Player 2'),
        matching: find.text('+RED'),
      ),
    );
    await tester.pumpAndSettle();

    // Both full: the pool is gone rather than a column of greyed names.
    expect(find.textContaining('BOTH XIs FULL'), findsOneWidget);
    expect(find.widgetWithText(PlayerRow, 'Player 3'), findsNothing);

    // Freeing a slot brings it straight back.
    await tester.ensureVisible(find.byTooltip('Remove from BLUE').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove from BLUE').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('BOTH XIs FULL'), findsNothing);
    await revealPoolRow('Player 3');
    expect(find.widgetWithText(PlayerRow, 'Player 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tracking off hides the squads tab and offers start', (
    tester,
  ) async {
    final s = fixture();
    await phone(tester, SetupScreen(s));
    expect(find.textContaining('2. SQUADS'), findsNothing);
    expect(find.text('START SCORING'), findsOneWidget);
    await scrollTo(tester, find.text('DOUBLE-SIDE'));
    expect(find.text('WIDE PENALTY'), findsOneWidget);
    expect(find.text('ADV EXTRAS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide and no-ball penalties are 0 or +1, never +2', (
    tester,
  ) async {
    final s = fixture();
    await phone(tester, SetupScreen(s));
    // ensureVisible centres the chip in the viewport; scrollUntilVisible alone
    // can park it half-under the footer, where a tap misses.
    await tester.ensureVisible(find.text('WIDE PENALTY'));
    await tester.pumpAndSettle();

    RuleChip chip(String label) => tester
        .widgetList<RuleChip>(find.byType(RuleChip))
        .firstWhere((c) => c.label.toLowerCase() == label.toLowerCase());

    expect(chip('Wide penalty').value, '+1');
    expect(chip('No-ball penalty').value, '+0');

    await tester.tap(find.text('WIDE PENALTY'));
    await tester.pumpAndSettle();
    expect(chip('Wide penalty').value, '+0', reason: 'one tap clears it');

    await tester.tap(find.text('WIDE PENALTY'));
    await tester.pumpAndSettle();
    expect(chip('Wide penalty').value, '+1', reason: 'and one tap restores it');
    expect(find.text('+2'), findsNothing, reason: 'the game has no +2 wide');

    // The no-ball key behaves the same way, from the other starting value.
    await tester.tap(find.text('NO-BALL PENALTY'));
    await tester.pumpAndSettle();
    expect(chip('No-ball penalty').value, '+1');
    await tester.tap(find.text('NO-BALL PENALTY'));
    await tester.pumpAndSettle();
    expect(chip('No-ball penalty').value, '+0');
    expect(find.text('+2'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the squad pool leads with the most-played players', (
    tester,
  ) async {
    final s = fixture();
    s.playerAppearances[s.clubRoster
            .firstWhere((p) => p.name == 'Player 4')
            .id] =
        9;
    await phone(tester, SetupScreen(s));
    await tester.tap(find.text('TRACK STATS'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('2. SQUADS'));
    await tester.pumpAndSettle();
    final top = tester
        .getTopLeft(find.widgetWithText(PlayerRow, 'Player 4'))
        .dy;
    final next = tester
        .getTopLeft(find.widgetWithText(PlayerRow, 'Batter 1'))
        .dy;
    expect(top, lessThan(next), reason: 'most innings played comes first');
    // Picking is not a sort key: the pool does not reshuffle under the thumb.
    await tester.tap(find.widgetWithText(PlayerRow, 'Player 4'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.widgetWithText(PlayerRow, 'Player 2'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.getTopLeft(find.widgetWithText(PlayerRow, 'Player 1')).dy,
      lessThan(
        tester.getTopLeft(find.widgetWithText(PlayerRow, 'Player 2')).dy,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the board drafts, swaps and undoes without leaving the list', (
    tester,
  ) async {
    final s = fixture();
    await phone(tester, SetupScreen(s));
    await tester.tap(find.text('TRACK STATS'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('2. SQUADS'));
    await tester.pumpAndSettle();

    Finder keyIn(String player, String label) => find.descendant(
      of: find.widgetWithText(PlayerRow, player),
      matching: find.text(label),
    );

    await tester.tap(keyIn('Batter 1', '+BLUE'));
    await tester.pumpAndSettle();
    expect(find.text('1/6'), findsOneWidget);
    expect(find.byTooltip('Remove from BLUE'), findsOneWidget);
    expect(find.byTooltip('Move to RED'), findsOneWidget);
    expect(find.textContaining('Added Batter 1 to TEAM A'), findsOneWidget);

    // Oops — wrong team. One tap moves him across.
    await tester.tap(find.byTooltip('Move to RED'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from BLUE'), findsNothing);
    expect(find.byTooltip('Remove from RED'), findsOneWidget);
    expect(find.textContaining('Moved Batter 1 to TEAM B'), findsOneWidget);

    // Off the squad entirely.
    await tester.tap(find.byTooltip('Remove from RED'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from RED'), findsNothing);
    expect(find.textContaining('Removed Batter 1 from TEAM B'), findsOneWidget);

    // UNDO restores the shape before the removal: back on RED.
    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from RED'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the players sheet fits and shows the crease', (tester) async {
    final s = fixture();
    await phone(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showPlayerStatsSheet(context, s),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Batter 1'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the innings-start sheet fits a phone with a full XI', (
    tester,
  ) async {
    final s = fixture(players: 15, openers: false);
    await phone(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showInningsStartSheet(context, s),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Three answers, one list: the slots and the footer must both survive a
    // 360dp-wide phone with fifteen names to scroll.
    expect(find.text('STRIKER'), findsOneWidget);
    expect(find.text('NON-STRIKER'), findsOneWidget);
    expect(find.text('BOWLER'), findsOneWidget);
    expect(find.text('CLEAR ALL'), findsOneWidget);
    expect(find.text('PICK ALL THREE'), findsOneWidget);
    expect(find.text('Player 1'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the archive detail is one compact innings, not a wall', (
    tester,
  ) async {
    final s = fixture();
    s.score(action: 'FOUR');
    s.score(action: 'DOT');
    await phone(
      tester,
      ArchiveDetail(match: s.match!, sheets: {'1': s.currentSheet!}),
    );
    // Both scores are on the header, and the team pills switch innings.
    expect(find.text('SCORECARD'), findsWidgets);
    expect(find.text('SUMMARY'), findsOneWidget);
    expect(find.text('BLUE'), findsWidgets);
    expect(find.text('RED'), findsWidgets);
    // The ball-by-wall of coloured badges is gone from the page: it is one
    // link away now.
    expect(find.byType(BallBadge), findsNothing);
    expect(find.text('BALLS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the scorecard fits and lists both sides', (tester) async {
    final s = fixture();
    s.score(action: 'FOUR');
    await phone(tester, ScorecardScreen(store: s, inningsNo: 1));
    expect(find.text('BOWLER'), findsOneWidget);
    expect(find.text('BATTER'), findsOneWidget);
    expect(find.text('SCORECARD'), findsWidgets);
    expect(find.text('SUMMARY'), findsOneWidget);
    // Both teams are on screen at the top, as scores — never as two cards of
    // players.
    expect(find.text('BLUE'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the scorecard shows one innings at a time', (tester) async {
    final s = fixture();
    s.score(action: 'FOUR');
    await phone(tester, ScorecardScreen(store: s, inningsNo: 1));
    // Player 1 batted; the pill says so.
    expect(find.textContaining('Batter 1'), findsWidgets);
    // The second innings has not started: its pill says so and is dimmed.
    expect(find.text('yet to bat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the scorecard survives a 320dp phone', (tester) async {
    final s = fixture();
    s.score(action: 'SIX');
    tester.view.physicalSize = const Size(960, 1600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: ScorecardScreen(store: s, inningsNo: 1)),
    );
    await tester.pumpAndSettle();
    // Both header bands, both table bands and the five numeric columns have
    // to fit without a RenderFlex overflow on the smallest phone we target.
    expect(find.text('BATTER'), findsOneWidget);
    expect(find.text('ECON'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the summary tab lists the top performers', (tester) async {
    final s = fixture();
    s.score(action: 'FOUR');
    await phone(tester, ScorecardScreen(store: s, inningsNo: 1));
    await tester.tap(find.text('SUMMARY'));
    await tester.pumpAndSettle();
    expect(find.text('TOP PERFORMERS'), findsOneWidget);
    expect(find.textContaining('SR:'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('home fits a phone, empty and with a live match', (tester) async {
    await phone(tester, HomeScreen(MatchStore()));
    expect(find.text('CRICSCORE'), findsOneWidget);
    expect(find.text('START NEW MATCH'), findsOneWidget);
    expect(find.text('ARCHIVES'), findsOneWidget);
    // The identity plate reports what is actually stored, not a slogan.
    expect(find.textContaining('OFFLINE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home leads with the live match when one is in play', (
    tester,
  ) async {
    final s = fixture();
    s.score(action: 'FOUR');
    await phone(tester, HomeScreen(s));
    expect(find.textContaining('LIVE'), findsOneWidget);
    // The score is on the card, so a resume never needs a second screen.
    expect(find.text('4/0'), findsOneWidget);
    expect(find.textContaining('CRR'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('the club screen lists the roster as one table', (tester) async {
    final s = MatchStore();
    s.createClub(name: 'Gully Kings');
    for (var i = 1; i <= 8; i++) {
      s.addPlayer(name: 'Player $i');
    }
    await phone(tester, ClubScreen(s));
    expect(find.text('CLUB'), findsWidgets);
    // The roster is a single card of rows, not a card per player.
    expect(find.textContaining('Player 1'), findsWidgets);
    await tester.tap(find.text('STATS'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No matches yet'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty club offers to create one', (tester) async {
    await phone(tester, ClubScreen(MatchStore()));
    expect(find.text('CREATE CLUB'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the club screen shows the roster without an inline form', (
    tester,
  ) async {
    final s = fixture();
    await phone(tester, ClubScreen(s));
    // Two keys replace the old four-row creation form.
    expect(find.text('+ ADD PLAYER'), findsOneWidget);
    expect(find.text('BULK ADD'), findsOneWidget);
    // The roster is on the first paint, not behind the form.
    expect(find.text('Player 1'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<BattingStyle>), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);

    await tester.tap(find.text('+ ADD PLAYER'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('Right-hand bat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the settings sheet offers slabs, not chips', (tester) async {
    final s = fixture();
    await phone(tester, HomeScreen(s));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    expect(find.text('Umpire Pro'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('an archive row carries both innings and fits a phone', (
    tester,
  ) async {
    final s = fixture();
    s.score(action: 'FOUR');
    final rec = s.match!.toJson();
    rec['savedAt'] = DateTime.now().toIso8601String();
    SharedPreferences.setMockInitialValues({
      MatchStore.kHistory: jsonEncode([rec]),
    });
    await phone(tester, HistoryScreen(MatchStore()));
    // The result line names the winner and both innings scores on one row.
    expect(find.textContaining('WON'), findsOneWidget);
    expect(find.textContaining('BLUE'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('the overs sheet lists one row per over on a phone', (
    tester,
  ) async {
    final s = fixture();
    s.score(action: 'FOUR');
    s.score(action: 'SIX');
    await phone(
      tester,
      Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: RectBtn(
              onTap: () => showOversSheet(ctx, s),
              child: const Text('OVERS'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OVERS'));
    await tester.pumpAndSettle();
    expect(find.text('OVERS HISTORY'), findsOneWidget);
    expect(find.textContaining('OVER 01'), findsOneWidget);
    // The scorecard shortcut is a key, not a text link.
    expect(find.text('SCORECARD'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the live crease strip names all three at the crease', (
    tester,
  ) async {
    final s = fixture();
    await phone(tester, ScoringScreen(s));

    final striker = find.byKey(const Key('crease-striker'));
    final nonStriker = find.byKey(const Key('crease-nonstriker'));
    final bowler = find.byKey(const Key('crease-bowler'));
    expect(striker, findsOneWidget);
    expect(nonStriker, findsOneWidget);
    expect(bowler, findsOneWidget);

    expect(
      find.descendant(of: striker, matching: find.textContaining('Player 1')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: nonStriker,
        matching: find.textContaining('Player 2'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bowler, matching: find.textContaining('Batter 1')),
      findsOneWidget,
    );
    // Only the striker's cell carries the star, so the two ends never read
    // the same at a glance.
    expect(
      find.descendant(of: striker, matching: find.textContaining('★')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: nonStriker, matching: find.textContaining('★')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the striker cell opens the batter sheet with SWAP ENDS', (
    tester,
  ) async {
    final s = fixture();
    await phone(tester, ScoringScreen(s));
    await tester.tap(find.byKey(const Key('crease-striker')));
    await tester.pumpAndSettle();

    expect(find.text('SWAP ENDS'), findsOneWidget);
    expect(find.text('CHANGE BATTER'), findsOneWidget);
    expect(find.text('RETIRE OUT'), findsOneWidget);

    // The swap is the store's, not a UI rearrangement: the star moves ends.
    await tester.tap(find.text('SWAP ENDS'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('crease-striker')),
        matching: find.textContaining('Player 2'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the crease bowler row opens the bowler picker', (tester) async {
    final s = fixture();
    await phone(tester, ScoringScreen(s));
    await tester.tap(find.byKey(const Key('crease-bowler')));
    await tester.pumpAndSettle();
    expect(find.text('CHANGE BOWLER'), findsOneWidget);
    expect(find.text('Tap a name; they bowl the whole over.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the scoring screen fits 320dp with every dock key', (
    tester,
  ) async {
    final s = fixture();
    s.setAdvancedExtras(true);
    tester.view.physicalSize = const Size(960, 1600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: ScoringScreen(s)));
    await tester.pumpAndSettle();
    // Four keys on the narrowest phone we target: players, undo, extras, config.
    for (final label in ['PLAYERS', 'UNDO', 'EXTRAS', 'CONFIG']) {
      expect(
        find.widgetWithText(RectBtn, label),
        findsOneWidget,
        reason: '$label is a dock key',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the wicket dialog fits six dismissal keys on a phone', (
    tester,
  ) async {
    final s = fixture();
    await phone(
      tester,
      Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: RectBtn(
              onTap: () => showWicketDialog(ctx, s),
              child: const Text('WICKET'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('WICKET'));
    await tester.pumpAndSettle();
    expect(find.text('SELECT WICKET TYPE'), findsOneWidget);
    expect(find.text('CANCEL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
