import 'package:flutter/material.dart';

/// Spacing + radii contract. Widgets read `context.spacing.xs` etc. instead
/// of raw numbers, so a screen rebuild stays on the 4/8/16/24/32 grid.
@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double radiusSm;
  final double radiusMd;
  final double radiusLg;

  const AppSpacing({
    this.xs = 4.0,
    this.sm = 8.0,
    this.md = 16.0,
    this.lg = 24.0,
    this.xl = 32.0,
    this.radiusSm = 8.0,
    this.radiusMd = 12.0,
    this.radiusLg = 18.0,
  });

  @override
  AppSpacing copyWith({
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
  }) {
    return AppSpacing(
      xs: xs ?? this.xs,
      sm: sm ?? this.sm,
      md: md ?? this.md,
      lg: lg ?? this.lg,
      xl: xl ?? this.xl,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
    );
  }

  @override
  AppSpacing lerp(ThemeExtension<AppSpacing>? other, double t) {
    if (other is! AppSpacing) return this;
    return AppSpacing(
      xs: xs + (other.xs - xs) * t,
      sm: sm + (other.sm - sm) * t,
      md: md + (other.md - md) * t,
      lg: lg + (other.lg - lg) * t,
      xl: xl + (other.xl - xl) * t,
      radiusSm: radiusSm + (other.radiusSm - radiusSm) * t,
      radiusMd: radiusMd + (other.radiusMd - radiusMd) * t,
      radiusLg: radiusLg + (other.radiusLg - radiusLg) * t,
    );
  }
}

/// Semantic colour roles for the rules in `DESIGN.md`. A widget asks for a
/// role ("the fill behind a locked row") and never for a hex value, so the same
/// widget is legible on the paper theme and on the night theme.
///
/// This is a [ThemeExtension] on purpose: the old `const DesignTokens()` was
/// theme-blind, which is how a light-mode `#E2E8F0` slab ends up on near-black.
@immutable
class DesignTokens extends ThemeExtension<DesignTokens> {
  /// Primary CTA fill (scoreboard-style near-black in both themes).
  final Color primaryFill;
  final Color onPrimaryFill;

  /// Structural border: 1.5px around a card, sheet section or tile. Strong
  /// enough to read in direct sun, where a 1px 50%-alpha hairline vanishes.
  final Color surfaceOutline;

  /// Inner divider between rows of the same table/list. Solid, 1px, never
  /// alpha-blended — the row rule is a rule, not a suggestion.
  final Color borderRow;

  /// Solid fill behind a locked or disabled row. A fill, not an opacity, so
  /// the name stays readable at 10,000 lux.
  final Color lockedFill;

  /// Ink on [lockedFill]. Full contrast against its own fill.
  final Color lockedInk;

  /// Positive derived figure (wickets taken, a completed XI slot) as text.
  final Color statGoodInk;

  /// Pill fill when a positive figure needs to sit on a surface.
  final Color statGoodFill;

  /// Economy / strike-rate style advisory figure as text. Never bare amber.
  final Color statWarnInk;

  /// App canvas behind cards. Light is a bright neutral, not white: white
  /// everywhere halates in midday sun and erases the card edges, so the card
  /// has to earn its separation by luminance instead of by a heavy border.
  final Color scaffoldBg;

  /// Card, sheet and uncommitted-control fill. Always sits ON [scaffoldBg].
  final Color surface;

  /// Primary body ink: names, titles, values. Full contrast on [surface].
  final Color onSurface;

  /// Ink step 90: a heading that wants to sit just under [onSurface] without
  /// turning grey — table headers, sheet titles over a tinted band.
  final Color ink90;

  /// Ink step 70: subtitles, reasons, captions, empty-state body. A real ink
  /// role, never `onSurface` multiplied by an alpha (Ink-Not-Tint Rule).
  final Color ink70;

  /// Ink step 40: faint marks only — an inactive glyph, a dashed placeholder,
  /// a "did not bat" dash. Never body copy: 2.9:1 on paper.
  final Color ink40;

  /// Secondary ink under its historical name. Aliases [ink70] so the ladder
  /// has one set of values and the Ink-Not-Tint Rule has one implementation.
  Color get mutedInk => ink70;

