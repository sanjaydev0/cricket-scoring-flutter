import 'dart:async' show Timer;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import 'dart:math' show sin;

import '../domain/players.dart';
import '../math.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';

/// Apple-design sheet primitive: one drag handle, one motion language,
/// reduced-motion aware. The settle follows the design spec (280ms ease-out
/// with a slight overshoot) instead of Material's fixed 250ms curve, and
/// collapses to a short fade when reduced motion is requested.
Future showAppSheet(
  BuildContext context, {
  bool showDragHandle = true,
  bool isScrollControlled = true,
  // A sheet that holds unsaved edits must close through its own guard, not
  // through a swipe: drag-dismiss pops the route directly and skips PopScope.
  bool isDismissible = true,
  bool enableDrag = true,
  required WidgetBuilder builder,
}) {
  final reduced = MediaQuery.disableAnimationsOf(context);
  final dur = reduced
      ? const Duration(milliseconds: 120)
      : const Duration(milliseconds: 280);
  return showModalBottomSheet(
    context: context,
    showDragHandle: showDragHandle,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    sheetAnimationStyle: AnimationStyle(
      duration: dur,
      reverseDuration: dur,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeOutCubic,
    ),
    builder: builder,
  );
}

/// A plate that sits on a solid edge: the face is drawn over a [depth]-tall
/// band of `edgeOf(face)`, so a control reads as a physical key.
///
/// This is the whole of depth in the app. A soft shadow is invisible at 10,000
/// lux and costs GPU overdraw; a solid edge is a colour the sun cannot flatten.
/// The band is opaque by construction, so nothing behind it leaks through.
///
/// **The Travel Rule.** A pressed plate moves its face *down into* its own
/// edge by 2dp and leaves a 1dp lip showing — the movement of a real key. The
/// face is moved with `Transform.translate`, never with padding, so the
/// control's box is byte-identical whether it is pressed or not and a keypad
/// grid can never reflow under a thumb.
class RaisedPlate extends StatelessWidget {
  final Color face;
  final double radius;
  final double depth;
  final bool pressed;
  final Widget child;
  const RaisedPlate({
    required this.face,
    required this.radius,
    required this.child,
    this.depth = 3,
    this.pressed = false,
    super.key,
  });

  /// How far the face travels. Two dp is the whole bevel minus its lip, capped
  /// by [depth] so a shallower plate cannot push its face out of the frame.
  double get travel => pressed ? (depth >= 2 ? 2.0 : depth) : 0.0;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: EdgeInsets.only(bottom: depth),
      decoration: BoxDecoration(
        color: context.tokens.edgeOf(face),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: travel),
        duration: reduced ? Duration.zero : const Duration(milliseconds: 80),
        curve: Curves.easeOutCubic,
        builder: (_, dy, child) => dy == 0
            ? child!
            : Transform.translate(offset: Offset(0, dy), child: child),
        child: child,
      ),
    );
  }
}

/// Owns the pointer-down state that drives [RaisedPlate.pressed].
///
/// A `Listener` rather than a gesture recognizer: the press must land on
/// pointer-DOWN (a thumb needs the confirmation the instant it touches, not
/// when it lifts), and it must not compete in the gesture arena with the
/// button's own tap or with an enclosing scroll view.
class _PressFeedback extends StatefulWidget {
  final Color face;
  final double radius;
  final Widget child;
  const _PressFeedback({
    required this.face,
    required this.radius,
    required this.child,
  });

  @override
  State<_PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<_PressFeedback> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: RaisedPlate(
      face: widget.face,
      radius: widget.radius,
      pressed: _pressed,
      child: widget.child,
    ),
  );
}

/// The one statement moment: a result headline set in the bundled slab face.
///
/// Alfa Slab One is the nearest open equivalent of the heavy display serif the
/// reference look leans on. It is used for one line per screen at most, never
/// for body copy, and never for a numeral that changes while it is on screen —
/// a slab score would fight the preset the player chose.
class StatementText extends StatelessWidget {
  final String text;
  final Color? color;
  final double size;
  const StatementText(this.text, {this.color, this.size = 32, super.key});

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontFamily: 'AlfaSlab',
      fontSize: size,
      height: 1.12,
      letterSpacing: 0,
      color: color ?? context.tokens.onSurface,
    ),
  );
}

/// Carbon-black rectangular buttons (8px corners, white text) for all
/// dialogs, sheets and primary actions. Secondary = surface fill with
/// black border. No pills anywhere.
class RectBtn extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool primary;
  final bool danger;
  const RectBtn({
    required this.child,
    required this.onTap,
    this.primary = true,
    this.danger = false,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = context.tokens;
    final c = child;
    final Widget clamped = (c is Text)
        ? Text(
            c.data ?? '',
            textAlign: TextAlign.center,
            softWrap: false,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: c.style,
            textDirection: c.textDirection,
            locale: c.locale,
          )
        : c;
    final disabled = onTap == null;
    final fillColor = disabled
        ? t.lockedFill
        : (danger ? cs.error : (primary ? t.primaryFill : cs.surface));
    final button = FilledButton(
      onPressed: onTap,
      style:
          FilledButton.styleFrom(
            minimumSize: const Size(64, 52),
            padding: EdgeInsets.symmetric(
              horizontal: context.spacing.md,
              vertical: context.spacing.sm + context.spacing.xs,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(context.spacing.radiusSm),
            ),
            // Disabled is a solid fill with full-contrast ink and the reason
            // in words on the label — never FilledButton's default 38%-alpha
            // wash, which is exactly the faded state the Sunlight Rule bans.
            backgroundColor: fillColor,
            foregroundColor: disabled
                ? t.lockedInk
                : ((primary || danger) ? t.onPrimaryFill : cs.onSurface),
            disabledBackgroundColor: t.lockedFill,
            disabledForegroundColor: t.lockedInk,
            side: disabled
                ? BorderSide(color: t.surfaceOutline, width: 1.5)
                : ((primary || danger)
                      ? null
                      : BorderSide(color: t.surfaceOutline, width: 1.5)),
            textStyle: context.textStyles.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ).copyWith(
            // Design spec: feedback lands on pointer-down and is strong enough for
            // sunlight. Overlay darkens the fill instantly; nothing animates layout.
            overlayColor: WidgetStateProperty.resolveWith(
              (s) => danger
                  ? const Color(0xCC000000)
                  : (primary
                        ? const Color(0xCC000000)
                        : const Color(0x1A000000)),
            ),
          ),
      child: clamped,
    );
    // Only the solid plates are raised. An outline button is a drawn edge, not
    // a physical key, so giving it a bevel would contradict its own metaphor.
    if (disabled || !(primary || danger)) return button;
    return _PressFeedback(
      face: fillColor,
      radius: context.spacing.radiusSm,
      child: button,
    );
  }
}

