import 'package:flutter/material.dart';

import '../domain/players.dart';
import '../math.dart';
import '../store.dart';
import '../theme.dart';
import 'widgets.dart';
import 'scorecard.dart';
import 'summary.dart';

String fmt1(double? v) => v == null ? '—' : v.toStringAsFixed(1);
String fmt2(double? v) => v == null ? '—' : v.toStringAsFixed(2);

/// Striker / non-striker / bowler at a glance. Read-only numbers; the only
/// mutating controls are the pickers.
void showPlayerStatsSheet(BuildContext context, MatchStore store) {
  final sheet = store.currentSheet;
  if (sheet == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Player tracking is off for this match')),
    );
    return;
  }
  showAppSheet(
    context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => ListenableBuilder(
      listenable: store,
      builder: (_, _) {
        final s = store.currentSheet;
        if (s == null) return const SizedBox.shrink();
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (store.lastChange != null) ...[
                  _undoBanner(context, store, store.lastChange!),
                  const SizedBox(height: 10),
                ],
                _rowsHeader(context, 'Batter', const ['R', 'B', '4s', '6s']),
                if (s.striker != null)
                  _batterRow(context, store, s, s.striker!, isStriker: true),
                if (s.nonStriker != null)
                  _batterRow(
                    context,
                    store,
                    s,
                    s.nonStriker!,
                    isStriker: false,
                  ),
                const SizedBox(height: 6),
                _partnershipRow(s),
                const SizedBox(height: 10),
                if (s.currentBowler != null) BowlerRows([s.currentBowler!]),
                Row(
                  children: [
                    Expanded(
                      child: RectBtn(
                        primary: false,
                        onTap: () {
                          Navigator.pop(context);
                          showSwapSheet(context, store);
                        },
                        child: const Text('SWAP ENDS'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: RectBtn(
                        primary: false,
                        onTap: () {
                          Navigator.pop(context);
                          showBowlerSheet(context, store);
                        },
                        child: const Text('CHANGE BOWLER'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                RectBtn(
                  primary: false,
                  onTap: () {
                    Navigator.pop(context);
                    showScorecard(context, store);
                  },
                  child: const Text('FULL SCORECARD'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Undo strip for the last batter change.
///
/// The umpire's complaint was that a change they did not like cost a trip to
/// the keypad's UNDO button. This puts it one tap away, right where the
/// change happened.
Widget _undoBanner(BuildContext context, MatchStore store, String what) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: context.tokens.primaryFill,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        Icon(Icons.swap_horiz, size: 18, color: context.tokens.onPrimaryFill),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            what,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
        RectBtn(
          primary: false,
          onTap: () => store.undo(),
          child: const Text('UNDO'),
        ),
      ],
    ),
  );
}

/// Column header band: label left, stat titles right, in the same solid band
/// as every other table in the app.
///
/// It used to paint `preset.heroBg`, which meant picking Game Boy turned this
/// sheet's header green — the preset boundary exists so that cannot happen.
Widget _rowsHeader(BuildContext context, String label, List<String> cols) {
  final t = context.tokens;
  return Container(
    color: t.primaryFill,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: t.onPrimaryFill,
              fontWeight: FontWeight.w800,
              fontSize: 11,
              letterSpacing: 1.2,
            ),
          ),
        ),
        for (final c in cols)
          SizedBox(
            width: 44,
            child: Text(
              c,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: t.onPrimaryFill,
                fontWeight: FontWeight.w800,
                fontSize: 10,
                letterSpacing: 0.6,
              ),
            ),
          ),
      ],
    ),
  );
}

Widget _batterRow(
  BuildContext context,
  MatchStore store,
  InningsSheet s,
  BattingCard c, {
  required bool isStriker,
}) {
  final p = _playerOf(store, c.playerId);
  return InkWell(
    // Tap the batter to change or retire him. Long-press used to be the only
    // way in, and it was undiscoverable: the umpire had to know the gesture.
    onTap: () =>
        showBatterOptionsSheet(context, store, c, isStriker: isStriker),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.tokens.borderRow)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${c.name}${isStriker ? ' *' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: context.tokens.mutedInk,
                    ),
                  ],
                ),
                Text(
                  'SR ${fmt1(c.strikeRate)}${p == null ? '' : ' | ${battingStyleLabel(p.battingStyle)}'}',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
          for (final v in [
            '${c.runs}',
            '${c.balls}',
            '${c.fours}',
            '${c.sixes}',
          ])
            SizedBox(
              width: 44,
              child: Text(
                v,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: v == '${c.runs}'
                      ? FontWeight.w900
                      : FontWeight.w700,
                  fontSize: v == '${c.runs}' ? 16 : 13,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

Widget _partnershipRow(InningsSheet s) {
  final last = s.fallOfWickets.isEmpty ? null : s.fallOfWickets.last;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            "P'ship: ${s.partnershipRuns} (${s.partnershipBalls})",
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ),
        if (last != null)
          Expanded(
            child: Text(
              'Last wkt: ${last.name} ${last.runs} (${last.balls})',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12),
            ),
          ),
      ],
    ),
  );
}

