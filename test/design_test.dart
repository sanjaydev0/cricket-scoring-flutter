import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cricket_scoring/screens/widgets.dart';
import 'package:cricket_scoring/store.dart';
import 'package:cricket_scoring/theme.dart';

/// The design rules that are easy to break by accident: a name row is a
/// target, the app is used one-handed in the sun, and a control that is
/// pressed must look pressed.
void main() {
  /// The app's own theme, not a bare MaterialApp: the tokens only exist as a
  /// ThemeExtension, so a widget test has to install the real thing.
  Widget app(Widget child) => MaterialApp(
    theme: UmpireTheme.light(),
    home: Scaffold(body: child),
  );

  testWidgets('a name row is a 48dp target, not a line of text', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(const PlayerRow(name: 'Ravi Kumar', subtitle: 'Right-hand bat')),
    );
    expect(
      tester.getSize(find.byType(PlayerRow)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('a locked row is a solid fill with full-contrast ink', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const PlayerRow(
          name: 'Sanjay',
          subtitle: 'just bowled',
          enabled: false,
        ),
      ),
    );

    final tokens = UmpireTheme.light().extension<DesignTokens>()!;
    final box = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(PlayerRow),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = box.decoration! as BoxDecoration;
    expect(
      decoration.color,
      tokens.lockedFill,
      reason: 'locked rows are a solid fill, never an opacity',
    );
    final border = decoration.border! as Border;
    expect(
      border.bottom.color,
      tokens.borderRow,
      reason: 'the row rule is 1px solid borderRow, not a 50% hairline',
    );

    final name = tester.widget<Text>(find.text('Sanjay'));
    expect(
      name.style!.color,
      tokens.lockedInk,
      reason: 'the name keeps full contrast against its own fill',
    );

    // And it says why it will not respond.
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
  });

  testWidgets('a selected row is a spine and a radio, not a plate', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(const PlayerRow(name: 'Rohit Sharma', selected: true, onTap: _noop)),
    );
    final theme = UmpireTheme.light();
    final tokens = theme.extension<DesignTokens>()!;
    final box = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(PlayerRow),
            matching: find.byType(Container),
          )
          .first,
    );
    final deco = box.decoration! as BoxDecoration;
    // Selection never inverts the row: a column of dark plates read as an
    // event and lost the name in sunlight.
    expect(deco.color, isNot(tokens.primaryFill));
    expect(
      tester.widget<Text>(find.text('Rohit Sharma')).style!.color,
      theme.colorScheme.onSurface,
    );
    // The state is a 4dp solid spine plus a filled radio — a shape, not a
    // tint, and not colour alone. The spine is a foreground border so the row
    // rule cannot notch it.
    final fg = box.foregroundDecoration! as BoxDecoration;
    final border = fg.border! as Border;
    expect(border.left.width, 4);
    expect(border.left.color, tokens.primaryFill);
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
  });

  test('both themes register the roles and the roles flip', () {
    final light = UmpireTheme.light().extension<DesignTokens>();
    final dark = UmpireTheme.dark().extension<DesignTokens>();
    expect(light, isNotNull, reason: 'light theme must register DesignTokens');
    expect(dark, isNotNull, reason: 'dark theme must register DesignTokens');
    expect(light!.lockedFill, isNot(dark!.lockedFill));
    expect(light.lockedInk, isNot(dark.lockedInk));
    expect(light.statGoodInk, isNot(dark.statGoodInk));
    expect(light.statWarnInk, isNot(dark.statWarnInk));
    expect(light.surfaceOutline, isNot(dark.surfaceOutline));
    expect(light.scaffoldBg, isNot(dark.scaffoldBg));
    expect(light.accent, isNot(dark.accent));
    expect(light.surfaceTint, isNot(dark.surfaceTint));
    expect(light.ink70, isNot(dark.ink70));
    expect(light.mutedInk, light.ink70, reason: 'mutedInk is ink70');
  });

  test('the night canvas is pure black and the day canvas is not', () {
    final light = UmpireTheme.light().extension<DesignTokens>()!;
    final dark = UmpireTheme.dark().extension<DesignTokens>()!;
    expect(dark.scaffoldBg, const Color(0xFF000000));
    expect(light.scaffoldBg, isNot(const Color(0xFF000000)));
  });

  test('the depth edge is opaque and reads against its own face', () {
    for (final t in [
      UmpireTheme.light().extension<DesignTokens>()!,
      UmpireTheme.dark().extension<DesignTokens>()!,
    ]) {
      for (final face in [t.surfaceTint, t.primaryFill, t.accent]) {
        final edge = t.edgeOf(face);
        expect(edge.a, 1.0, reason: 'an edge is a solid colour, not an alpha');
        expect(
          edge,
          isNot(face),
          reason: 'an edge that matches its face is flat',
        );
      }
    }
  });

  group('the chrome kit', () {
    testWidgets('a rect card is flat: no Card, no elevation', (tester) async {
      await tester.pumpWidget(app(const RectCard(child: Text('MATCH FORMAT'))));
      expect(find.byType(Card), findsNothing);
      final tokens = UmpireTheme.light().extension<DesignTokens>()!;
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(RectCard),
              matching: find.byType(Container),
            )
            .first,
      );
      final deco = box.decoration! as BoxDecoration;
      expect(deco.color, tokens.surface);
      expect((deco.border! as Border).top.color, tokens.surfaceOutline);
    });

    testWidgets('a settings row is a 56dp target and a locked one is solid', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const Column(
            children: [
              SettingsRow(label: 'Sound', subtitle: 'Single quick bleeps'),
              SettingsRow(
                label: 'Battery saver',
                subtitle: 'No celebration',
                locked: true,
                last: true,
              ),
            ],
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(SettingsRow).first).height,
        greaterThanOrEqualTo(56),
      );
      final tokens = UmpireTheme.light().extension<DesignTokens>()!;
      final locked = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(SettingsRow).last,
              matching: find.byType(Container),
            )
            .first,
      );
      expect((locked.decoration! as BoxDecoration).color, tokens.lockedFill);
      expect(find.byIcon(Icons.lock), findsOneWidget);
    });

    testWidgets('a rect toggle is a 48dp target that states its value', (
      tester,
    ) async {
      var v = false;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => app(
            RectToggle(
              value: v,
              semanticsLabel: 'Dark mode',
              onChanged: (x) => setState(() => v = x),
            ),
          ),
        ),
      );
      final target = tester.getSize(find.byType(InkWell));
      expect(target.width, greaterThanOrEqualTo(48));
      expect(target.height, greaterThanOrEqualTo(48));
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();
      expect(v, isTrue);
      final tokens = UmpireTheme.light().extension<DesignTokens>()!;
      final track = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      expect(track.decoration! as BoxDecoration, isNotNull);
      expect(
        (track.decoration! as BoxDecoration).color,
        tokens.accent,
        reason: 'an on toggle is the accent, not the black plate',
      );
    });

    testWidgets('a section band is a solid slab, not a grey caption', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(const SectionBand('Format', trailing: '6 v 6')),
      );
      final tokens = UmpireTheme.light().extension<DesignTokens>()!;
      final band = tester.widget<Container>(find.byType(Container).first);
      expect(band.color, tokens.primaryFill);
      expect(find.text('FORMAT'), findsOneWidget);
      expect(find.text('6 v 6'), findsOneWidget);
    });

    testWidgets('a settings row with a toggle flips it from the label', (
      tester,
    ) async {
      var v = false;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => app(
            SettingsRow(
              label: 'Track players + stats',
              trailing: RectToggle(
                value: v,
                onChanged: (x) => setState(() => v = x),
              ),
            ),
          ),
        ),
      );
      // The row is the target, not just the 48dp knob.
      await tester.tap(find.text('Track players + stats'));
      await tester.pumpAndSettle();
      expect(v, isTrue);
    });

    testWidgets('a sheet header bands in a team colour or sits flat', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          Column(
            children: [
              const SheetHeader(title: 'Openers + Bowler', caption: 'Lions'),
              SheetHeader(
                title: 'Over done',
                band: const Color(MatchStore.teamAColor),
                onClose: () {},
              ),
            ],
          ),
        ),
      );
      expect(find.text('OPENERS + BOWLER'), findsOneWidget);
      expect(find.text('OVER DONE'), findsOneWidget);
      expect(find.byTooltip('Close'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a detail row is a 48dp target too', (tester) async {
    await tester.pumpWidget(
      app(
        const DetailRow(
          title: 'Ravi Kumar',
          subtitle: 'Right-hand bat • Off spin',
          valueLabel: 'MATCHES',
          value: '14',
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(DetailRow)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('a keypad key is a 72dp target', (tester) async {
    await tester.pumpWidget(
      app(const KeyBtn(label: '4', sub: 'FOUR', onTap: null)),
    );
    expect(
      tester.getSize(find.byType(KeyBtn)).height,
      greaterThanOrEqualTo(72),
    );
  });

  testWidgets('the detail row shows the value under its label', (tester) async {
    await tester.pumpWidget(
      app(
        const DetailRow(
          title: 'Ravi Kumar',
          subtitle: 'Right-hand bat',
          valueLabel: 'MATCHES',
          value: '14',
        ),
      ),
    );
    expect(find.text('MATCHES'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
  });

  testWidgets('a pressed plate travels into its edge and never reflows', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Center(
          child: SizedBox(
            width: 160,
            height: 52,
            child: RectBtn(onTap: _noop, child: Text('GO')),
          ),
        ),
      ),
    );
    final before = tester.getSize(find.byType(RectBtn));
    expect(
      tester.widget<RaisedPlate>(find.byType(RaisedPlate)).pressed,
      isFalse,
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(RectBtn)),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // The face has moved into the bevel...
    expect(
      tester.widget<RaisedPlate>(find.byType(RaisedPlate)).pressed,
      isTrue,
    );
    // ...but the control's box is byte-identical, so a keypad grid cannot jump.
    expect(tester.getSize(find.byType(RectBtn)), before);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(
      tester.widget<RaisedPlate>(find.byType(RaisedPlate)).pressed,
      isFalse,
    );
    expect(tester.getSize(find.byType(RectBtn)), before);
  });

  testWidgets('a choice slab is a plate when chosen, an outline when not', (
    tester,
  ) async {
    var chosen = false;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => app(
          ChoiceSlab(
            label: 'All-rounder',
            selected: chosen,
            onTap: () => setState(() => chosen = !chosen),
          ),
        ),
      ),
    );
    final tokens = UmpireTheme.light().extension<DesignTokens>()!;
    BoxDecoration decoOf() =>
        tester
                .widget<Container>(
                  find
                      .descendant(
                        of: find.byType(ChoiceSlab),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration!
            as BoxDecoration;

    expect(decoOf().color, tokens.surface);
    expect((decoOf().border! as Border).top.color, tokens.surfaceOutline);

    await tester.tap(find.text('All-rounder'));
    await tester.pumpAndSettle();

    expect(chosen, isTrue);
    expect(decoOf().color, tokens.primaryFill);
    // A chip is a pill; this is not. The 8px rect radius is the whole point.
    expect(decoOf().borderRadius, BorderRadius.circular(8));
  });
}

void _noop() {}