  /// Tinted card, section band and raised panel fill. One step off [surface],
  /// always opaque: a wash built from alpha is a smudge in direct sun.
  final Color surfaceTint;

  /// The single accent: selection, active navigation, links, focus rings.
  /// Never a page wash, never a cricket event, never the "go" plate.
  final Color accent;

  /// Ink on [accent]. Travels with the fill so contrast is not re-derived.
  final Color onAccent;

  /// Solid fill behind a selected row when the row must not become a
  /// [primaryFill] slab — a lighter accent step, still fully opaque.
  final Color accentWash;

  /// The neutral a raised control's edge mixes toward, and how far. Mid-grey on
  /// purpose: an edge mixes *away* from its face in both directions, so a white
  /// plate on black gets a darker edge and a black plate on paper a lighter one.
  final Color edgeShade;
  final double edgeMix;

  /// The solid edge under a raised control: the face colour mixed toward
  /// [edgeShade] by [edgeMix]. Opaque by construction — an alpha edge would
  /// show whatever is behind it and vanish at 10,000 lux.
  Color edgeOf(Color face) => Color.lerp(face, edgeShade, edgeMix)!;

  const DesignTokens({
    required this.primaryFill,
    required this.onPrimaryFill,
    required this.surfaceOutline,
    required this.borderRow,
    required this.lockedFill,
    required this.lockedInk,
    required this.statGoodInk,
    required this.statGoodFill,
    required this.statWarnInk,
    required this.scaffoldBg,
    required this.surface,
    required this.onSurface,
    required this.ink90,
    required this.ink70,
    required this.ink40,
    required this.surfaceTint,
    required this.accent,
    required this.onAccent,
    required this.accentWash,
    required this.edgeShade,
    required this.edgeMix,
  });

  /// Paper theme: a cool grey-blue canvas under white cards, cool near-black
  /// ink and plate, one deep blue accent.
  static const DesignTokens light = DesignTokens(
    primaryFill: Color(0xFF101A26),
    onPrimaryFill: Colors.white,
    surfaceOutline: Color(0xFF16202C),
    borderRow: Color(0xFFDCE2EA),
    lockedFill: Color(0xFFE7ECF3),
    lockedInk: Color(0xFF111822),
    statGoodInk: Color(0xFF14532D),
    statGoodFill: Color(0xFFDCFCE7),
    statWarnInk: Color(0xFF92400E),
    scaffoldBg: Color(0xFFEEF2F7),
    surface: Colors.white,
    onSurface: Color(0xFF111822),
    ink90: Color(0xFF2A3441),
    ink70: Color(0xFF526580),
    ink40: Color(0xFF8A99AD),
    surfaceTint: Color(0xFFF6F8FB),
    accent: Color(0xFF0A57D0),
    onAccent: Colors.white,
    accentWash: Color(0xFFE5F0FF),
    edgeShade: Color(0xFF7C8794),
    edgeMix: 0.40,
  );

  /// Night theme: pure black canvas, panels a shade above it, white at solid
  /// ink steps, the same accent lifted so it clears 7:1 on black.
  static const DesignTokens dark = DesignTokens(
    primaryFill: Color(0xFFFFFFFF),
    onPrimaryFill: Color(0xFF0A0A0A),
    surfaceOutline: Color(0xFF4D4D4D),
    borderRow: Color(0xFF2A2A2D),
    lockedFill: Color(0xFF24242A),
    lockedInk: Color(0xFFE8E8EC),
    statGoodInk: Color(0xFF6EE7A0),
    statGoodFill: Color(0xFF0B2A18),
    statWarnInk: Color(0xFFFCD34D),
    scaffoldBg: Color(0xFF000000),
    surface: Color(0xFF161517),
    onSurface: Color(0xFFFFFFFF),
    ink90: Color(0xFFE6E6E6),
    ink70: Color(0xFFB3B3B3),
    ink40: Color(0xFF6E6E6E),
    surfaceTint: Color(0xFF1F1E21),
    accent: Color(0xFF4C9AFF),
    onAccent: Color(0xFF0A0A0A),
    accentWash: Color(0xFF10233F),
    edgeShade: Color(0xFF8A8A8E),
    edgeMix: 0.46,
  );