Player? _playerOf(MatchStore store, String id) {
  for (final p in store.roster) {
    if (p.id == id) return p;
  }
  return null;
}

/// What to do with the batter who is at the crease.
///
/// Two steps in one sheet: first WHAT HAPPENED (change the man / he is out),
/// then WHO COMES IN. The replacement list replaces the question in place
/// rather than stacking another sheet on top, so there is never a pile of
/// sheets to back out of.
void showBatterOptionsSheet(
  BuildContext context,
  MatchStore store,
  BattingCard card, {
  required bool isStriker,
}) {
  showAppSheet(
    context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetCtx) =>
        _BatterOptions(store: store, card: card, isStriker: isStriker),
  );
}

class _BatterOptions extends StatefulWidget {
  final MatchStore store;
  final BattingCard card;
  final bool isStriker;
  const _BatterOptions({
    required this.store,
    required this.card,
    required this.isStriker,
  });
  @override
  State<_BatterOptions> createState() => _BatterOptionsState();
}

class _BatterOptionsState extends State<_BatterOptions> {
  /// Null while the first question is on screen; set once the umpire has said
  /// what happened, which switches the sheet to the replacement list.
  DismissalType? _retireAs;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final sheet = store.currentSheet;
    if (sheet == null) return const SizedBox.shrink();
    final card = widget.card;
    // The striker is the live actor, so his sheet leads with the go-fill; the
    // non-striker's is quieter. Two unrelated brand colours read as decoration.
    final accent = widget.isStriker
        ? context.tokens.primaryFill
        : context.tokens.mutedInk;
    final retireAs = _retireAs;
    if (retireAs == null) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RowSectionLabel(card.name.toUpperCase(), color: accent),
              const SizedBox(height: 4),
              Text(
                '${widget.isStriker ? "Striker's end" : "Non-striker's end"} • ${card.runs} off ${card.balls}',
                style: const TextStyle(fontSize: 12),
              ),
              RowSectionLabel('WHAT HAPPENED?', color: accent),
              PlayerRow(
                name: 'CHANGE BATTER',
                subtitle: 'He retires, not out — the newcomer takes his end',
                onTap: () =>
                    setState(() => _retireAs = DismissalType.retiredHurt),
              ),
              PlayerRow(
                name: 'RETIRE OUT',
                subtitle: 'He is out — a wicket falls',
                onTap: () =>
                    setState(() => _retireAs = DismissalType.retiredOut),
              ),
            ],
          ),
        ),
      );
    }

    final outId = widget.isStriker ? sheet.strikerId : sheet.nonStrikerId;
    final otherId = widget.isStriker ? sheet.nonStrikerId : sheet.strikerId;
    final options = sheet.replacementOptions(outId ?? '', otherId);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RowSectionLabel('WHO COMES IN?', color: accent),
            if (options.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Text('No batters left.', style: TextStyle(fontSize: 12)),
              )
            else
              for (final id in options)
                Builder(
                  builder: (_) {
                    final returning = (sheet.batting[id]?.position ?? 0) > 0;
                    return PlayerRow(
                      name: sheet.nameOf(id),
                      subtitle: returning
                          ? 'Retired hurt — coming back in'
                          : 'Yet to bat • ${sheet.battingTeam}',
                      onTap: () {
                        final err = store.substituteBatter(
                          atStrikerEnd: widget.isStriker,
                          newcomerId: id,
                          retireAs: retireAs,
                        );
                        if (err != null) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(err)));
                          return;
                        }
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}