/// A compact one-tap pill: the outline sibling of [RectBtn].
///
/// `RectBtn` owns decisions ("CONFIRM", "CANCEL") and is 52dp tall because a
/// decision deserves a key. A pill owns a single figure — the `W+n` run-out
/// choices — where four keys in a row would be louder than the answer deserves
/// and would not fit a 320dp phone. 12dp radius is the app's pill radius
/// ([TeamPill], [InningsBand]); the edge is 1.5dp `surfaceOutline`, never an
/// alpha wash.
class PillBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  /// Secondary pill (MORE / LESS): steps its ink down to `ink70` so it reads
  /// as a control beside the answers rather than one of them.
  final bool quiet;

  const PillBtn({
    super.key,
    required this.label,
    required this.onTap,
    this.quiet = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final sp = context.spacing;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(sp.radiusMd),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.transparent,
              border: Border.all(color: t.surfaceOutline, width: 1.5),
              borderRadius: BorderRadius.circular(sp.radiusMd),
            ),
            child: Text(
              label,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                height: 1,
                color: quiet ? t.ink70 : t.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small color dot for team differentiation (blue = A, red = B).
class TeamDot extends StatelessWidget {
  final int colorValue;
  final double size;
  const TeamDot(this.colorValue, {this.size = 12, super.key});
  @override
  Widget build(BuildContext context) {
    final team = colorValue == MatchStore.teamAColor ? 'Team A' : 'Team B';
    return Semantics(
      label: '$team color',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Color(colorValue),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black26, width: 1),
        ),
      ),
    );
  }
}

/// One bento tile: a micro-label above one control.
///
/// Two tiles may sit side by side. The frame is what separates them in
/// sunlight — never a shadow (`DESIGN.md` §5).
class BentoTile extends StatelessWidget {
  final String label;
  final Widget child;
  const BentoTile({required this.label, required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    final sp = context.spacing;
    final t = context.tokens;
    return Container(
      padding: EdgeInsets.all(sp.sm + sp.xs),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.surfaceOutline, width: 1.5),
        borderRadius: BorderRadius.circular(sp.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: t.ink70,
            ),
          ),
          SizedBox(height: sp.xs),
          child,
        ],
      ),
    );
  }
}

/// A bento tile whose control is a rectangular − value + stepper, where the
/// value itself is a wheel.
///
/// The keys are 44dp squares with an 8px radius: a pastel circular icon button
/// reads as stock Material and disappears next to the tile's hard frame.
///
/// **The Wheel Rule.** The numeral is the control, not a label. Dragging it
/// vertically scrubs the value one integer per 18dp of travel (drag up to add,
/// down to remove, each step firing a selection haptic), and a mouse wheel over
/// it does the same on desktop. That is how an umpire sets 20 overs: one flick
/// instead of fourteen taps. The `−` and `+` keys keep their single tap and add
/// hold-to-repeat, so the old gesture still works exactly as it did.
class BentoStepper extends StatefulWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  const BentoStepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    super.key,
  });

  @override
  State<BentoStepper> createState() => _BentoStepperState();
}

class _BentoStepperState extends State<BentoStepper> {
  /// One drag can cross several steps inside a single frame, so the live value
  /// is mirrored here. Reading `widget.value` for every step would have dropped
  /// all but the first: the parent cannot rebuild mid-update.
  late int _value = widget.value;
  Timer? _repeat;
  double _dragAcc = 0;

  /// Pixels of vertical travel per integer. Small enough to feel free, large
  /// enough that a steady thumb does not skip two.
  static const double _stepPx = 18;

  @override
  void didUpdateWidget(BentoStepper old) {
    super.didUpdateWidget(old);
    if (widget.value != _value) _value = widget.value;
  }

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  void _step(int delta) {
    final next = (_value + delta).clamp(widget.min, widget.max);
    if (next == _value) return;
    setState(() => _value = next);
    HapticFeedback.selectionClick();
    widget.onChanged(next);
  }

  void _startRepeat(int delta) {
    _repeat?.cancel();
    _repeat = Timer.periodic(const Duration(milliseconds: 110), (_) {
      // Stop at the bound rather than hammering a dead key for a second.
      if ((_value + delta).clamp(widget.min, widget.max) == _value) {
        _stopRepeat();
        return;
      }
      _step(delta);
    });
  }

  void _stopRepeat() {
    _repeat?.cancel();
    _repeat = null;
  }

  /// Consumes drag travel in whole steps. A drag past the bound parks the
  /// accumulator at zero so reversing direction responds immediately.
  void _wheel(double dy) {
    _dragAcc += dy;
    while (_dragAcc <= -_stepPx) {
      _dragAcc += _stepPx;
      _step(1);
    }
    while (_dragAcc >= _stepPx) {
      _dragAcc -= _stepPx;
      _step(-1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sp = context.spacing;
    final t = context.tokens;

    Widget key(IconData icon, bool on, int delta) {
      final tip = delta < 0
          ? 'Decrease ${widget.label}'
          : 'Increase ${widget.label}';
      return Semantics(
        button: true,
        enabled: on,
        label: tip,
        child: Tooltip(
          message: tip,
          child: InkWell(
            onTap: on ? () => _step(delta) : null,
            // InkWell has no long-press start/end: `onLongPress` starts the
            // repeat and the highlight leaving (release or cancel) ends it.
            onLongPress: on ? () => _startRepeat(delta) : null,
            onHighlightChanged: (v) {
              if (!v) _stopRepeat();
            },
            borderRadius: BorderRadius.circular(sp.radiusSm),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: on ? cs.surfaceContainerHighest : t.lockedFill,
                borderRadius: BorderRadius.circular(sp.radiusSm),
              ),
              child: Icon(
                icon,
                size: 20,
                color: on ? cs.onSurface : t.lockedInk,
              ),
            ),
          ),
        ),
      );
    }

    return BentoTile(
      label: widget.label,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          key(Icons.remove, _value > widget.min, -1),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragStart: (_) => _dragAcc = 0,
              onVerticalDragUpdate: (d) => _wheel(d.delta.dy),
              onVerticalDragEnd: (_) => _dragAcc = 0,
              onVerticalDragCancel: () => _dragAcc = 0,
              child: Listener(
                onPointerSignal: (e) {
                  if (e is PointerScrollEvent) _wheel(e.scrollDelta.dy * 3);
                },
                child: Semantics(
                  label: '${widget.label}: $_value',
                  hint: 'Drag or scroll to change',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    // ScaleDown: a two-digit value keeps the tile's rhythm at a
                    // 2x system text size instead of overflowing its box.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$_value',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          height: 1,
                          color: t.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          key(Icons.add, _value < widget.max, 1),
        ],
      ),
    );
  }
}

