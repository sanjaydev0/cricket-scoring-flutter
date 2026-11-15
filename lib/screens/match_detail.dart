import 'package:flutter/material.dart';

import '../domain/players.dart';
import '../math.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import 'summary.dart';
import 'widgets.dart';

/// The one match-detail view.
///
/// The live scorecard, the archive detail and the result page all render this,
/// so a figure can never differ between them.
///
/// Layout follows the newspaper scorecard, not a stack of cards:
///
///   - a header with BOTH teams' scores and the result line;
///   - two team pills that switch which innings is on screen;
///   - flat tables (hairline dividers, no cards) for batting and bowling;
///   - a SUMMARY tab with the top performers of each innings.
///
/// Only one innings' players are ever on screen. Two innings of names on one
/// page is a wall, and the umpire wants one card at a time.
class MatchDetail extends StatefulWidget {
  final MatchStore store;

  /// Which innings opens the card. The live view opens on the innings being
  /// played; an archive opens on the first innings.
  final int initialInnings;

  /// Shows the small BALLS link that opens the over-by-over sheet. On by
  /// default for archives, where the ball history used to sit inline.
  final bool showBallsLink;

  const MatchDetail({
    super.key,
    required this.store,
    this.initialInnings = 1,
    this.showBallsLink = true,
  });

  @override
  State<MatchDetail> createState() => _MatchDetailState();
}

class _MatchDetailState extends State<MatchDetail> {
  int _tab = 0; // 0 = scorecard, 1 = summary
  late int _innings = widget.initialInnings;