/// One-tap dismissal: type chips on top, next batter below. Tapping a name
/// commits the wicket AND the incoming batter in the same store call.
void showDismissalSheet(
  BuildContext context,
  MatchStore store,
  DismissalType initial,
) {
  final sheet = store.currentSheet;
  // Untracked matches keep the old instant behaviour.
  if (sheet == null) {
    store.score(
      action: 'WICKET',
      wicketType: initial.label,
      dismissal: initial.name,
    );
    return;
  }
  // The pill row can still change the type, so this one is mutable.
  var type = initial;
  String? fielder;
  // Explicit exclusion: the out batter, the non-striker, the dismissed and
  // the retired-out never appear. Retired-hurt returnees do.
  final outId = sheet.strikerId ?? '';
  final waiting = sheet.nextBatterOptions(outId);

  // If no batters left to come in, this wicket completes the innings.
  // Record it immediately instead of showing an empty sheet.
  if (waiting.isEmpty) {
    store.score(
      action: 'WICKET',
      wicketType: initial.label,
      dismissal: initial.name,
      fielderName: fielder,
      newBatterId: '',
    );
    return;
  }

  showAppSheet(
    context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (ctx, setSheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'OUT • ${sheet.nameOf(sheet.strikerId ?? '')}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in DismissalType.values)
                    if (d != DismissalType.retiredHurt &&
                        d != DismissalType.retiredOut)
                      ChoiceChip(
                        label: Text(d.label),
                        selected: type == d,
                        onSelected: (_) {
                          // Run-out asks its own three questions, which live in
                          // one place (RunOutForm). Keeping a second, inline
                          // copy here is how the stale one survived: bare 0..3
                          // chips, no end question, and the end silently
                          // defaulting to the striker's.
                          if (d == DismissalType.runOut) {
                            Navigator.pop(sheetCtx);
                            showRunOutSheet(context, store);
                            return;
                          }
                          setSheet(() {
                            type = d;
                            fielder = null;
                          });
                        },
                      ),
                ],
              ),
              if (store.askFielder && type.hasFielder) ...[
                const SizedBox(height: 12),
                const Text(
                  'WHO TOOK IT? (optional)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Builder(
                  builder: (_) {
                    // Fielders come from the FIELDING (bowling) side's squad in
                    // XI order — the bowling map holds every registered player,
                    // so its keys showed batters as fielders.
                    final m = store.match!;
                    final squadIds = sheet.bowlingTeam == m.config.teamA
                        ? m.config.squadA
                        : m.config.squadB;
                    final ids = squadIds.isEmpty
                        ? sheet.bowling.keys
                              .where((id) => id != sheet.strikerId)
                              .toList()
                        : squadIds
                              .where((id) => id != sheet.strikerId)
                              .toList();
                    return Column(
                      children: [
                        for (final id in ids)
                          InkWell(
                            onTap: () => setSheet(() {
                              fielder = fielder == sheet.nameOf(id)
                                  ? null
                                  : sheet.nameOf(id);
                            }),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      sheet.nameOf(id),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    fielder == sheet.nameOf(id)
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                    color: fielder == sheet.nameOf(id)
                                        ? Colors.green
                                        : Colors.grey,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
              const SizedBox(height: 12),
              const Text(
                'NEXT BATTER',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              if (waiting.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Text(
                    'Innings complete — wicket recorded.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                )
              else
                for (final id in waiting)
                  Builder(
                    builder: (_) {
                      final returning = (sheet.batting[id]?.position ?? 0) > 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: RectBtn(
                          primary: false,
                          onTap: () {
                            Navigator.pop(sheetCtx);
                            // The enum travels with the label in every path, so a
                            // dismissal can never be recorded as something else
                            // because two strings did not match exactly.
                            final err = store.score(
                              action: 'WICKET',
                              wicketType: type.label,
                              dismissal: type.name,
                              fielderName: fielder,
                              newBatterId: id,
                            );
                            if (err != null && context.mounted) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(err)));
                            }
                          },
                          child: Text(
                            returning
                                ? '${sheet.nameOf(id)} (returning)'
                                : sheet.nameOf(id),
                          ),
                        ),
                      );
                    },
                  ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Bowler picker with live figures. The just-bowled bowler is excluded by law.
void showBowlerSheet(
  BuildContext context,
  MatchStore store, {
  bool auto = false,
}) {
  final sheet = store.currentSheet;
  if (sheet == null) return;
  // Candidates are the BOWLING side's squad in XI order — never the batters.
  // (The bowling map holds every registered player, so reading its keys
  // showed batting names as bowlers.)
  final m = store.match!;
  final squadIds = sheet.bowlingTeam == m.config.teamA
      ? m.config.squadA
      : m.config.squadB;
  final inXi = squadIds.isEmpty
      ? sheet.bowling.keys.toList()
      : [
          for (final id in squadIds)
            if (sheet.bowling.containsKey(id)) id,
        ];
  // Anyone who already bowled but is not in the XI (mid-match squad edits)
  // stays visible rather than vanishing.
  final candidates = [
    ...inXi,
    for (final id in sheet.bowling.keys)
      if (!inXi.contains(id) &&
          (sheet.bowling[id]!.balls > 0 || sheet.bowling[id]!.wickets > 0))
        id,
  ];
  showAppSheet(
    context,
    showDragHandle: true,
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              auto ? 'OVER DONE — NEXT BOWLER' : 'CHANGE BOWLER',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            if (sheet.lastBowlerId != null) ...[
              const SizedBox(height: 4),
              Text(
                'Prev: ${sheet.nameOf(sheet.lastBowlerId!)} (${_oversBowled(sheet, sheet.lastBowlerId!)} overs)',
                style: const TextStyle(fontSize: 12),
              ),
            ],
            const SizedBox(height: 4),
            const Text(
              'Tap a name; they bowl the whole over.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            for (final id in candidates)
              Builder(
                builder: (_) {
                  final c = sheet.bowling[id]!;
                  final allowed = sheet.canBowl(id);
                  return PlayerRow(
                    name: c.name,
                    selected: false,
                    enabled: allowed,
                    blockedReason: allowed
                        ? null
                        : sheet.bowlBlockReason(id) ?? 'unavailable',
                    subtitle: bowlerFigureLine(c),
                    trailing: BowlerFigureBlock(c),
                    onTap: allowed
                        ? () {
                            final err = store.setBowler(id);
                            if (err != null) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(err)));
                              return;
                            }
                            Navigator.pop(context);
                          }
                        : null,
                  );
                },
              ),
          ],
        ),
      ),
    ),
  );
}

/// Who comes next — the only question a plain dismissal leaves open.
///
/// Bowled needs no runs count and no end choice, so the full dismissal sheet
/// was pure friction: seven wicket-type pills to answer a single question.
void showNextBatterSheet(
  BuildContext context,
  MatchStore store, {
  required DismissalType type,
}) {
  final sheet = store.currentSheet;
  if (sheet == null) {
    store.score(action: 'WICKET', wicketType: type.label, dismissal: type.name);
    return;
  }
  final outId = sheet.strikerId ?? '';
  final waiting = sheet.nextBatterOptions(outId);
  final outName = sheet.nameOf(outId);
  String? fielder;

  // If no batters left to come in, this wicket completes the innings.
  // Record it immediately instead of showing an empty sheet.
  if (waiting.isEmpty) {
    store.score(
      action: 'WICKET',
      wicketType: type.label,
      dismissal: type.name,
      fielderName: fielder,
      newBatterId: '',
    );
    return;
  }

  showAppSheet(
    context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (ctx, setSheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '$outName — ${type.label.toUpperCase()}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              RowSectionLabel('NEXT BATTER', color: context.tokens.primaryFill),
              if (waiting.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Text(
                    'No batters left.',
                    style: TextStyle(fontSize: 12),
                  ),
                )
              else
                for (final id in waiting)
                  Builder(
                    builder: (_) {
                      final returning = (sheet.batting[id]?.position ?? 0) > 0;
                      return PlayerRow(
                        name: sheet.nameOf(id),
                        subtitle: returning
                            ? 'Retired hurt — coming back in'
                            : 'Yet to bat • ${sheet.battingTeam}',
                        selected: false,
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          final err = store.score(
                            action: 'WICKET',
                            wicketType: type.label,
                            dismissal: type.name,
                            fielderName: fielder == null
                                ? null
                                : sheet.nameOf(fielder!),
                            newBatterId: id,
                          );
                          if (err != null && context.mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(err)));
                          }
                        },
                      );
                    },
                  ),
              if (store.askFielder && type.hasFielder) ...[
                RowSectionLabel(
                  'WHO TOOK IT? (optional)',
                  color: context.events.eventWicket.fill,
                ),
                for (final id in _fieldingIds(store, sheet))
                  PlayerRow(
                    name: sheet.nameOf(id),
                    subtitle: sheet.bowlingTeam,
                    selected: fielder == id,
                    onTap: () =>
                        setSheet(() => fielder = fielder == id ? null : id),
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// What the umpire said happened at a run-out.
class RunOutChoice {
  const RunOutChoice({
    required this.runs,
    required this.nonStrikerOut,
    required this.outAtStrikerEnd,
    this.fielderName,
  });

  /// Runs completed before the dismissal — the n in the W+n badge.
  final int runs;

  /// True when the batter at the non-striker's end was the one dismissed.
  final bool nonStrikerOut;

  /// True when the dismissal happened at the striker's end.
  final bool outAtStrikerEnd;

  final String? fielderName;
}

/// The run-out questions, written once.
///
/// A run-out is the one dismissal where WHO was out and WHICH END he was out
/// at are independent facts — a non-striker is routinely out at the striker's
/// end, and a striker can be out at the bowler's end. Both are asked, and the
/// end alone decides where the newcomer stands.
///
/// Every entry point renders this widget. The questions used to be written out
/// three times and the copy inside the full dismissal sheet had drifted: bare
/// 0..3 chips, no end question, and the end quietly defaulting to the
/// striker's, so the same physical run-out scored differently depending on
/// which sheet the umpire happened to open.
class RunOutForm extends StatefulWidget {
  const RunOutForm({super.key, required this.store, required this.onConfirm});

  final MatchStore store;
  final void Function(RunOutChoice choice) onConfirm;

  @override
  State<RunOutForm> createState() => _RunOutFormState();
}

class _RunOutFormState extends State<RunOutForm> {
  var runs = 0;
  var nonStrikerOut = false;
  var outAtStrikerEnd = true;
  String? fielder;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final sheet = store.currentSheet;
    // An untracked match has no XI to name, so the rows describe the roles.
    final strikerName = sheet == null || sheet.strikerId == null
        ? 'Striker — facing the bowler'
        : sheet.nameOf(sheet.strikerId!);
    final nonStrikerName = sheet == null || sheet.nonStrikerId == null
        ? 'Non-striker — the other end'
        : sheet.nameOf(sheet.nonStrikerId!);
    final safeName = nonStrikerOut ? strikerName : nonStrikerName;
    final badge = wicketBadge(runs);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RowSectionLabel('RUN OUT', color: context.events.eventWicket.fill),
        const SizedBox(height: 6),
        RowSectionLabel(
          '1. RUNS COMPLETED',
          color: context.events.eventWicket.fill,
        ),
        // 0–2 only: three completed runs before a run-out is a rarity in this
        // format, and the fourth row pushed the confirm key off short screens.
        for (final n in [0, 1, 2])
          PlayerRow(
            // The badge IS the label. It is what the strip, the overs history
            // and the scorecard will show for this ball, so the option the
            // umpire taps reads the same as the result he gets back.
            name: wicketBadge(n),
            subtitle: n == 0
                ? 'No run completed — out at his own end'
                : '$n run${n == 1 ? '' : 's'} completed before the dismissal',
            selected: runs == n,
            onTap: () => setState(() => runs = n),
          ),
        RowSectionLabel(
          '2. WHO WAS DISMISSED?',
          color: context.events.eventWicket.fill,
        ),
        PlayerRow(
          name: strikerName,
          subtitle: sheet == null
              ? 'On strike'
              : '${sheet.battingTeam} • facing the bowler',
          selected: !nonStrikerOut,
          onTap: () => setState(() => nonStrikerOut = false),
        ),
        PlayerRow(
          name: nonStrikerName,
          subtitle: sheet == null
              ? 'At the opposite end'
              : '${sheet.battingTeam} • at the other end',
          selected: nonStrikerOut,
          onTap: () => setState(() => nonStrikerOut = true),
        ),
        RowSectionLabel(
          '3. WHICH END WAS HE OUT AT?',
          color: context.events.eventWicket.fill,
        ),
        PlayerRow(
          name: "Striker's end",
          subtitle: 'Where he was facing',
          selected: outAtStrikerEnd,
          onTap: () => setState(() => outAtStrikerEnd = true),
        ),
        PlayerRow(
          name: "Bowler's end",
          subtitle: 'Where his partner was',
          selected: !outAtStrikerEnd,
          onTap: () => setState(() => outAtStrikerEnd = false),
        ),
        const SizedBox(height: 8),
        // State the consequence, so neither question is a guess.
        Text(
          outAtStrikerEnd
              ? "$badge · out at the striker's end — the new batter takes that end and faces next."
              : "$badge · out at the bowler's end — the new batter fills that gap and $safeName keeps his end and stays on strike.",
          style: const TextStyle(fontSize: 11),
        ),
        if (sheet != null && store.askFielder) ...[
          RowSectionLabel(
            'WHO TOOK IT? (optional)',
            color: context.events.eventWicket.fill,
          ),
          for (final id in _fieldingIds(store, sheet))
            PlayerRow(
              name: sheet.nameOf(id),
              subtitle: sheet.bowlingTeam,
              selected: fielder == id,
              onTap: () => setState(() => fielder = fielder == id ? null : id),
            ),
        ],
        const SizedBox(height: 14),
        RectBtn(
          onTap: () => widget.onConfirm(
            RunOutChoice(
              runs: runs,
              nonStrikerOut: nonStrikerOut,
              outAtStrikerEnd: outAtStrikerEnd,
              fielderName: fielder == null || sheet == null
                  ? null
                  : sheet.nameOf(fielder!),
            ),
          ),
          child: Text('$badge · WHO COMES NEXT ›'),
        ),
      ],
    );
  }
}