/// A two-state rule chip.
///
/// **Active** is a solid `primaryFill` with `onPrimaryFill`; **inactive** is
/// `surface` behind a 1.5px `surfaceOutline`. A tap toggles between the two
/// legal values (`+0`/`+1`, `ON`/`OFF`, `ONE`/`NONE`) — never a third. The
/// state is always written in words beside the label, never left to colour
/// alone; [hint] may add one line of explanation under it.
///
/// [compact] is the AppBar variant: one line, 36dp tall, sitting inside a 48dp
/// target. [tag] adds a micro-label for a setting that outlives the match.
class RuleChip extends StatelessWidget {
  final String label;
  final String value;
  final bool active;
  final VoidCallback? onTap;
  final bool compact;
  final String? tag;

  /// True inside a grid cell (label takes the spare width and ellipses).
  /// False inside a `Wrap`, where the chip sizes to its own text.
  final bool fillWidth;

  /// One short line under the label saying what the rule does. Never the only
  /// explanation of the state — the value beside it already says `+1` / `OFF`.
  final String? hint;
  const RuleChip({
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
    this.compact = false,
    this.tag,
    this.hint,
    this.fillWidth = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final sp = context.spacing;
    final t = context.tokens;
    final ink = active ? t.onPrimaryFill : t.onSurface;
    final quiet = active ? t.onPrimaryFill : t.ink70;
    final labelBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: compact ? 9.5 : 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
            color: ink,
          ),
        ),
        if (tag != null)
          Text(
            tag!.toUpperCase(),
            maxLines: 1,
            style: TextStyle(
              fontSize: 7.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
              color: quiet,
            ),
          ),
        if (hint != null)
          Text(
            hint!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              height: 1.25,
              color: quiet,
            ),
          ),
      ],
    );
    return Semantics(
      button: true,
      toggled: active,
      label: '$label $value',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(sp.radiusSm),
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 36 : 48),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? sp.sm : 10,
            vertical: compact ? 0 : 6,
          ),
          decoration: BoxDecoration(
            color: active ? t.primaryFill : t.surface,
            border: Border.all(
              color: active ? t.primaryFill : t.surfaceOutline,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(sp.radiusSm),
          ),
          child: Row(
            mainAxisSize: fillWidth ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (fillWidth) Expanded(child: labelBlock) else labelBlock,
              const SizedBox(width: 6),
              Text(
                value.toUpperCase(),
                maxLines: 1,
                style: TextStyle(
                  fontSize: compact ? 10.5 : 12.5,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Short, unambiguous tag for a team name — `BLUE XI` becomes `BLUE`, and a
/// two-word name keeps only its first word so it fits a compact assign key.
String teamTag(String team) {
  final t = team.trim();
  if (t.isEmpty) return 'TEAM';
  final first = t.split(RegExp(r'\s+')).first.toUpperCase();
  return first.length <= 7 ? first : first.substring(0, 7);
}

/// One row of rule chips, stretched to equal height.
///
/// Setup and the mid-match config render the same rule grid, so the two screens
/// cannot drift into two different shapes for the same six switches. Under
/// 360dp the caller stacks the rows instead of squeezing two keys and a value
/// into 140dp.
class RuleChipRow extends StatelessWidget {
  final List<Widget> chips;
  const RuleChipRow(this.chips, {super.key});

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < chips.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: chips[i]),
        ],
      ],
    ),
  );
}

