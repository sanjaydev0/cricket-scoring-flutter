import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cricket_scoring/models.dart';
import 'package:cricket_scoring/screens/scoreboard.dart';
import 'package:cricket_scoring/screens/scorecard.dart';
import 'package:cricket_scoring/screens/scoring.dart';
import 'package:cricket_scoring/store.dart';
import 'package:cricket_scoring/theme.dart';

/// The scorecard as a scorecard: both teams' scores on one line, two pills to
/// switch innings, one innings' players at a time, and the chase numbers on
/// demand instead of as permanent chrome.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  /// A tracked match, `overs` overs long, both squads in.
  MatchStore fixture({int overs = 2}) {
    final s = MatchStore();
    s.hapticsOn = false;
    s.createClub(name: 'Gully Kings');
    final a = [for (var i = 1; i <= 5; i++) s.addPlayer(name: 'A$i')!.id];
    final b = [for (var i = 1; i <= 5; i++) s.addPlayer(name: 'B$i')!.id];
    s.draft = MatchConfig(
      teamA: 'BLUE',
      teamB: 'RED',
      totalOvers: overs,
      playersPerSide: 5,
      trackPlayers: true,
      squadA: a,
      squadB: b,
    );
    s.startMatch(s.draft);
    return s;
  }

  Future<void> phone(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: UmpireTheme.light(), home: child),
    );
    await tester.pumpAndSettle();
  }

  group('the score tile', () {
    testWidgets('has no progress bar and no permanent target banner', (
      tester,
    ) async {
      final s = fixture();
      s.setOpeners(s.squadForTeam('BLUE')[0].id, s.squadForTeam('BLUE')[1].id);
      s.setBowler(s.squadForTeam('RED')[0].id);
      await phone(
        tester,
        Scoreboard(
          match: s.match!,
          innings: s.innings!,
          preset: StylePreset.of('umpire'),
          scoreFamily: null,
        ),
      );
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.textContaining('TARGET'), findsNothing);
      // The numbers that stay on the tile.
      expect(find.text('OVERS'), findsOneWidget);
      expect(find.text('CRR'), findsOneWidget);
      expect(find.text('EXTRAS'), findsOneWidget);
    });

    testWidgets('tapping it shows the chase numbers, then they go away', (
      tester,
    ) async {
      final s = fixture(overs: 2);
      final blue = s.squadForTeam('BLUE');
      final red = s.squadForTeam('RED');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(red[0].id);
      // Hand-build the chase: a target, then the second innings under way.
      s.match!.target = 60;
      s.startSecondInnings();
      s.setOpeners(red[0].id, red[1].id);
      s.setBowler(blue[0].id);
      s.score(action: 'RUNS', runs: 1);

      await phone(
        tester,
        Scoreboard(
          match: s.match!,
          innings: s.innings!,
          preset: StylePreset.of('umpire'),
          scoreFamily: null,
        ),
      );
      expect(find.textContaining('TARGET'), findsNothing);

      // Tap the score box.
      await tester.tap(find.byKey(const ValueKey('hero-numerals')));
      await tester.pumpAndSettle();
      expect(find.textContaining('TARGET'), findsOneWidget);
      expect(find.textContaining('NEED'), findsOneWidget);
      expect(find.textContaining('RRR'), findsOneWidget);

      // It leaves again on its own.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('TARGET'), findsNothing);
    });
  });

  group('the scorecard screen', () {
    testWidgets('shows both scores and switches innings with the pills', (
      tester,
    ) async {
      final s = fixture(overs: 2);
      final blue = s.squadForTeam('BLUE');
      final red = s.squadForTeam('RED');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(red[0].id);
      s.score(action: 'RUNS', runs: 4);
      // The second innings begins (hand-built, so the break countdown that
      // follows a completed innings does not leave a timer running).
      s.match!.target = 60;
      s.startSecondInnings();
      s.setOpeners(red[0].id, red[1].id);
      s.setBowler(blue[0].id);
      s.score(action: 'SIX');

      await phone(tester, ScorecardScreen(store: s, inningsNo: 1));
      // Both teams' scores are on the header.
      expect(find.textContaining('4/0'), findsWidgets);
      expect(find.textContaining('6/0'), findsWidgets);
      // The first innings' batters are on the card.
      expect(find.textContaining('A1'), findsWidgets);

      // Switch to the second innings.
      await tester.tap(find.textContaining('RED').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('B1'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('lists only the batters who batted, and names the rest once', (
      tester,
    ) async {
      final s = fixture(overs: 2);
      final blue = s.squadForTeam('BLUE');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(s.squadForTeam('RED')[0].id);
      s.score(action: 'RUNS', runs: 4);

      await phone(tester, ScorecardScreen(store: s, inningsNo: 1));

      // A1 and A2 are at the crease, so they get rows. A5 never batted, so it
      // is not a row: it appears exactly once, inside the yet-to-bat line.
      expect(find.text('A5'), findsNothing);
      expect(find.textContaining('Yet to bat:'), findsOneWidget);
      expect(find.textContaining('A5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('states the total once, under the extras', (tester) async {
      final s = fixture(overs: 2);
      final blue = s.squadForTeam('BLUE');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(s.squadForTeam('RED')[0].id);
      s.score(action: 'RUNS', runs: 4);

      await phone(tester, ScorecardScreen(store: s, inningsNo: 1));

      expect(find.text('Extras'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.textContaining('CRR'), findsWidgets);
    });

    testWidgets('names the striker once, in the batting row', (tester) async {
      final s = fixture(overs: 2);
      final blue = s.squadForTeam('BLUE');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(s.squadForTeam('RED')[0].id);
      s.score(action: 'RUNS', runs: 4);

      await phone(tester, ScorecardScreen(store: s, inningsNo: 1));

      // A now line above the BATTER band used to repeat the crease pair and
      // the bowler's figures, all of which the two tables already state. The
      // striker's name must appear exactly once — his batting row.
      expect(find.textContaining('A1'), findsOneWidget);
      expect(find.textContaining('•'), findsNothing);
    });

    testWidgets('a bowler row carries no penalty subline', (tester) async {
      final s = fixture(overs: 2);
      final blue = s.squadForTeam('BLUE');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(s.squadForTeam('RED')[0].id);
      s.score(action: 'WIDE');
      expect(s.sheetFor(1)!.bowlingCards.first.penaltyRuns, greaterThan(0));

      await phone(tester, ScorecardScreen(store: s, inningsNo: 1));

      // The R column already includes the penalty; the subline that explained
      // it was removed, so the bowler row is one line: name and figures.
      expect(find.textContaining('penalty'), findsNothing);
    });

    testWidgets('heads both tables with the column labels', (tester) async {
      final s = fixture(overs: 2);
      final blue = s.squadForTeam('BLUE');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(s.squadForTeam('RED')[0].id);
      s.score(action: 'RUNS', runs: 4);

      await phone(tester, ScorecardScreen(store: s, inningsNo: 1));

      for (final h in ['R', 'B', '4s', '6s', 'SR', 'O', 'M', 'W', 'ECON']) {
        expect(find.text(h), findsWidgets, reason: 'missing column header $h');
      }
      // The bowling table used to start cold: figures with no header at all.
      expect(find.text('BATTER'), findsOneWidget);
      expect(find.text('BOWLER'), findsOneWidget);
    });

    testWidgets('a closed innings has no crease words', (tester) async {
      final s = fixture(overs: 2);
      final blue = s.squadForTeam('BLUE');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(s.squadForTeam('RED')[0].id);
      s.score(action: 'RUNS', runs: 1);
      // Close the innings without running the break countdown: the widget's
      // contract is "a closed innings has no crease", which is exactly this.
      s.match!.innings1.completed = true;

      await phone(tester, ScorecardScreen(store: s, inningsNo: 1));

      // The striker id survives the last ball, so without a completed-innings
      // guard the archive and the innings break would claim someone was still
      // facing. A closed innings says "not out" instead.
      expect(find.text('on strike'), findsNothing);
      expect(find.text('at the other end'), findsNothing);
      expect(find.text('not out'), findsNWidgets(2));
    });

    testWidgets('an untracked innings still renders both bands', (
      tester,
    ) async {
      final s = MatchStore();
      s.hapticsOn = false;
      s.createClub(name: 'Gully Kings');
      s.draft = MatchConfig(
        teamA: 'BLUE',
        teamB: 'RED',
        totalOvers: 2,
        playersPerSide: 5,
        trackPlayers: false,
      );
      s.startMatch(s.draft);
      s.score(action: 'RUNS', runs: 2);

      await phone(tester, ScorecardScreen(store: s, inningsNo: 1));

      expect(find.text('BLUE'), findsOneWidget);
      expect(find.text('RED'), findsOneWidget);
      expect(find.textContaining('yet to bat'), findsOneWidget);
      expect(
        find.textContaining('No player card saved for this innings'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the summary tab lists the top performers of each innings', (
      tester,
    ) async {
      final s = fixture(overs: 2);
      final blue = s.squadForTeam('BLUE');
      final red = s.squadForTeam('RED');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(red[0].id);
      s.score(action: 'FOUR');
      s.match!.target = 60;
      s.startSecondInnings();
      s.setOpeners(red[0].id, red[1].id);
      s.setBowler(blue[0].id);
      s.score(action: 'SIX');

      await phone(tester, ScorecardScreen(store: s, inningsNo: 1));
      await tester.tap(find.text('SUMMARY'));
      await tester.pumpAndSettle();
      expect(find.text('TOP PERFORMERS'), findsOneWidget);
      expect(find.textContaining('1st Inns'), findsOneWidget);
      expect(find.textContaining('2nd Inns'), findsOneWidget);
      expect(find.textContaining('SR:'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('the scoring screen', () {
    testWidgets('offers the batter picker by itself', (tester) async {
      final s = fixture();
      await phone(tester, ScoringScreen(s));
      // No tap: the picker is already there. Nothing is picked yet, so the
      // primary key names the missing work instead of pretending to start.
      expect(find.text('OPENERS + BOWLER'), findsOneWidget);
      expect(find.text('STRIKER'), findsOneWidget);
      expect(find.text('NON-STRIKER'), findsOneWidget);
      expect(find.text('BOWLER'), findsOneWidget);
      expect(find.text('PICK ALL THREE'), findsOneWidget);
      expect(find.text('START INNINGS'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('does not ask again once the openers are in', (tester) async {
      final s = fixture();
      final blue = s.squadForTeam('BLUE');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(s.squadForTeam('RED')[0].id);
      await phone(tester, ScoringScreen(s));
      expect(find.text('OPENERS + BOWLER'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('mid-over change', () {
    test('only the batting side is offered as a replacement', () {
      final s = fixture();
      final blue = s.squadForTeam('BLUE');
      final red = s.squadForTeam('RED');
      s.setOpeners(blue[0].id, blue[1].id);
      s.setBowler(red[0].id);
      final sheet = s.currentSheet!;
      final options = sheet.replacementOptions(blue[0].id, blue[1].id);
      for (final id in options) {
        expect(
          blue.any((p) => p.id == id),
          isTrue,
          reason: 'only the batting XI can come in',
        );
        expect(red.any((p) => p.id == id), isFalse);
      }
      // And the store refuses a fielder even if the UI is bypassed.
      expect(
        s.substituteBatter(atStrikerEnd: true, newcomerId: red[2].id),
        isNotNull,
      );
    });
  });
}