  @override
  void initState() {
    super.initState();
    // Never open on an innings that does not exist.
    final m = widget.store.match;
    if (m != null && m.innings2 == null && _innings != 1) _innings = 1;
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final m = store.match;
    if (m == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: store,
      builder: (_, _) {
        final match = store.match!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            UnderlineTabs(
              labels: const ['SCORECARD', 'SUMMARY'],
              selected: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: 6),
            // No Expanded: the parent owns the scrolling, so the same widget
            // works as a whole screen and as a block inside a longer list.
            if (_tab == 0) _scorecardTab(store, match) else _summaryTab(store),
          ],
        );
      },
    );
  }

  /// The result line's ink follows its meaning.
  ///
  /// A decided result is the strongest sentence on the card, so it takes full
  /// ink. A live chase is an advisory figure, so it takes `statWarnInk`. A
  /// neutral state ("BLUE BATTING FIRST") is context, so it steps down to
  /// `ink70` — amber there reads as a warning about nothing, and on the cool
  /// palette it reads as a stain.
  Color _resultInk(Match m) {
    if (m.completed) return context.tokens.onSurface;
    if (m.currentInnings == 2 && m.target != null) {
      return context.tokens.statWarnInk;
    }
    return context.tokens.mutedInk;
  }

  /// The result line: how it ended, or what is still needed.
  String _resultLine(Match m) {
    if (m.completed) {
      if (m.winner == 'TIE') return 'MATCH TIED';
      final margin = m.winMargin ?? '';
      return margin.isEmpty ? '${m.winner} WON' : '${m.winner} WON BY $margin';
    }
    if (m.currentInnings == 2 && m.target != null) {
      final inn = m.innings2!;
      final need = m.target! - inn.runs;
      if (need <= 0) return 'WON';
      final ballsLeft =
          CricketMath.totalBalls(m.config.totalOvers) - inn.legalDeliveries;
      if (ballsLeft <= 0) return 'OUT OF OVERS';
      return 'NEED $need OFF $ballsLeft • RRR '
          '${CricketMath.calcRRR(need, ballsLeft)}';
    }
    return '${m.innings1.battingTeam} BATTING FIRST';
  }

  int _teamColor(String team) {
    final m = widget.store.match!;
    return team == m.config.teamA
        ? MatchStore.teamAColor
        : MatchStore.teamBColor;
  }

  // --- scorecard tab --------------------------------------------------------

  Widget _scorecardTab(MatchStore store, Match m) {
    final sheet = store.sheetFor(_innings);
    final inn = _innings == 1 ? m.innings1 : m.innings2;
    if (inn == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _band(1, m),
          const SizedBox(height: 8),
          _band(2, m),
          const SizedBox(height: 10),
          // The answer to the two scores above it. Ink follows meaning: a
          // decided result is the strongest sentence on the card, a live chase
          // is advisory, and "batting first" is only context.
          Center(
            child: Text(
              _resultLine(m),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: _resultInk(m),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (sheet != null && _innings == m.currentInnings && !m.completed)
            _nowLine(sheet),
          if (sheet == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No player card saved for this innings (scored without tracking).',
                style: TextStyle(fontSize: 12, color: context.tokens.mutedInk),
              ),
            )
          else ...[
            _battingTable(store, sheet, inn),
            _extrasRow(inn),
            _totalRow(inn),
            _yetToBat(store, sheet),
            const SizedBox(height: 16),
            _bowlingTable(store, sheet),
            _fallOfWickets(inn, sheet),
          ],
          if (widget.showBallsLink && _hasBalls(inn))
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.sports_cricket, size: 16),
                  label: const Text('BALLS'),
                  onPressed: () => _showBalls(store, inn, sheet),
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool _hasBalls(Innings inn) => inn.overs.any((o) => o.balls.isNotEmpty);

  /// One innings band: the card's header and its switcher.
  ///
  /// The score is stated here and nowhere else, which is why the old two-team
  /// header and the pill row under it are gone — they said the same figures
  /// twice in 20dp.
  Widget _band(int inningsNo, Match m) {
    final inn = inningsNo == 1 ? m.innings1 : m.innings2;
    final team =
        inn?.battingTeam ??
        (m.innings1.battingTeam == m.config.teamA
            ? m.config.teamB
            : m.config.teamA);
    return InningsBand(
      team: team,
      colorValue: _teamColor(team),
      runs: inn?.runs,
      wickets: inn?.wickets,
      balls: inn?.legalDeliveries,
      selected: _innings == inningsNo,
      enabled: inn != null,
      onTap: inn == null ? null : () => setState(() => _innings = inningsNo),
    );
  }

  /// One line: who is at the crease and who is bowling.
  ///
  /// The old three stacked rows were 160dp of screen for three names. One line
  /// says the same thing in 24dp.
  Widget _nowLine(InningsSheet sheet) {
    final striker = sheet.striker;
    final nonStriker = sheet.nonStriker;
    final bowler = sheet.currentBowler;
    final parts = <String>[];
    if (striker != null) {
      parts.add('${striker.name} ${striker.runs}*');
    }
    if (nonStriker != null) {
      parts.add('${nonStriker.name} ${nonStriker.runs}*');
    }
    if (bowler != null) {
      parts.add('${bowler.name} ${bowler.wickets}-${bowler.runsConceded}');
    }
    if (parts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        parts.join('  •  '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }

  // --- tables ---------------------------------------------------------------

  /// One width set for both tables, so a figure lines up with the figure above
  /// it. Batting is `R B 4s 6s SR`, bowling is `O M R W ECON` — same five
  /// slots, same widths, which is what `DESIGN.md` means by "the same width
  /// across tables". The old pair (30/30/26/26/46 vs 32/28/32/28/46) did not.
  static const List<double> _widths = [34, 34, 34, 34, 50];

  Widget _numHead(String v, double w) => SizedBox(
    width: w,
    child: Text(
      v,
      textAlign: TextAlign.right,
      maxLines: 1,
      style: TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 11,
        letterSpacing: 1.2,
        color: context.tokens.onPrimaryFill,
      ),
    ),
  );

  Widget _num(String v, double w, {bool strong = false, bool muted = false}) =>
      SizedBox(
        width: w,
        child: Text(
          v,
          textAlign: TextAlign.right,
          maxLines: 1,
          style: TextStyle(
            fontWeight: strong ? FontWeight.w900 : FontWeight.w700,
            fontSize: 14,
            color: muted ? context.tokens.mutedInk : null,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );

  Widget _hairline() => Container(height: 1, color: context.tokens.borderRow);

  /// The one header band per table: a solid `primaryFill` slab whose numeric
  /// labels sit exactly over their columns.
  Widget _tableHead(String title, List<String> labels) => Container(
    color: context.tokens.primaryFill,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 11,
              letterSpacing: 1.2,
              color: context.tokens.onPrimaryFill,
            ),
          ),
        ),
        for (var i = 0; i < labels.length; i++) _numHead(labels[i], _widths[i]),
      ],
    ),
  );

  Widget _rowInset(Widget child, {double vertical = 7}) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 14, vertical: vertical),
    child: child,
  );

  Widget _battingTable(MatchStore store, InningsSheet sheet, Innings inn) {
    // Only the batters who actually walked out. A squad member who never
    // batted used to take a full dimmed row here — eight of them on a side
    // that had lost three wickets — and they are one line below the total now.
    final bat = sheet.battingCards;
    // "on strike" and "at the other end" describe a crease that only exists
    // while the innings is being scored. On a closed innings — the archive, the
    // innings break, the result page — the striker id is still set, so without
    // this the finished card would claim someone was still facing.
    final live = !inn.completed;
    if (bat.isEmpty) {
      return _rowInset(
        Text(
          'No batter has faced a ball yet.',
          style: TextStyle(fontSize: 12, color: context.tokens.mutedInk),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tableHead('Batter', const ['R', 'B', '4s', '6s', 'SR']),
        for (final c in bat) ...[
          _rowInset(
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        live && c.playerId == sheet.strikerId
                            ? '${c.name} *'
                            : c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        _dismissalLine(sheet, c, live: live),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.tokens.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                _num('${c.runs}', _widths[0], strong: true),
                _num('${c.balls}', _widths[1]),
                _num('${c.fours}', _widths[2]),
                _num('${c.sixes}', _widths[3]),
                _num(
                  c.strikeRate == null ? '—' : c.strikeRate!.toStringAsFixed(1),
                  _widths[4],
                ),
              ],
            ),
          ),
          _hairline(),
        ],
      ],
    );
  }

  String _dismissalLine(
    InningsSheet sheet,
    BattingCard c, {
    bool live = false,
  }) {
    if (live && c.playerId == sheet.strikerId) return 'on strike';
    if (live && c.playerId == sheet.nonStrikerId) return 'at the other end';
    if (c.isNotOut) return 'not out';
    return c.dismissal?.text(
          fielder: c.dismissedByName,
          bowler: c.bowlerName,
        ) ??
        'out';
  }

  Widget _extrasRow(Innings inn) {
    final bits = <String>[
      if (inn.byes > 0) '${inn.byes}b',
      if (inn.legByes > 0) '${inn.legByes}lb',
      if (inn.wides > 0) '${inn.wides}w',
      if (inn.noBalls > 0) '${inn.noBalls}nb',
    ];
    return _rowInset(
      Row(
        children: [
          const Text(
            'Extras',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(width: 12),
          // One flexible right-hand run instead of a Spacer plus three fixed
          // children: the breakdown ellipsizes on a 320dp phone rather than
          // pushing the figure off the row.
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${inn.extrasTotal}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  if (bits.isNotEmpty)
                    TextSpan(
                      text: '   (${bits.join(', ')})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.tokens.mutedInk,
                      ),
                    ),
                ],
              ),
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
      vertical: 8,
    );
  }

  /// The innings total, where the eye goes looking for it: under the extras,
  /// heavier than every row above it.
  Widget _totalRow(Innings inn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _hairline(),
        _rowInset(
          Row(
            children: [
              const Text(
                'Total',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${inn.runs}/${inn.wickets}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                      TextSpan(
                        text:
                            '   (${CricketMath.ballsToOvers(inn.legalDeliveries)})',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.tokens.mutedInk,
                        ),
                      ),
                      TextSpan(
                        text:
                            '   ·   CRR ${CricketMath.calcCRR(inn.runs, inn.legalDeliveries)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: context.tokens.mutedInk,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          vertical: 9,
        ),
        _hairline(),
      ],
    );
  }

  /// Everyone in the XI who has not batted, named once. Full-squad listing
  /// lives here instead of in eight dimmed rows.
  Widget _yetToBat(MatchStore store, InningsSheet sheet) {
    final m = store.match!;
    final squad = sheet.battingTeam == m.config.teamA
        ? m.config.squadA
        : m.config.squadB;
    final played = sheet.battingCards.map((c) => c.playerId).toSet();
    final names = squad
        .where((id) => !played.contains(id))
        .map((id) => sheet.nameOf(id))
        .toList();
    if (names.isEmpty) return const SizedBox.shrink();
    // No line cap: this is the last thing above the bowling table, and a
    // 10-name XI on a 320dp phone is four short lines. Clipping names to keep
    // the block tidy would hide exactly the information the line exists for.
    return _rowInset(
      Text.rich(
        TextSpan(
          children: [
            const TextSpan(
              text: 'Yet to bat: ',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
            TextSpan(
              text: names.join(', '),
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 12,
                color: context.tokens.mutedInk,
              ),
            ),
          ],
        ),
      ),
      vertical: 8,
    );
  }

  Widget _bowlingTable(MatchStore store, InningsSheet sheet) {
    final bowl = sheet.bowlingCards;
    if (bowl.isEmpty) {
      return _rowInset(
        Text(
          'No bowling yet.',
          style: TextStyle(fontSize: 12, color: context.tokens.mutedInk),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tableHead('Bowler', const ['O', 'M', 'R', 'W', 'ECON']),
        for (final c in bowl) ...[
          _rowInset(
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      if (c.penaltyRuns > 0)
                        Text(
                          'incl ${c.penaltyRuns} penalty',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.tokens.mutedInk,
                          ),
                        ),
                    ],
                  ),
                ),
                _num(c.oversDisplay, _widths[0]),
                _num('${c.maidens}', _widths[1]),
                _num('${c.runsConceded}', _widths[2]),
                _num('${c.wickets}', _widths[3], strong: true),
                _num(
                  c.economy == null ? '—' : c.economy!.toStringAsFixed(2),
                  _widths[4],
                ),
              ],
            ),
          ),
          _hairline(),
        ],
      ],
    );
  }

  /// The fall of wickets as one wrapped line, `11-1 · 37-2 · …`.
  ///
  /// Derived from the balls, so an archive written before this existed still
  /// gets it. A dismissal that is not a ball — a retired-out that fell a team
  /// wicket — leaves the ball count short of the card count, and then the
  /// block is dropped: a fall of wickets that skips a wicket is worse than no
  /// fall of wickets.
  Widget _fallOfWickets(Innings inn, InningsSheet sheet) {
    final fow = inn.fallsOfWicket;
    if (fow.isEmpty || fow.length != sheet.fallOfWickets.length) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              'FALL OF WICKETS',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 10,
                letterSpacing: 1.4,
                color: context.tokens.mutedInk,
              ),
            ),
          ),
          const SizedBox(height: 6),
          _rowInset(
            Text(
              fow.map((f) => '${f.runs}-${f.wickets}').join('   ·   '),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: context.tokens.mutedInk,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            vertical: 0,
          ),
        ],
      ),
    );
  }

  // --- summary tab ----------------------------------------------------------

  Widget _summaryTab(MatchStore store) {
    // No horizontal inset here: the host pads the page, and the tables above
    // sit on the same line, so the two tabs start at the same edge.
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
      child: TopPerformersView(store: store),
    );
  }

  // --- balls sheet ----------------------------------------------------------

  /// Over-by-over, with the bowler who bowled each over.
  ///
  /// It was inline in the archive before, and the coloured ball badges made
  /// the page look like a toy. It is one link away now.
  void _showBalls(MatchStore store, Innings inn, InningsSheet? sheet) {
    showAppSheet(
      context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'BALLS • ${inn.battingTeam}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              for (final o in inn.overs)
                if (o.balls.isNotEmpty) ...[
                  Row(
                    children: [
                      Text(
                        'OVER ${o.overNumber.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _bowlerOfOver(o, sheet),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        '${o.balls.fold<int>(0, (s, b) => s + b.totalRuns)} runs'
                        ' • ${o.balls.where((b) => b.isWicket).length} wkt',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final b in o.balls) BallBadge(b)],
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ),
    );
  }

  /// Who bowled the over: the first ball's bowler wins.
  String _bowlerOfOver(Over o, InningsSheet? sheet) {
    for (final b in o.balls) {
      final id = b.bowlerId;
      if (id != null && id.isNotEmpty) {
        return sheet?.nameOf(id) ?? '—';
      }
    }
    return '—';
  }
}