/// Shows the run-out questions. Nothing is scored here — confirming
/// advances to the next-batter sheet. The ball exists only once a batter
/// is picked (or the innings is over and nobody is owed).
///
/// The scroll view and isScrollControlled are load-bearing: the untracked
/// version used to be a plain Column inside a sheet capped at 9/16 of the
/// screen, so question 3 and the confirm button could sit past the cap with no
/// way to scroll to them.
void showRunOutSheet(BuildContext context, MatchStore store) {
  // Untracked: there is no XI, so "who was out" and "which end" are discarded
  // by the store anyway — the three-question form asked for answers it then
  // threw away, three sections deep, to end up with one badge. One tap says
  // everything that is actually recorded.
  if (!store.tracking) {
    _showRunOutPills(context, store);
    return;
  }
  showAppSheet(
    context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetCtx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: RunOutForm(
          store: store,
          onConfirm: (c) {
            Navigator.pop(sheetCtx);
            showNextBatterAfterRunOut(context, store, c);
          },
        ),
      ),
    ),
  );
}

/// The untracked run-out: four pills, one tap, nothing else to answer.
void _showRunOutPills(BuildContext context, MatchStore store) {
  showAppSheet(
    context,
    showDragHandle: true,
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RowSectionLabel('RUN OUT', color: context.events.eventWicket.fill),
            const SizedBox(height: 10),
            _RunOutPills(
              onPick: (runs) {
                Navigator.pop(sheetCtx);
                final err = store.score(
                  action: 'WICKET',
                  runs: runs,
                  wicketType: DismissalType.runOut.label,
                  dismissal: DismissalType.runOut.name,
                );
                if (err != null && context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(err)));
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// `W+0 … W+2`, then `MORE` swaps in `W+3 … W+5`.
///
/// A swap rather than a longer list: the row keeps four pills and the same
/// height either way, so the sheet never jumps under the thumb that is about
/// to tap. Three completed runs before a run-out is rare and five is a
/// collector's item, which is why they live behind the second state.
class _RunOutPills extends StatefulWidget {
  const _RunOutPills({required this.onPick});

  final void Function(int runs) onPick;

  @override
  State<_RunOutPills> createState() => _RunOutPillsState();
}

class _RunOutPillsState extends State<_RunOutPills> {
  var more = false;

  static const _common = [0, 1, 2];
  static const _rare = [3, 4, 5];

  @override
  Widget build(BuildContext context) {
    final runs = more ? _rare : _common;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final n in runs)
          SizedBox(
            width: 72,
            child: PillBtn(label: 'W+$n', onTap: () => widget.onPick(n)),
          ),
        SizedBox(
          width: 72,
          child: PillBtn(
            label: more ? 'LESS ‹' : 'MORE ›',
            quiet: true,
            onTap: () => setState(() => more = !more),
          ),
        ),
      ],
    );
  }
}