  @override
  DesignTokens copyWith({
    Color? primaryFill,
    Color? onPrimaryFill,
    Color? surfaceOutline,
    Color? borderRow,
    Color? lockedFill,
    Color? lockedInk,
    Color? statGoodInk,
    Color? statGoodFill,
    Color? statWarnInk,
    Color? scaffoldBg,
    Color? surface,
    Color? onSurface,
    Color? ink90,
    Color? ink70,
    Color? ink40,
    Color? surfaceTint,
    Color? accent,
    Color? onAccent,
    Color? accentWash,
    Color? edgeShade,
    double? edgeMix,
  }) {
    return DesignTokens(
      primaryFill: primaryFill ?? this.primaryFill,
      onPrimaryFill: onPrimaryFill ?? this.onPrimaryFill,
      surfaceOutline: surfaceOutline ?? this.surfaceOutline,
      borderRow: borderRow ?? this.borderRow,
      lockedFill: lockedFill ?? this.lockedFill,
      lockedInk: lockedInk ?? this.lockedInk,
      statGoodInk: statGoodInk ?? this.statGoodInk,
      statGoodFill: statGoodFill ?? this.statGoodFill,
      statWarnInk: statWarnInk ?? this.statWarnInk,
      scaffoldBg: scaffoldBg ?? this.scaffoldBg,
      surface: surface ?? this.surface,
      onSurface: onSurface ?? this.onSurface,
      ink90: ink90 ?? this.ink90,
      ink70: ink70 ?? this.ink70,
      ink40: ink40 ?? this.ink40,
      surfaceTint: surfaceTint ?? this.surfaceTint,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentWash: accentWash ?? this.accentWash,
      edgeShade: edgeShade ?? this.edgeShade,
      edgeMix: edgeMix ?? this.edgeMix,
    );
  }