/// A rectangular choice key — the replacement for Material's `ChoiceChip`
/// and `SegmentedButton`.
///
/// A chip is a pill, and pills are banned. This is the same selection language
/// the rest of the app speaks: 8px corners, a 1.5px frame, and a solid
/// `primaryFill` plate with `onPrimaryFill` ink once chosen. [swatch] carries a
/// style-preset colour; [fontFamily] renders a score-font sample in its own
/// face. The state is a plate *and* `Semantics.selected`, never colour alone.
class ChoiceSlab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Optional leading dot (a style preset's hero colour).
  final Color? swatch;

  /// Optional face for the label itself (a score-font sample).
  final String? fontFamily;
  final double fontSize;

  /// True inside a grid cell: the slab fills its width and centres its label.
  final bool expand;
  final String? semanticsLabel;
  const ChoiceSlab({
    required this.label,
    required this.selected,
    required this.onTap,
    this.swatch,
    this.fontFamily,
    this.fontSize = 13,
    this.expand = false,
    this.semanticsLabel,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final sp = context.spacing;
    final ink = selected ? t.onPrimaryFill : t.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel ?? label,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(sp.radiusSm),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? t.primaryFill : t.surface,
              border: Border.all(
                color: selected ? t.primaryFill : t.surfaceOutline,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(sp.radiusSm),
            ),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (swatch != null) ...[
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(color: t.borderRow),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontWeight: FontWeight.w800,
                      fontSize: fontSize,
                      height: 1.1,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Solid team-colour assign key: `+BLUE`, `+RED`, `BOTH`.
///
/// Dense by design — three of these sit in the trailing slot of one roster row,
/// so it cannot take the standard 52dp key's padding. It is still a rect key:
/// solid fill, full-contrast ink, 8px corners, and a readable label when
/// disabled (`lockedFill` / `lockedInk`) instead of a faded wash.
class AssignTeamBtn extends StatelessWidget {
  final String label;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;
  const AssignTeamBtn({
    required this.label,
    required this.color,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final sp = context.spacing;
    final ink = enabled ? Colors.white : t.lockedInk;
    return Material(
      color: enabled ? color : t.lockedFill,
      borderRadius: BorderRadius.circular(sp.radiusSm),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(sp.radiusSm),
        child: Container(
          height: 44,
          constraints: const BoxConstraints(minWidth: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(sp.radiusSm),
            border: enabled
                ? null
                : Border.all(color: t.surfaceOutline, width: 1.5),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
              color: ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// Vibrant glare-proof ball badges. Solid fills only — no borders.
/// Ordered by impact: W > 6 > 4 > extras > routine > dot.
class BallBadge extends StatelessWidget {
  final Ball ball;
  const BallBadge(this.ball, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = ball.badge;
    final ev = context.events;
    final isWicketBadge = t == 'W' || RegExp(r'^W\+\d+$').hasMatch(t);
    final EventRole role;
    if (isWicketBadge) {
      role = ev.eventWicket;
    } else if (t == '6' || t.startsWith('N6')) {
      role = ev.eventSix;
    } else if (t == '4' || t.startsWith('N4')) {
      role = ev.eventFour;
    } else if (t.startsWith('N') || t == 'NB') {
      role = ev.eventNoBall;
    } else if (t.startsWith('WD')) {
      role = ev.eventWide;
    } else if (t.startsWith('B') || t.startsWith('LB')) {
      role = ev.eventBye;
    } else if (t == '0') {
      role = ev.eventDot;
    } else if (t == '1') {
      role = ev.eventRun1;
    } else if (t == '2') {
      role = ev.eventRun2;
    } else if (t == '3') {
      role = ev.eventRun3;
    } else {
      role = ev.eventOther;
    }
    // Every badge identical — no borders, glow, scale or markers.
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: role.fill, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        t,
        style: TextStyle(
          color: role.ink,
          fontWeight: FontWeight.w900,
          // W+2 style badges get a smaller numeral to hold the circle.
          fontSize: t.length > 2 ? 10 : 12,
        ),
      ),
    );
  }
}

/// Big rapid-input key (72px) with strong borders for glare.
class KeyBtn extends StatelessWidget {
  final String label;
  final String sub;
  final VoidCallback? onTap;
  final Color? color;
  final Color? fg;
  final bool armed;
  final double radius;
  const KeyBtn({
    required this.label,
    required this.sub,
    required this.onTap,
    this.color,
    this.fg,
    this.armed = false,
    this.radius = 14,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final bg = armed ? context.events.eventWide.fill : color;
    final onFg = armed ? context.events.eventWide.ink : fg;
    final key = FilledButton(
      onPressed: onTap,
      style:
          FilledButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: onFg,
            padding: EdgeInsets.zero,
            side: const BorderSide(color: Colors.black38, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
            ),
          ).copyWith(
            // Instant, high-contrast press state. A ripple is invisible in
            // direct sun; the fill visibly darkens the moment the finger lands.
            overlayColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.pressed)
                  ? const Color(0x40000000)
                  : const Color(0x00000000),
            ),
          ),
      // Fitted, not clipped: the 72dp key cannot grow (the grid is fixed),
      // so at a 2x system text size the label scales down instead of
      // overflowing the button with stripes.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
            Text(
              sub,
              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
    // The key is the one control that earns a bevel: it is pressed hundreds of
    // times a match by a thumb in the sun, and a solid edge under the face is
    // what makes it read as a key rather than a coloured rectangle. The plate
    // lives inside the fixed 72dp cell, so the grid never reflows.
    return SizedBox(
      height: 72,
      child: _PressFeedback(
        face: bg ?? context.tokens.surfaceTint,
        radius: radius,
        child: key,
      ),
    );
  }
}

/// Centers content with a max width for responsive phone/desktop layouts.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const ResponsiveCenter({required this.child, this.maxWidth = 560, super.key});
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// One-shot route guard: pushes [dest] exactly once — repeated rebuilds
/// (undo, celebration frames, stream ticks) can never queue duplicate
/// navigations, which was the post-innings flashing bug.
/// All app transitions are instant (see [_NoTransition] in theme.dart),
/// so no slide ever runs against in-flight celebrations or strip motion.
void goOnce(BuildContext context, String dest) {
  if (ModalRoute.of(context)?.settings.name == dest) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    if (ModalRoute.of(context)?.settings.name == dest) return;
    Navigator.pushReplacementNamed(context, dest);
  });
}

/// One-shot numeral-only celebration on boundary/wicket.
/// Layout-frozen primitives only: Transform, Opacity, ShaderMask,
/// text color/shadow, Positioned overlays. Nothing here may change size.
class Celebrate extends StatefulWidget {
  final String mode; // off/pop/flash/glow/shake/blink/glitch/crt/slowmo
  final String valueKey; // score string — change re-fires
  final bool fire; // true when last ball deserves it
  final Color tint; // event color (boundary tint / wicket red)
  final String text;
  final TextStyle style;
  const Celebrate({
    required this.mode,
    required this.valueKey,
    required this.fire,
    required this.tint,
    required this.text,
    required this.style,
    super.key,
  });
  @override
  State<Celebrate> createState() => _CelebrateState();
}

class _CelebrateState extends State<Celebrate>
    with SingleTickerProviderStateMixin {
  // Created eagerly in initState, NOT as a lazy `late final`. With mode 'off'
  // the build path returns before touching the controller, so a lazy field was
  // first *created* inside dispose() — and creating a ticker there looks up
  // TickerMode on an already-deactivated element, which throws. Selecting the
  // "Off" celebration and then navigating away hit exactly that.
  late final AnimationController _c;
  String _last = '';

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: Motion.celebrate);
    _last = widget.valueKey;
  }

  @override
  void didUpdateWidget(Celebrate old) {
    super.didUpdateWidget(old);
    if (widget.valueKey != _last) {
      _last = widget.valueKey;
      if (widget.fire && widget.mode != 'off') _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Text _text(Color color, {List<Shadow>? shadows}) => Text(
    widget.text,
    style: widget.style.copyWith(color: color, shadows: shadows),
  );

  @override
  Widget build(BuildContext context) {
    final base = widget.style.color ?? Colors.black;
    // Reduced motion: static numerals, zero animation.
    if (widget.mode == 'off' ||
        !widget.fire ||
        MediaQuery.disableAnimationsOf(context)) {
      return _text(base);
    }
    final tint = widget.tint;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = Curves.easeOutCubic.transform(_c.value);
        switch (widget.mode) {
          case 'glitch': // chromatic-aberration snap, numerals never move
            final g = sin(t * 3.14159) * 4 * (1 - t * 0.3);
            return _text(
              base,
              shadows: [
                Shadow(
                  color: const Color(0xFFFF004C)
                      .withValues(alpha: 0.9 * (1 - t)),
                  offset: Offset(-g, 0),
                  blurRadius: 0,
                ),
                Shadow(
                  color: const Color(0xFF00E5FF)
                      .withValues(alpha: 0.9 * (1 - t)),
                  offset: Offset(g, 0),
                  blurRadius: 0,
                ),
              ],
            );
          case 'crt': // faint CRT refresh flicker, settles clean
            final f = 0.9 + 0.1 * sin(t * 55);
            return Opacity(opacity: t > 0.9 ? 1.0 : f, child: _text(base));
          case 'slowmo': // long swell to 1.15x, eases back exactly
            return Transform.scale(
              scale: 1 + 0.15 * sin(t * 3.14159),
              child: _text(base),
            );
          case 'rise': // retired — falls to pop
          case 'flash': // numerals tint to event color, ease back
            final k = t < 0.35 ? t / 0.35 : 1 - (t - 0.35) / 0.65;
            return _text(Color.lerp(base, tint, k.clamp(0.0, 1.0))!);
          case 'glow': // soft bloom behind numerals, decays
            return _text(
              base,
              shadows: [
                Shadow(
                  color: tint.withValues(alpha: 0.85 * (1 - t)),
                  blurRadius: 28 * (1 - t) + 2,
                ),
                Shadow(
                  color: tint.withValues(alpha: 0.5 * (1 - t)),
                  blurRadius: 60 * (1 - t) + 4,
                ),
              ],
            );
          case 'roll': // retired — falls to pop
          case 'shake': // tiny decaying shiver, tile stays put
            final d = (1 - t) * 3 * sin(t * 24);
            return Transform.translate(
              offset: Offset(d, 0),
              child: _text(base),
            );
          case 'blink': // two quick scoreboard dips
            final o = (t * 4) % 2 < 1 ? 0.35 : 1.0;
            return Opacity(opacity: t > 0.85 ? 1.0 : o, child: _text(base));
          case 'sweep': // retired — falls to glow
          case 'ring': // retired (sized layout) — falls to glow
          case 'burst': // retired — falls to rise
          default: // pop — single gentle bump, settles exactly at 1x
            return Transform.scale(
              scale: 1 + 0.07 * sin(t * 3.14159),
              child: _text(base),
            );
        }
      },
    );
  }
}

/// The single name-picker row: name on the left, selection affordance on the
/// right. Every picker that offers a person uses this, so a name is never a
/// pill and every list scans the same way.
class PlayerRow extends StatelessWidget {
  final String name;

  /// Secondary line under the name (role, style, figures). Null hides it.
  final String? subtitle;

  /// True when this row is the chosen one — renders a 4dp spine and a filled
  /// radio. The row never inverts: a column of dark plates is unreadable in
  /// sun and reads as an event.
  final bool selected;

  /// Colour of the selection spine. Defaults to `primaryFill`; a squad picker
  /// passes the team colour so the row says *which* XI it belongs to.
  final Color? spine;

  /// Tapping does nothing and the row is dimmed (XI full, just bowled, …).
  final bool enabled;

  /// Why the row is disabled. Shown in the subtitle when there is no other
  /// subtitle, so a dimmed row always explains itself.
  final String? blockedReason;

  /// Trailing widget replaces the default indicator (e.g. a "+" affordance).
  final Widget? trailing;

  final VoidCallback? onTap;

  /// Secondary action (career figures). Never changes selection.
  final VoidCallback? onLongPress;

  const PlayerRow({
    super.key,
    required this.name,
    this.subtitle,
    this.selected = false,
    this.spine,
    this.enabled = true,
    this.blockedReason,
    this.trailing,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = context.tokens;
    final dim = !enabled;
    final sub = subtitle ?? blockedReason;
    // Locked is the only fill a row may take. Selection is a spine and a radio,
    // never a plate: inverting the row made a picked name look like an event.
    final fill = dim ? t.lockedFill : Colors.transparent;
    final ink = dim ? t.lockedInk : cs.onSurface;
    final quietInk = dim ? t.lockedInk : cs.onSurfaceVariant;
    final edge = selected ? (spine ?? t.primaryFill) : null;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: InkWell(
        onTap: enabled ? onTap : null,
        onLongPress: enabled ? onLongPress : null,
        child: Container(
          // 48dp minimum: a name row is a target, not a line of text.
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.only(
            left: 10,
            right: 10,
            top: 9,
            bottom: 9,
          ),
          decoration: BoxDecoration(
            color: fill,
            // Solid 1px, never 50% alpha: a half-transparent rule disappears
            // outdoors and the rows run together.
            border: Border(bottom: BorderSide(color: t.borderRow)),
          ),
          // The spine is painted *over* the row rule, not beside it. As a
          // background border the miter notched the spine at every row, so a
          // stack of picked names read as a dashed line instead of one bar.
          // Foreground decoration takes no layout space, so the 10dp text
          // inset stays identical whether the row is picked or not.
          foregroundDecoration: edge == null
              ? null
              : BoxDecoration(
                  border: Border(left: BorderSide(color: edge, width: 4)),
                ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: ink,
                      ),
                    ),
                    if (sub != null)
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: quietInk,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              // A lock glyph, not a faded radio: the umpire has to see *why*
              // the row will not respond.
              else if (dim)
                Icon(Icons.lock_outline, size: 18, color: t.lockedInk)
              else
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: selected ? edge! : t.mutedInk,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Detail row — the shared "person" line format across the app.
///
/// Bold name with a quiet subtitle on the left, a small caps label over a bold
/// value on the right, hairline separator beneath. Club roster, setup squads
/// and the scorecard all use it, so the same person is never drawn two ways.
class DetailRow extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Small caps caption above the value (e.g. "MATCHES", "ECON").
  final String? valueLabel;

  /// The number itself. Tabular figures so live values do not jitter.
  final String? value;

  /// Leading glyph or avatar, before the name.
  final Widget? leading;

  /// Trailing affordance (check, chevron, arrow).
  final Widget? trailing;

  final VoidCallback? onTap;
  final bool enabled;

  /// Dims the row and blocks the tap (XI full, already picked elsewhere).
  final bool dimmed;

  /// The last row of a card: no bottom rule, so the card's own border is the
  /// only line.
  final bool last;

  const DetailRow({
    super.key,
    required this.title,
    this.subtitle,
    this.valueLabel,
    this.value,
    this.leading,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.dimmed = false,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = context.tokens;
    // Locked, not faded: a 40%-alpha name was unreadable outdoors.
    final ink = dimmed ? t.lockedInk : cs.onSurface;
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: dimmed ? t.lockedFill : null,
          border: last ? null : Border(bottom: BorderSide(color: t.borderRow)),
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 10)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: ink,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        // A real ink role, never onSurface x 0.65.
                        color: dimmed ? t.lockedInk : t.mutedInk,
                      ),
                    ),
                ],
              ),
            ),
            if (valueLabel != null || value != null) ...[
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (valueLabel != null)
                    Text(
                      valueLabel!,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: dimmed ? t.lockedInk : t.mutedInk,
                      ),
                    ),
                  if (value != null)
                    Text(
                      value!,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ],
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
  }
}

/// The one empty state. A screen with nothing in it is a normal state, not an
/// error: say what belongs here, how it gets here, and never leave the user
/// looking at a single grey line in dead centre.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  /// Tighter rhythm for an empty region inside a card (a squad pool), rather
  /// than a whole empty screen.
  final bool compact;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4 : 24,
        vertical: compact ? 12 : 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 28 : 44, color: cs.onSurfaceVariant),
          SizedBox(height: compact ? 6 : 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
              fontSize: compact ? 11 : 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: compact ? 12 : 14,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Heading above a group of rows.
///
/// The plain form was 11px/w900 directly above 14px/w800 player names — the
/// heading was SMALLER than the content it introduced and one weight step
/// apart, so a picker read as one flat list of names. [color] turns it into a
/// filled band, which separates the group by size, weight AND colour at once
/// (colour alone fails the sunlight rule).
class RowSectionLabel extends StatelessWidget {
  final String text;
  final Color? color;

  /// Render as a filled band with white text rather than a plain caption.
  final bool filled;
  const RowSectionLabel(
    this.text, {
    super.key,
    this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: 11,
        letterSpacing: 1.2,
        color: filled
            ? Colors.white
            : (color ?? Theme.of(context).colorScheme.onSurface),
      ),
    );
    if (!filled) {
      return Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 2, left: 10),
        child: label,
      );
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12, bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      color: color ?? Theme.of(context).colorScheme.primary,
      child: label,
    );
  }
}