/// Second sheet after run-out facts: pick who comes next. Scores the one
/// atomic ball with [newBatterId]. Skipped when nobody is left to bat or
/// the innings ends on this ball (last over ball, last wicket, chase won).
/// Closing without a pick records nothing — the umpire re-taps WICKET.
void showNextBatterAfterRunOut(
  BuildContext context,
  MatchStore store,
  RunOutChoice c,
) {
  final sheet = store.currentSheet;
  final m = store.match;
  final inn = store.innings;
  if (sheet == null || m == null || inn == null) {
    _scoreRunOutNow(context, store, c, null);
    return;
  }

  final outId = c.nonStrikerOut
      ? (sheet.nonStrikerId ?? '')
      : (sheet.strikerId ?? '');
  final waiting = sheet.nextBatterOptions(outId);
  if (waiting.isEmpty || _runOutEndsInnings(store, c)) {
    _scoreRunOutNow(context, store, c, '');
    return;
  }

  final badge = wicketBadge(c.runs);
  final outName = outId.isEmpty ? '—' : sheet.nameOf(outId);
  final endLine = c.outAtStrikerEnd ? "STRIKER'S END" : "BOWLER'S END";
  showAppSheet(
    context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetCtx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$badge · $outName OUT — $endLine',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            RowSectionLabel('NEXT BATTER', color: context.colors.primary),
            for (final id in waiting)
              PlayerRow(
                name: sheet.nameOf(id),
                subtitle: (sheet.batting[id]?.position ?? 0) > 0
                    ? 'Retired hurt — coming back in'
                    : 'Yet to bat • ${sheet.battingTeam}',
                selected: false,
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _scoreRunOutNow(context, store, c, id);
                },
              ),
            const SizedBox(height: 8),
            RectBtn(
              primary: false,
              onTap: () => Navigator.pop(sheetCtx),
              child: const Text('CANCEL — RECORD NOTHING'),
            ),
          ],
        ),
      ),
    ),
  );
}