  @override
  DesignTokens lerp(ThemeExtension<DesignTokens>? other, double t) {
    if (other is! DesignTokens) return this;
    return DesignTokens(
      primaryFill: Color.lerp(primaryFill, other.primaryFill, t)!,
      onPrimaryFill: Color.lerp(onPrimaryFill, other.onPrimaryFill, t)!,
      surfaceOutline: Color.lerp(surfaceOutline, other.surfaceOutline, t)!,
      borderRow: Color.lerp(borderRow, other.borderRow, t)!,
      lockedFill: Color.lerp(lockedFill, other.lockedFill, t)!,
      lockedInk: Color.lerp(lockedInk, other.lockedInk, t)!,
      statGoodInk: Color.lerp(statGoodInk, other.statGoodInk, t)!,
      statGoodFill: Color.lerp(statGoodFill, other.statGoodFill, t)!,
      statWarnInk: Color.lerp(statWarnInk, other.statWarnInk, t)!,
      scaffoldBg: Color.lerp(scaffoldBg, other.scaffoldBg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      ink90: Color.lerp(ink90, other.ink90, t)!,
      ink70: Color.lerp(ink70, other.ink70, t)!,
      ink40: Color.lerp(ink40, other.ink40, t)!,
      surfaceTint: Color.lerp(surfaceTint, other.surfaceTint, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentWash: Color.lerp(accentWash, other.accentWash, t)!,
      edgeShade: Color.lerp(edgeShade, other.edgeShade, t)!,
      edgeMix: edgeMix + (other.edgeMix - edgeMix) * t,
    );
  }
}

/// One cricket-event colour and the ink that sits on it.
///
/// The pair travels together because the contrast is the point: bye cyan at
/// `#00B4D8` is 2.46:1 against white and 8.5:1 against black, so a badge that
/// borrowed the white ink would be unreadable outdoors.
@immutable
class EventRole {
  final Color fill;
  final Color ink;
  const EventRole(this.fill, this.ink);

  static EventRole lerp(EventRole a, EventRole b, double t) =>
      EventRole(Color.lerp(a.fill, b.fill, t)!, Color.lerp(a.ink, b.ink, t)!);
}

/// The six cricket-event colours, plus the dot and run tints.
///
/// These used to be inline `Color(0x…)` literals copied across four files —
/// crimson alone appeared six times — which made the Event Colour Rule
/// unenforceable: nothing stopped the same red becoming a settings accent.
/// A role makes "this colour means a wicket" a lookup instead of a convention.
@immutable
class EventTokens extends ThemeExtension<EventTokens> {
  final EventRole eventWicket;
  final EventRole eventSix;
  final EventRole eventFour;
  final EventRole eventWide;
  final EventRole eventNoBall;
  final EventRole eventBye;
  final EventRole eventDot;
  final EventRole eventRun1;
  final EventRole eventRun2;
  final EventRole eventRun3;
  final EventRole eventOther;

  const EventTokens({
    required this.eventWicket,
    required this.eventSix,
    required this.eventFour,
    required this.eventWide,
    required this.eventNoBall,
    required this.eventBye,
    required this.eventDot,
    required this.eventRun1,
    required this.eventRun2,
    required this.eventRun3,
    required this.eventOther,
  });

  /// Event colour carries meaning, not theme, so both themes share the fills.
  /// Only the ink is theme-blind too: it is chosen for contrast against the
  /// fill it sits on, never against the page.
  static const EventTokens light = EventTokens(
    eventWicket: EventRole(Color(0xFFDC143C), Colors.white),
    eventSix: EventRole(Color(0xFFEC008C), Colors.white),
    eventFour: EventRole(Color(0xFF15803D), Colors.white),
    eventWide: EventRole(Color(0xFFFFBA08), Colors.black),
    eventNoBall: EventRole(Color(0xFF7B2CBF), Colors.white),
    eventBye: EventRole(Color(0xFF00B4D8), Colors.black),
    eventDot: EventRole(Color(0xFF131316), Colors.white),
    eventRun1: EventRole(Color(0xFFA5F3FC), Colors.black),
    eventRun2: EventRole(Color(0xFF22D3EE), Colors.black),
    eventRun3: EventRole(Color(0xFF0E7490), Colors.white),
    eventOther: EventRole(Color(0xFF334155), Colors.white),
  );

  static const EventTokens dark = light;

  @override
  EventTokens copyWith({
    EventRole? eventWicket,
    EventRole? eventSix,
    EventRole? eventFour,
    EventRole? eventWide,
    EventRole? eventNoBall,
    EventRole? eventBye,
    EventRole? eventDot,
    EventRole? eventRun1,
    EventRole? eventRun2,
    EventRole? eventRun3,
    EventRole? eventOther,
  }) {
    return EventTokens(
      eventWicket: eventWicket ?? this.eventWicket,
      eventSix: eventSix ?? this.eventSix,
      eventFour: eventFour ?? this.eventFour,
      eventWide: eventWide ?? this.eventWide,
      eventNoBall: eventNoBall ?? this.eventNoBall,
      eventBye: eventBye ?? this.eventBye,
      eventDot: eventDot ?? this.eventDot,
      eventRun1: eventRun1 ?? this.eventRun1,
      eventRun2: eventRun2 ?? this.eventRun2,
      eventRun3: eventRun3 ?? this.eventRun3,
      eventOther: eventOther ?? this.eventOther,
    );
  }

  @override
  EventTokens lerp(ThemeExtension<EventTokens>? other, double t) {
    if (other is! EventTokens) return this;
    return EventTokens(
      eventWicket: EventRole.lerp(eventWicket, other.eventWicket, t),
      eventSix: EventRole.lerp(eventSix, other.eventSix, t),
      eventFour: EventRole.lerp(eventFour, other.eventFour, t),
      eventWide: EventRole.lerp(eventWide, other.eventWide, t),
      eventNoBall: EventRole.lerp(eventNoBall, other.eventNoBall, t),
      eventBye: EventRole.lerp(eventBye, other.eventBye, t),
      eventDot: EventRole.lerp(eventDot, other.eventDot, t),
      eventRun1: EventRole.lerp(eventRun1, other.eventRun1, t),
      eventRun2: EventRole.lerp(eventRun2, other.eventRun2, t),
      eventRun3: EventRole.lerp(eventRun3, other.eventRun3, t),
      eventOther: EventRole.lerp(eventOther, other.eventOther, t),
    );
  }
}

extension ThemeContextExtension on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textStyles => Theme.of(this).textTheme;
  AppSpacing get spacing =>
      Theme.of(this).extension<AppSpacing>() ?? const AppSpacing();
  DesignTokens get tokens =>
      Theme.of(this).extension<DesignTokens>() ?? DesignTokens.light;
  EventTokens get events =>
      Theme.of(this).extension<EventTokens>() ?? EventTokens.light;
}