/// One-line bowler summary for use as a row subtitle.
///
/// Spelled out rather than `2.4-0-26-1`: that string needs a legend, and a
/// umpire reading it mid-over should not have to remember which position is
/// which. The penalty runs are named as being INCLUDED, because they are
/// inside the runs total (Law 41.14) and showing them separately without
/// saying so reads as double counting.
String bowlerFigureLine(BowlingCard c) {
  if (!c.bowledAny) return 'Yet to bowl';
  final parts = <String>[
    '${c.oversDisplay} ov',
    '${c.runsConceded} runs',
    if (c.wickets > 0) '${c.wickets} ${c.wickets == 1 ? 'wicket' : 'wickets'}',
    if (c.maidens > 0) '${c.maidens} ${c.maidens == 1 ? 'maiden' : 'maidens'}',
  ];
  final extras = <String>[];
  if (c.wides > 0) extras.add('${c.wides} wd');
  if (c.noBalls > 0) extras.add('${c.noBalls} nb');
  if (extras.isNotEmpty) parts.add('incl ${extras.join(', ')}');
  return parts.join(' • ');
}

/// Right-hand figure cluster: overs and economy as two labelled readouts.
class BowlerFigureBlock extends StatelessWidget {
  final BowlingCard c;
  final bool compact;
  const BowlerFigureBlock(this.c, {super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              c.oversDisplay,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: compact ? 13 : 15,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(width: 3),
            Text(
              'OV',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w900,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.trending_down,
              size: 11,
              color: context.tokens.statWarnInk,
            ),
            const SizedBox(width: 2),
            Text(
              fmt2(c.economy),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 11,
                color: context.tokens.statWarnInk,
              ),
            ),
            Text(
              ' ECON',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w900,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Full bowling card, shown after the match: every figure named, nothing
/// encoded. Extras stay broken out under the runs they are already inside.
class BowlingFiguresPanel extends StatelessWidget {
  final BowlingCard c;
  const BowlingFiguresPanel(this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget cell(String label, String value, {Color? color, bool big = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              child: Text(
                label,
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: big ? 16 : 13,
                color: color ?? cs.onSurface,
              ),
            ),
          ],
        ),
      );
    }

    final extras = <String>[];
    if (c.wides > 0) extras.add('${c.wides} wd');
    if (c.noBalls > 0) extras.add('${c.noBalls} nb');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        cell('Overs', c.oversDisplay, big: true),
        cell('Runs given', '${c.runsConceded}'),
        cell(
          'Wickets',
          '${c.wickets}',
          color: c.wickets > 0 ? context.tokens.statGoodInk : null,
        ),
        cell('Maidens', '${c.maidens}'),
        cell('Average', fmt2(c.average)),
        cell('Economy', fmt2(c.economy)),
        cell('Strike rate', fmt2(c.strikeRate)),
        cell('Wides', '${c.wides}'),
        cell('No balls', '${c.noBalls}'),
        if (extras.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Runs given already includes ${extras.join(' and ')}',
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}

/// Two-decimal stat with an em-dash for "not applicable" (0 wickets, no overs).
String fmt2(double? v) => v == null ? '—' : v.toStringAsFixed(2);

/// Rounded team pill — the innings switcher on the scorecard.
///
/// The selected side is a SOLID slab in the team's colour (sunlight-legible,
/// no tint), the other is an outline. One tap switches which innings the card
/// shows; the card never shows both innings' players at once.
class TeamPill extends StatelessWidget {
  final String label;
  final String figure;
  final bool selected;
  final int colorValue;
  final VoidCallback? onTap;
  final bool enabled;

  const TeamPill({
    super.key,
    required this.label,
    required this.figure,
    required this.selected,
    required this.colorValue,
    this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = context.tokens;
    final team = Color(colorValue);
    // Locked is a solid fill, not an opacity: a 45%-alpha pill is a smudge in
    // daylight, and the figure inside it still has to be readable.
    final locked = !enabled;
    final on = selected ? Colors.white : (locked ? t.lockedInk : cs.onSurface);
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? team : (locked ? t.lockedFill : Colors.transparent),
          border: Border.all(
            color: selected ? team : t.surfaceOutline,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          // The whole content is one line that scales, so a team name is never
          // cut to "BL…" and a figure is never cut at all. The old fixed flex
          // split gave the figure room it did not need and squeezed the name;
          // scaling the pair keeps both readable down to a 320dp phone, and a
          // pill can never overflow because nothing in it is fixed.
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TeamDot(selected ? 0xFFFFFFFF : colorValue, size: 10),
              const SizedBox(width: 8),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  color: on,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                figure,
                maxLines: 1,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: on,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The innings band — the scorecard's header and its innings switcher.
///
/// Two of these stack at the top of the card, one per innings. The selected
/// side is a SOLID slab in the team's colour; the other is an outline. That
/// makes the band do two jobs at once: it states the score (once — the card
/// used to print both scores in a header and again in a pill row 20dp lower)
/// and it switches which innings the tables show.
///
/// An innings that has not started is a [lockedFill] slab reading "yet to
/// bat", and it is not tappable: a card can never switch to a null innings.
class InningsBand extends StatelessWidget {
  final String team;
  final int colorValue;
  final int? runs;
  final int? wickets;
  final int? balls;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  const InningsBand({
    super.key,
    required this.team,
    required this.colorValue,
    required this.runs,
    required this.wickets,
    required this.balls,
    required this.selected,
    this.enabled = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = context.tokens;
    final sp = context.spacing;
    final teamColor = Color(colorValue);
    final played = runs != null;
    // Locked is a solid fill, never an opacity: a 45%-alpha slab is a smudge
    // in daylight, and the figure inside it still has to be readable.
    final locked = played && !enabled;
    final ink = selected ? Colors.white : (locked ? t.lockedInk : cs.onSurface);
    final softInk = selected
        ? Colors.white70
        : (locked ? t.lockedInk : t.mutedInk);
    final overs = played && balls != null
        ? '(${CricketMath.ballsToOvers(balls!)})'
        : null;

    return Semantics(
      button: enabled,
      selected: selected,
      label: played
          ? '$team, $runs for $wickets'
                '${overs == null ? '' : ', $overs overs'}'
          : '$team, yet to bat',
      child: ExcludeSemantics(
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(sp.radiusMd),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? teamColor
                  : (locked ? t.lockedFill : Colors.transparent),
              border: Border.all(
                color: selected ? teamColor : t.surfaceOutline,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(sp.radiusMd),
            ),
            child: Row(
              children: [
                TeamDot(selected ? 0xFFFFFFFF : colorValue, size: 10),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    team,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      color: ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (!played)
                  Text(
                    'yet to bat',
                    maxLines: 1,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: softInk,
                    ),
                  )
                else ...[
                  Text(
                    '$runs/$wickets',
                    maxLines: 1,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      height: 1,
                      color: ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (overs != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      overs,
                      maxLines: 1,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                        color: softInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Circle with the player's initials.
///
/// There are no player photos in this app, so the avatar is a solid team-colour
/// disc with white initials: it reads as a portrait slot without pretending to
/// be a picture, and it survives direct sunlight.
class InitialsAvatar extends StatelessWidget {
  final String name;
  final int colorValue;
  final double size;
  const InitialsAvatar(
    this.name, {
    super.key,
    required this.colorValue,
    this.size = 26,
  });

  static String initialsOf(String n) {
    final parts = n.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color(colorValue),
        shape: BoxShape.circle,
      ),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.38,
          height: 1,
        ),
      ),
    );
  }
}

/// Underlined tab strip — the switch between the scorecard and the summary.
///
/// An underline, not a pill: the tab reads as a heading, the underline says
/// which one is open, and nothing moves when the selection changes.
class UnderlineTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  const UnderlineTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: InkWell(
              onTap: () => onChanged(i),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      labels[i],
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        letterSpacing: 1,
                        color: i == selected ? t.accent : t.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 2.5,
                      color: i == selected ? t.accent : Colors.transparent,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A flat card: surface fill, 1.5px structural border, 18px corner, no shadow.
///
/// This is the only card in the app. Material's `Card` is banned in
/// `lib/screens`: it arrives with elevation, a surface tint and a margin no
/// screen here wants, and elevation is a shadow this app does not ship.
///
/// Two voices, one widget:
/// - the default is the **framed** card — a 1.5px `surfaceOutline` frame that
///   survives direct sun, used where a card is the primary structure;
/// - [soft] is the **panel** — `surfaceTint` fill and a 1px `borderRow`
///   hairline, for a secondary group inside a screen that already has frames.
class RectCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// `primaryFill` + `onPrimaryFill`: reserved for the live "act now" strip.
  final bool inverted;

  /// Tinted panel voice: `surfaceTint` fill, hairline rule, no heavy frame.
  final bool soft;

  /// Solid fill override, for a team band or an event slab.
  final Color? fill;
  final Color? borderColor;
  const RectCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.inverted = false,
    this.soft = false,
    this.fill,
    this.borderColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // An inverted card is a plate, so the default ink inside it has to flip
    // with the plate. Without this an uncoloured `Text` inherits `onSurface`
    // and disappears into `primaryFill` — black on black in day, white on
    // white at night. An explicit child style still wins.
    final body = DefaultTextStyle.merge(
      style: TextStyle(
        color: inverted ? t.onPrimaryFill : t.onSurface,
        fontFamily: 'Inter',
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: inverted ? t.onPrimaryFill : t.onSurface),
        child: Padding(padding: padding, child: child),
      ),
    );
    final face =
        fill ?? (inverted ? t.primaryFill : (soft ? t.surfaceTint : t.surface));
    final frame =
        borderColor ??
        (inverted ? t.primaryFill : (soft ? t.borderRow : t.surfaceOutline));
    final frameWidth = (borderColor != null || !soft) ? 1.5 : 1.0;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: face,
        borderRadius: BorderRadius.circular(context.spacing.radiusLg),
        border: Border.all(color: frame, width: frameWidth),
      ),
      child: onTap == null
          ? body
          : Material(
              color: Colors.transparent,
              child: InkWell(onTap: onTap, child: body),
            ),
    );
  }
}

/// The app bar: flat, `scaffoldBg`, one 1px hairline, uppercase w800 title.
///
/// A thin wrapper rather than a new header, so `Scaffold.appBar` keeps working
/// and the theme still owns the colours.
class RectAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget> actions;
  const RectAppBar({required this.title, this.actions = const [], super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    title: Text(title.toUpperCase()),
    actions: actions,
    shape: Border(bottom: BorderSide(color: context.tokens.borderRow)),
  );
}

/// One settings line: label, optional reason, optional control.
///
/// Replaces `ListTile` and `SwitchListTile` so a settings list stops looking
/// like stock Material. Locked state is a solid fill with full-contrast ink,
/// never an opacity — the reason is written in [subtitle].
class SettingsRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool locked;
  final bool last;
  const SettingsRow({
    required this.label,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
    this.locked = false,
    this.last = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = locked ? t.lockedInk : t.onSurface;
    final subInk = locked ? t.lockedInk : t.mutedInk;
    final body = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: locked ? t.lockedFill : null,
        border: last ? null : Border(bottom: BorderSide(color: t.borderRow)),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: ink),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: subInk,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (locked) ...[
            const SizedBox(width: 8),
            Icon(Icons.lock, size: 16, color: t.lockedInk),
          ] else if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
    if (locked) return body;
    // A row whose control is a toggle is tappable along its whole width: a
    // 48dp knob is a small target for a thumb in the sun, and tapping the
    // label of a switch is what everyone tries first anyway.
    final toggle = trailing;
    final tap =
        onTap ??
        (toggle is RectToggle
            ? () => toggle.onChanged?.call(!toggle.value)
            : null);
    if (tap == null) return body;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: tap, child: body),
    );
  }
}

/// A rectangular toggle: solid track, solid knob, no pill.
///
/// The M3 switch is the last pill-shaped silhouette left in the chrome. This
/// keeps the 48dp target and states the value in shape and colour, never in
/// colour alone (the knob moves, and Semantics carries `toggled`).
class RectToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticsLabel;
  const RectToggle({
    required this.value,
    this.onChanged,
    this.semanticsLabel,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onChanged != null;
    final track = enabled ? (value ? t.accent : t.lockedFill) : t.lockedFill;
    final knob = enabled ? (value ? t.onAccent : t.lockedInk) : t.lockedInk;
    return Semantics(
      toggled: value,
      label: semanticsLabel,
      button: true,
      child: InkWell(
        onTap: enabled ? () => onChanged!(!value) : null,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              width: 46,
              height: 28,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: track,
                borderRadius: BorderRadius.circular(8),
                // Off is a drawn control, not a wash: `lockedFill` on a white
                // row is a 1.1:1 difference and reads as a floating knob.
                border: Border.all(
                  color: enabled && value ? t.accent : t.surfaceOutline,
                  width: 1.5,
                ),
              ),
              child: AnimatedAlign(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 140),
                curve: Curves.easeOutCubic,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: knob,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A text field with a persistent label above it.
///
/// The theme owns the border, fill and focus ring; this exists so every screen
/// asks for the same field instead of hand-rolling an `InputDecoration`.
class RectField extends StatelessWidget {
  final String label;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final String? hint;
  final String? errorText;
  final ValueChanged<String>? onSubmitted;
  final TextCapitalization textCapitalization;
  final bool autofocus;
  final TextInputAction textInputAction;
  const RectField({
    required this.label,
    this.controller,
    this.onChanged,
    this.prefixIcon,
    this.suffixIcon,
    this.hint,
    this.errorText,
    this.onSubmitted,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
    this.textInputAction = TextInputAction.done,
    super.key,
  });

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    autofocus: autofocus,
    textCapitalization: textCapitalization,
    textInputAction: textInputAction,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
      prefixIcon: prefixIcon == null
          ? null
          : Icon(prefixIcon, size: 20, color: context.tokens.mutedInk),
      suffixIcon: suffixIcon,
    ),
  );
}

/// The top of a sheet: title, optional caption, optional team band, one exit.
///
/// A banded header carries white ink on a saturated team colour; a flat header
/// sits on the sheet surface with a hairline underneath. Nothing here floats.
class SheetHeader extends StatelessWidget {
  final String title;
  final String? caption;
  final Color? band;
  final Widget? trailing;
  final VoidCallback? onClose;
  const SheetHeader({
    required this.title,
    this.caption,
    this.band,
    this.trailing,
    this.onClose,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final banded = band != null;
    final ink = banded ? Colors.white : t.onSurface;
    final subInk = banded ? Colors.white : t.mutedInk;
    return Container(
      color: band,
      padding: EdgeInsets.fromLTRB(16, banded ? 0 : 14, 6, banded ? 8 : 10),
      decoration: banded
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: t.borderRow)),
            ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: banded ? 18 : 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: ink,
                  ),
                ),
                if (caption != null)
                  Text(
                    caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: subInk,
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
          if (onClose != null)
            IconButton(
              onPressed: onClose,
              tooltip: 'Close',
              color: ink,
              icon: const Icon(Icons.close, size: 20),
            ),
        ],
      ),
    );
  }
}

/// A micro-label above a control cluster inside a card.
///
/// Not a heading: it is the caption that tells you what the next row of keys
/// sets. `w800` at 10px with 1.4 tracking is the smallest legible size at
/// arm's length in sun, which is why it never goes smaller.
class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 2),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
        color: context.tokens.mutedInk,
      ),
    ),
  );
}

/// The header band of a card section: solid fill, uppercase micro-label, one
/// optional figure on the right.
///
/// This is the table-header language from DESIGN.md — the same band leads a
/// batting table, a squad panel and a settings group, so every card in the app
/// announces itself the same way instead of using a bare bold line.
class SectionBand extends StatelessWidget {
  final String title;
  final String? trailing;
  final Color? fill;
  final Color? ink;
  const SectionBand(
    this.title, {
    this.trailing,
    this.fill,
    this.ink,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = ink ?? t.onPrimaryFill;
    return Container(
      color: fill ?? t.primaryFill,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: fg,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Text(
              trailing!,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                color: fg,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