void _scoreRunOutNow(
  BuildContext context,
  MatchStore store,
  RunOutChoice c,
  String? newBatterId,
) {
  final err = store.score(
    action: 'WICKET',
    runs: c.runs,
    wicketType: DismissalType.runOut.label,
    dismissal: DismissalType.runOut.name,
    fielderName: c.fielderName,
    newBatterId: newBatterId,
    outAtNonStrikerEnd: c.nonStrikerOut,
    outAtStrikerEnd: c.outAtStrikerEnd,
  );
  if (err != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
  }
}

/// Mirrors `_checkEnd` before the ball is scored: does this run-out end the
/// innings (last legal ball, last wicket, or chase already won)?
bool _runOutEndsInnings(MatchStore store, RunOutChoice c) {
  final m = store.match;
  final inn = store.innings;
  if (m == null || inn == null) return false;
  final maxBalls = CricketMath.totalBalls(m.config.totalOvers);
  final maxW = CricketMath.getMaxWickets(
    m.config.playersPerSide,
    m.config.rules.lastManStanding,
  );
  if (inn.wickets + 1 >= maxW) return true;
  if (!store.nbArmed && inn.legalDeliveries + 1 >= maxBalls) return true;
  if (m.currentInnings == 2) {
    final tgt = m.target ?? (m.innings1.runs + 1);
    if (inn.runs + c.runs >= tgt) return true;
  }
  return false;
}

