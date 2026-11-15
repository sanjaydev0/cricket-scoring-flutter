import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cricket_scoring/screens/widgets.dart';
import 'package:cricket_scoring/theme.dart';

/// The band is the scorecard's header and its innings switcher at once, so
/// both halves of that job are pinned here: what it says, and what it does.
void main() {
  Future<void> phone(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: UmpireTheme.light(),
        home: Scaffold(body: Column(children: [child])),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('an unplayed innings is locked and cannot be tapped', (
    tester,
  ) async {
    var taps = 0;
    await phone(
      tester,
      InningsBand(
        team: 'RED',
        colorValue: 0xFFD23B3B,
        runs: null,
        wickets: null,
        balls: null,
        selected: false,
        enabled: false,
        onTap: () => taps++,
      ),
    );
    expect(find.text('RED'), findsOneWidget);
    expect(find.text('yet to bat'), findsOneWidget);
    await tester.tap(find.text('RED'));
    await tester.pumpAndSettle();
    expect(taps, 0);
  });

  testWidgets('a played innings reads its score and overs once', (
    tester,
  ) async {
    var taps = 0;
    await phone(
      tester,
      InningsBand(
        team: 'BLUE',
        colorValue: 0xFF1E6FD9,
        runs: 74,
        wickets: 6,
        balls: 44,
        selected: true,
        onTap: () => taps++,
      ),
    );
    expect(find.text('74/6'), findsOneWidget);
    expect(find.text('(7.2)'), findsOneWidget);
    await tester.tap(find.text('74/6'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('announces one node per band for TalkBack', (tester) async {
    final handle = tester.ensureSemantics();
    await phone(
      tester,
      InningsBand(
        team: 'SURYA SPORTS',
        colorValue: 0xFF0F5C4A,
        runs: 74,
        wickets: 6,
        balls: 44,
        selected: true,
        onTap: () {},
      ),
    );
    expect(
      find.bySemanticsLabel('SURYA SPORTS, 74 for 6, (7.2) overs'),
      findsOneWidget,
    );
    handle.dispose();
  });
}