/// Fielding side's XI, for the optional fielder credit.
List<String> _fieldingIds(MatchStore store, InningsSheet sheet) {
  final m = store.match!;
  final ids = sheet.bowlingTeam == m.config.teamA
      ? m.config.squadA
      : m.config.squadB;
  return [
    for (final id in ids)
      if (id != sheet.strikerId && id != sheet.nonStrikerId) id,
  ];
}

/// Overs bowled by [id], shown as `4.3` on the bowler picker.
String _oversBowled(InningsSheet sheet, String id) {
  final c = sheet.bowling[id];
  if (c == null) return '0';
  return '${c.balls ~/ 6}.${c.balls % 6}';
}

/// Which of the three answers the next name tap fills.
enum _StartRole { striker, nonStriker, bowler }

/// Innings start: three answers, one list.
///
/// The old sheet was three independently collapsing groups, so a squad was
/// repeated three times, the non-striker group listed the striker as a dead
/// "already the striker" row, and the bowler group wore wicket crimson.
///
/// Now the slots ARE the state. A picked name appears once — in its slot —
/// and leaves the pool entirely: it is never listed twice and never listed
/// locked. Tapping a filled slot takes the answer back; picking a name while
/// that slot is active replaces it. Both are one tap, with the whole tile as
/// the target, so nothing here depends on hitting a small icon.
void showInningsStartSheet(BuildContext context, MatchStore store) {
  final sheet = store.currentSheet;
  if (sheet == null) return;
  showAppSheet(
    context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _InningsStartSheet(store: store),
  );
}

class _InningsStartSheet extends StatefulWidget {
  final MatchStore store;
  const _InningsStartSheet({required this.store});
  @override
  State<_InningsStartSheet> createState() => _InningsStartSheetState();
}

class _InningsStartSheetState extends State<_InningsStartSheet> {
  final _search = TextEditingController();
  String? _striker;
  String? _nonStriker;
  String? _bowler;
  _StartRole _active = _StartRole.striker;

  @override
  void initState() {
    super.initState();
    // Re-entered before the first ball: begin from what is already set, so
    // the umpire changes one answer instead of re-answering all three.
    final s = widget.store.currentSheet;
    _striker = s?.strikerId;
    _nonStriker = s?.nonStrikerId;
    _bowler = s?.bowlerId;
    _active = _firstEmpty() ?? _StartRole.striker;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  _StartRole? _firstEmpty() {
    if (_striker == null) return _StartRole.striker;
    if (_nonStriker == null) return _StartRole.nonStriker;
    if (_bowler == null) return _StartRole.bowler;
    return null;
  }

  String? _idFor(_StartRole role) => switch (role) {
    _StartRole.striker => _striker,
    _StartRole.nonStriker => _nonStriker,
    _StartRole.bowler => _bowler,
  };

  void _assign(_StartRole role, String? id) {
    switch (role) {
      case _StartRole.striker:
        _striker = id;
      case _StartRole.nonStriker:
        _nonStriker = id;
      case _StartRole.bowler:
        _bowler = id;
    }
  }

  Set<String> get _taken =>
      {_striker, _nonStriker, _bowler}.whereType<String>().toSet();

  void _pick(Player p) {
    setState(() {
      _assign(_active, p.id);
      // The filter was typed to find THIS man; leaving it in place would hide
      // the man being picked next.
      _search.clear();
      // Auto-advance: the next empty answer, or stay put when all three are in
      // (then the next tap replaces that answer).
      _active = _firstEmpty() ?? _active;
    });
  }

  void _onSlot(_StartRole role) {
    setState(() {
      if (_idFor(role) != null) _assign(role, null);
      _active = role;
    });
  }

  void _clearAll() {
    setState(() {
      _striker = null;
      _nonStriker = null;
      _bowler = null;
      _active = _StartRole.striker;
      _search.clear();
    });
  }

  void _start() {
    final err = widget.store.startInnings(
      striker: _striker!,
      nonStriker: _nonStriker!,
      bowler: _bowler!,
    );
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final sheet = store.currentSheet;
    if (sheet == null) return const SizedBox.shrink();
    final cs = context.colors;
    final sp = context.spacing;
    final m = store.match!;
    final battingTeam = sheet.battingTeam;
    final teamColor = Color(
      battingTeam == m.config.teamA
          ? MatchStore.teamAColor
          : MatchStore.teamBColor,
    );
    // The pool follows the active answer: only the batting XI can bat, only
    // the bowling XI can bowl. A double-side player may hold one slot, never
    // two, because assigned names are excluded below.
    final poolTeam = _active == _StartRole.bowler
        ? sheet.bowlingTeam
        : battingTeam;
    final squad = store.squadForTeam(poolTeam);
    final q = _search.text.trim().toLowerCase();
    final taken = _taken;
    final pool = [
      for (final p in squad)
        if (!taken.contains(p.id) &&
            (q.isEmpty || p.name.toLowerCase().contains(q)))
          p,
    ];
    final ready = _striker != null && _nonStriker != null && _bowler != null;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context, battingTeam, teamColor),
            Padding(
              padding: EdgeInsets.fromLTRB(sp.md, 10, sp.md, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _slot(context, _StartRole.striker),
                      const SizedBox(width: 6),
                      _slot(context, _StartRole.nonStriker),
                      const SizedBox(width: 6),
                      _slot(context, _StartRole.bowler),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _search,
                    // No autofocus: at innings start the umpire wants names,
                    // not a keyboard covering them.
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Search player',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              tooltip: 'Clear search',
                              onPressed: () => setState(_search.clear),
                            ),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(sp.md, 4, sp.md, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (pool.isEmpty)
                      _emptyPool(context, squad.isEmpty, q, poolTeam)
                    else
                      for (final p in pool)
                        PlayerRow(name: p.name, onTap: () => _pick(p)),
                  ],
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: cs.surface,
                border: Border(
                  top: BorderSide(color: context.tokens.borderRow),
                ),
              ),
              padding: EdgeInsets.fromLTRB(sp.md, 10, sp.md, 12),
              child: Row(
                children: [
                  Expanded(
                    child: RectBtn(
                      primary: false,
                      onTap: _clearAll,
                      child: const Text('CLEAR ALL'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RectBtn(
                      onTap: ready ? _start : null,
                      child: Text(ready ? 'START INNINGS' : 'PICK ALL THREE'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Team-colour band: who is batting, how many answers are in, and one exit.
  Widget _header(BuildContext context, String team, Color teamColor) {
    final picked = _taken.length;
    return Container(
      color: teamColor,
      padding: const EdgeInsets.fromLTRB(16, 0, 6, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'OPENERS + BOWLER',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.6,
                  ),
                ),
                Text(
                  team,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$picked/3',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            tooltip: 'Close',
            color: Colors.white,
            icon: const Icon(Icons.close, size: 20),
          ),
        ],
      ),
    );
  }

  /// One answer. Active is the solid slab; filled-inactive is an outline with
  /// a check; empty writes out "TAP TO PICK" so no state is colour-only.
  Widget _slot(BuildContext context, _StartRole role) {
    final cs = context.colors;
    final t = context.tokens;
    final id = _idFor(role);
    final name = id == null
        ? null
        : (widget.store.currentSheet?.nameOf(id) ?? id);
    final active = _active == role;
    final ink = active
        ? t.onPrimaryFill
        : (id == null ? cs.onSurfaceVariant : cs.onSurface);
    final caption = switch (role) {
      _StartRole.striker => 'STRIKER',
      _StartRole.nonStriker => 'NON-STRIKER',
      _StartRole.bowler => 'BOWLER',
    };
    return Expanded(
      child: Semantics(
        button: true,
        label: name == null
            ? '$caption: not picked. Tap to select.'
            : '$caption: $name. Tap to change.',
        excludeSemantics: true,
        child: InkWell(
          onTap: () => _onSlot(role),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: active ? t.primaryFill : cs.surface,
              border: Border.all(
                color: active ? t.primaryFill : t.surfaceOutline,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                    color: active ? t.onPrimaryFill : cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name ?? 'TAP TO PICK',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: name == null ? 10 : 13,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                    ),
                    if (id != null && !active)
                      Icon(Icons.check, size: 14, color: t.statGoodInk),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// An empty pool always says which kind of empty it is.
  Widget _emptyPool(
    BuildContext context,
    bool squadEmpty,
    String query,
    String team,
  ) {
    final cs = context.colors;
    final message = squadEmpty
        ? 'No squad for $team — add players mid-match.'
        : (query.isNotEmpty
              ? 'No player matches "$query".'
              : 'Everyone in this XI is already picked.');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Text(
        message,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: cs.onSurfaceVariant,
        ),
      ),
    );
  }
}

void showSwapSheet(BuildContext context, MatchStore store) {
  final sheet = store.currentSheet;
  if (sheet == null) return;
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('SWAP ENDS?'),
      content: Text(
        '${sheet.nameOf(sheet.strikerId ?? '')} ★ ⇄ ${sheet.nameOf(sheet.nonStrikerId ?? '')}',
      ),
      actions: [
        RectBtn(
          primary: false,
          onTap: () => Navigator.pop(context),
          child: const Text('Keep'),
        ),
        RectBtn(
          onTap: () {
            store.swapStrike();
            Navigator.pop(context);
          },
          child: const Text('Swap'),
        ),
      ],
    ),
  );
}
