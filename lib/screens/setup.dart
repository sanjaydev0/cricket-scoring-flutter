import 'package:flutter/material.dart';

import '../domain/players.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import 'club.dart';
import 'widgets.dart';

/// Match setup, split into two workspaces.
///
/// One long column put the squad picker below three cards: picking an XI meant
/// scrolling past everything, with both squads stacked and one open at a time.
/// Tab 1 is the shape of the match, tab 2 is the people. With tracking off
/// there is no second tab and the footer starts the match — the fast path this
/// screen exists for.
class SetupScreen extends StatefulWidget {
  final MatchStore store;
  const SetupScreen(this.store, {super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late TextEditingController a, b;
  late MatchConfig cfg;
  bool _triedSubmit = false;
  bool _track = false;
  int _tab = 0;

  /// Which squad tab 2 is picking for.
  String _active = 'TEAM A';

  final Set<String> _squadA = {};
  final Set<String> _squadB = {};
  String _qa = '';
  String _qb = '';
  final Map<String, TextEditingController> _searchCtrls = {};

  /// The last squad edit, named on the recovery strip, plus the exact squad
  /// shape before it so UNDO is a restore rather than an inverse guess.
  ({String id, String kind, String team})? _last;
  Set<String>? _undoA;
  Set<String>? _undoB;

  MatchStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    final d = store.draft;
    cfg = MatchConfig(
      teamA: d.teamA,
      teamB: d.teamB,
      // A rematch keeps who batted: omitting this silently reset every rematch
      // to BLUE, so the second game always opened the wrong way round.
      battingFirst: d.battingFirst,
      totalOvers: d.totalOvers,
      playersPerSide: d.playersPerSide,
      commonPlayers: d.commonPlayers,
      rules: Rules(
        widePenalty: d.rules.widePenalty,
        noBallPenalty: d.rules.noBallPenalty,
        lastManStanding: d.rules.lastManStanding,
        freeHit: d.rules.freeHit,
      ),
    );
    a = TextEditingController(text: cfg.teamA);
    b = TextEditingController(text: cfg.teamB);
    // Rematch: carry the previous squads (and tracking) into setup so the same
    // XI is preselected and editable, exactly like a fresh setup. One-shot —
    // a plain NEW MATCH still starts with empty squads.
    if (store.presetSquads) {
      store.presetSquads = false;
      _track = d.trackPlayers;
      _squadA.addAll(d.squadA);
      _squadB.addAll(d.squadB);
    }
  }

  @override
  void dispose() {
    a.dispose();
    b.dispose();
    for (final c in _searchCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  // --- derived -------------------------------------------------------------

  String get _teamAName => cfg.teamA.trim().isEmpty ? 'BLUE' : cfg.teamA.trim();
  String get _teamBName => cfg.teamB.trim().isEmpty ? 'RED' : cfg.teamB.trim();
  bool get _activeIsA => _active == 'TEAM A';
  Set<String> get _activeSel => _activeIsA ? _squadA : _squadB;
  Set<String> get _otherSel => _activeIsA ? _squadB : _squadA;
  String get _query => _activeIsA ? _qa : _qb;

  /// Most innings played first, then name.
  ///
  /// The hierarchy is the point: the players you actually field lead the list,
  /// and it never re-sorts under a thumb because selection is not a sort key.
  List<Player> _sorted(Iterable<Player> players) {
    final list = players.toList();
    final freq = store.playerAppearances;
    list.sort((x, y) {
      final byFreq = (freq[y.id] ?? 0).compareTo(freq[x.id] ?? 0);
      if (byFreq != 0) return byFreq;
      return x.name.toLowerCase().compareTo(y.name.toLowerCase());
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final sp = context.spacing;
    final picked = _squadA.length + _squadB.length;
    final cap = cfg.playersPerSide * 2;
    return Scaffold(
      appBar: RectAppBar(
        title: 'Match setup',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SizedBox(
              height: 48,
              child: Center(
                widthFactor: 1,
                child: RuleChip(
                  compact: true,
                  fillWidth: false,
                  label: 'Track stats',
                  value: _track ? 'ON' : 'OFF',
                  active: _track,
                  onTap: () => setState(() {
                    _track = !_track;
                    // Tracking off has no squads to pick: land on tab 1.
                    if (!_track) _tab = 0;
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _footer(context),
      body: SafeArea(
        child: ResponsiveCenter(
          child: Column(
            children: [
              if (_track)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: sp.md),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: t.borderRow)),
                  ),
                  child: UnderlineTabs(
                    labels: ['1. FORMAT & RULES', '2. SQUADS ($picked/$cap)'],
                    selected: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                ),
              Expanded(
                child: _tab == 0 ? _formatTab(context) : _squadTab(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- footer --------------------------------------------------------------

  Widget _footer(BuildContext context) {
    final t = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.surfaceOutline, width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SizedBox(
                width: double.infinity,
                height: 60,
                child: _track && _tab == 0 ? _nextBtn() : _startBtn(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _nextBtn() {
    final cap = cfg.playersPerSide;
    return RectBtn(
      onTap: _next,
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'NEXT: PICK SQUADS',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, letterSpacing: 0.6),
            ),
          ),
          Text(
            '${_squadA.length}/$cap • ${_squadB.length}/$cap',
            maxLines: 1,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _startBtn() => RectBtn(
    onTap: _start,
    child: const Text(
      'START SCORING',
      style: TextStyle(fontSize: 15, letterSpacing: 0.8),
    ),
  );

  void _next() {
    setState(() => _triedSubmit = true);
    if (a.text.trim().isEmpty || b.text.trim().isEmpty) return;
    setState(() => _tab = 1);
  }

  void _start() {
    setState(() => _triedSubmit = true);
    if (a.text.trim().isEmpty || b.text.trim().isEmpty) {
      // The Required error lives on tab 1: go where it can be seen.
      if (_tab != 0) setState(() => _tab = 0);
      return;
    }
    if (_track && (_squadA.length < 2 || _squadB.length < 2)) {
      if (_tab != 1) setState(() => _tab = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pick at least 2 players per side (or turn tracking off).',
          ),
        ),
      );
      return;
    }
    cfg.trackPlayers = _track;
    cfg.squadA = _squadA.toList();
    cfg.squadB = _squadB.toList();
    store.draft = cfg;
    store.startMatch(cfg);
    Navigator.pushReplacementNamed(context, '/scoring');
  }

  // --- tab 1: format & rules ----------------------------------------------

  Widget _formatTab(BuildContext context) {
    final sp = context.spacing;
    return ListView(
      padding: EdgeInsets.all(sp.md),
      children: [
        _teamsCard(context),
        SizedBox(height: sp.sm + sp.xs),
        _formatCard(context),
        SizedBox(height: sp.sm + sp.xs),
        _rulesCard(context),
      ],
    );
  }

  Widget _teamsCard(BuildContext context) {
    return RectCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionBand('Teams & batting first'),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, box) {
                    final fa = _teamField(context, 'A');
                    final fb = _teamField(context, 'B');
                    // Two fields at 360dp, one above the other below it: a
                    // 160dp field cannot show a name and its dot.
                    if (box.maxWidth < 360) {
                      return Column(
                        children: [fa, const SizedBox(height: 12), fb],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: fa),
                        const SizedBox(width: 12),
                        Expanded(child: fb),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                const FieldLabel('Batting first'),
                Row(
                  children: [
                    Expanded(child: _battingSlab(context, 'A')),
                    const SizedBox(width: 8),
                    Expanded(child: _battingSlab(context, 'B')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _teamField(BuildContext context, String side) {
    final isA = side == 'A';
    final ctrl = isA ? a : b;
    return Row(
      children: [
        TeamDot(isA ? MatchStore.teamAColor : MatchStore.teamBColor),
        const SizedBox(width: 8),
        Expanded(
          child: RectField(
            label: isA ? 'Team A' : 'Team B',
            controller: ctrl,
            textCapitalization: TextCapitalization.characters,
            errorText: _triedSubmit && ctrl.text.trim().isEmpty
                ? 'Required'
                : null,
            onChanged: (v) => setState(() {
              final up = v.toUpperCase();
              if (isA) {
                cfg.teamA = up;
              } else {
                cfg.teamB = up;
              }
            }),
          ),
        ),
      ],
    );
  }

  Widget _battingSlab(BuildContext context, String side) {
    final t = context.tokens;
    final sp = context.spacing;
    final isA = side == 'A';
    final active = cfg.battingFirst == side;
    final color = isA ? MatchStore.teamAColor : MatchStore.teamBColor;
    final name = (isA ? _teamAName : _teamBName).toUpperCase();
    return Semantics(
      button: true,
      selected: active,
      label: '$name ${active ? 'batting first' : 'bowling first'}',
      child: InkWell(
        onTap: () => setState(() => cfg.battingFirst = side),
        borderRadius: BorderRadius.circular(sp.radiusSm),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: active ? t.primaryFill : t.surface,
            border: Border.all(
              color: active ? t.primaryFill : t.surfaceOutline,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(sp.radiusSm),
          ),
          child: Row(
            children: [
              TeamDot(active ? t.onPrimaryFill.toARGB32() : color, size: 10),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: active ? t.onPrimaryFill : t.onSurface,
                  ),
                ),
              ),
              Text(
                active ? 'BAT 1ST' : 'BOWL 1ST',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: active ? t.onPrimaryFill : t.mutedInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formatCard(BuildContext context) {
    return RectCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionBand('Match format', trailing: cfg.sidesLabel),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: BentoStepper(
                    label: 'Overs',
                    value: cfg.totalOvers,
                    min: 1,
                    max: 50,
                    onChanged: (v) => setState(() => cfg.totalOvers = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: BentoStepper(
                    label: 'Players / side',
                    value: cfg.playersPerSide,
                    min: 2,
                    max: 15,
                    onChanged: (v) => setState(() => cfg.playersPerSide = v),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rulesCard(BuildContext context) {
    final r = cfg.rules;
    return RectCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionBand('Gully rules'),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                RuleChipRow([
                  RuleChip(
                    label: 'Wide penalty',
                    hint: r.widePenalty > 0
                        ? '+1 run · re-bowl'
                        : '0 runs · re-bowl',
                    value: '+${r.widePenalty}',
                    active: r.widePenalty > 0,
                    // Binary by law: a wide is either a penalty run or it is
                    // not. The old 0→1→2 cycle invented a +2 the game does not
                    // have and cost two taps to undo.
                    onTap: () => setState(
                      () => r.widePenalty = r.widePenalty > 0 ? 0 : 1,
                    ),
                  ),
                  RuleChip(
                    label: 'No-ball penalty',
                    hint: r.noBallPenalty > 0
                        ? '+1 run · free hit'
                        : '0 runs · free hit',
                    value: '+${r.noBallPenalty}',
                    active: r.noBallPenalty > 0,
                    onTap: () => setState(
                      () => r.noBallPenalty = r.noBallPenalty > 0 ? 0 : 1,
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                RuleChipRow([
                  RuleChip(
                    label: 'Free hit',
                    hint: 'No-ball cannot be caught out',
                    value: r.freeHit ? 'ON' : 'OFF',
                    active: r.freeHit,
                    onTap: () => setState(() => r.freeHit = !r.freeHit),
                  ),
                  RuleChip(
                    label: 'Last man',
                    hint: 'One batter bats on alone',
                    value: r.lastManStanding ? 'ON' : 'OFF',
                    active: r.lastManStanding,
                    onTap: () =>
                        setState(() => r.lastManStanding = !r.lastManStanding),
                  ),
                ]),
                const SizedBox(height: 8),
                RuleChipRow([
                  RuleChip(
                    label: 'Adv extras',
                    // A phone setting, not a match rule: it survives into the
                    // next match while its neighbours reset.
                    tag: 'phone',
                    hint: 'Bye / leg-bye on the EXTRAS key',
                    value: store.advancedExtras ? 'ON' : 'OFF',
                    active: store.advancedExtras,
                    onTap: () => setState(
                      () => store.setAdvancedExtras(!store.advancedExtras),
                    ),
                  ),
                  RuleChip(
                    label: 'Double-side',
                    hint: 'One player turns out for both',
                    value: cfg.commonPlayers > 0 ? '+1' : 'NONE',
                    active: cfg.commonPlayers > 0,
                    onTap: () => _setCommon(cfg.commonPlayers > 0 ? 0 : 1),
                  ),
                ]),
                if (_track && cfg.commonPlayers > 0) ...[
                  const SizedBox(height: 10),
                  _commonPlayerRow(context),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Double-side keeps its exact side effect: +1 buys a slot, NONE gives it
  /// back and drops the shared pick from both squads.
  void _setCommon(int next) {
    setState(() {
      if (next == 1 && cfg.commonPlayers == 0) {
        if (cfg.playersPerSide < 15) cfg.playersPerSide += 1;
      } else if (next == 0 && cfg.commonPlayers == 1) {
        if (cfg.playersPerSide > 2) cfg.playersPerSide -= 1;
        final shared = _squadA.where((id) => _squadB.contains(id)).toList();
        for (final id in shared) {
          _squadA.remove(id);
          _squadB.remove(id);
        }
      }
      cfg.commonPlayers = next;
    });
  }

  List<Player> _eligibleCommon() => store.clubRoster
      .where(
        (p) => p.active && !_squadA.contains(p.id) && !_squadB.contains(p.id),
      )
      .toList();

  Widget _commonPlayerRow(BuildContext context) {
    final t = context.tokens;
    final sp = context.spacing;
    final commonIds = _squadA.where((id) => _squadB.contains(id)).toList();
    final cap = cfg.playersPerSide;
    final full = _squadA.length >= cap || _squadB.length >= cap;
    final eligible = _eligibleCommon();
    final String value;
    if (commonIds.isNotEmpty) {
      value = commonIds.map(store.playerName).join(', ');
    } else if (full) {
      value = 'XI full — raise players/side';
    } else if (eligible.isEmpty) {
      value = 'No eligible players';
    } else {
      value = 'Pick one';
    }
    return Semantics(
      button: true,
      label: 'Common player: $value',
      child: InkWell(
        onTap: () {
          if (commonIds.isNotEmpty) {
            setState(() {
              for (final id in commonIds) {
                _squadA.remove(id);
                _squadB.remove(id);
              }
            });
            return;
          }
          if (full || eligible.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  full
                      ? 'XI full at $cap — remove a player, or raise players per side.'
                      : 'No eligible players — add to a squad first.',
                ),
              ),
            );
            return;
          }
          _pickCommon();
        },
        borderRadius: BorderRadius.circular(sp.radiusSm),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: t.surfaceTint,
            border: Border.all(color: t.borderRow),
            borderRadius: BorderRadius.circular(sp.radiusSm),
          ),
          child: Row(
            children: [
              Text(
                'COMMON PLAYER',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: t.ink70,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: t.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                commonIds.isNotEmpty ? Icons.close : Icons.expand_more,
                size: 18,
                color: t.mutedInk,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCommon() async {
    final eligible = _eligibleCommon();
    String? picked;
    await showAppSheet(
      context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader(
              title: 'Common player',
              caption: 'Plays for both sides',
              onClose: () => Navigator.pop(ctx),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final p in eligible)
                    PlayerRow(
                      name: p.name,
                      onTap: () {
                        picked = p.id;
                        Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    final id = picked;
    if (id == null || !mounted) return;
    setState(() {
      _squadA.add(id);
      _squadB.add(id);
    });
  }

  // --- tab 2: squads -------------------------------------------------------

  Widget _squadTab(BuildContext context) {
    final sp = context.spacing;
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(sp.md, 12, sp.md, 0),
          child: Row(
            children: [
              Expanded(child: _teamSlab(context, 'TEAM A')),
              const SizedBox(width: 8),
              Expanded(child: _teamSlab(context, 'TEAM B')),
            ],
          ),
        ),
        Expanded(child: _draftView(context)),
      ],
    );
  }

  void _setQuery(String v) => setState(() {
    if (_activeIsA) {
      _qa = v;
    } else {
      _qb = v;
    }
  });

  Widget _teamSlab(BuildContext context, String side) {
    final t = context.tokens;
    final sp = context.spacing;
    final isA = side == 'TEAM A';
    final active = _active == side;
    final color = isA ? MatchStore.teamAColor : MatchStore.teamBColor;
    final sel = isA ? _squadA : _squadB;
    final name = (isA ? _teamAName : _teamBName).toUpperCase();
    final cap = cfg.playersPerSide;
    final full = sel.length >= cap;
    final ink = active ? Colors.white : t.onSurface;
    final quiet = active ? Colors.white : t.mutedInk;
    return Semantics(
      button: true,
      selected: active,
      label: '$name ${sel.length} of $cap picked',
      child: InkWell(
        key: Key(isA ? 'squad-slab-A' : 'squad-slab-B'),
        onTap: () => setState(() => _active = side),
        borderRadius: BorderRadius.circular(sp.radiusSm),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: active ? Color(color) : t.surface,
            border: Border.all(color: Color(color), width: 1.5),
            borderRadius: BorderRadius.circular(sp.radiusSm),
          ),
          child: Row(
            children: [
              TeamDot(active ? t.onPrimaryFill.toARGB32() : color, size: 10),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                        color: ink,
                      ),
                    ),
                    Text(
                      full ? 'FULL' : '${sel.length} / $cap',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: quiet,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _addButton(BuildContext context) {
    final color = _activeIsA ? MatchStore.teamAColor : MatchStore.teamBColor;
    return Tooltip(
      message: 'Add player',
      child: InkWell(
        onTap: () => _addPlayer(),
        borderRadius: BorderRadius.circular(context.spacing.radiusSm),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Color(color),
            borderRadius: BorderRadius.circular(context.spacing.radiusSm),
          ),
          child: const Icon(Icons.person_add, size: 22, color: Colors.white),
        ),
      ),
    );
  }

  Future<void> _addPlayer() async {
    final sel = _activeSel;
    final other = _otherSel;
    final cap = cfg.playersPerSide;
    final team = _activeIsA ? _teamAName : _teamBName;
    if (sel.length >= cap) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'XI full at $cap — remove a player, or raise players per side.',
          ),
        ),
      );
      return;
    }
    final p = await showAddPlayerSheet(
      context,
      store,
      title: 'ADD TO ${team.toUpperCase()}',
    );
    if (p == null || !mounted) return;
    if (sel.length >= cap) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'XI full at $cap — remove a player, or raise players per side.',
          ),
        ),
      );
      return;
    }
    if (other.contains(p.id) && cfg.commonPlayers == 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Already in the other XI.')));
      return;
    }
    if (other.contains(p.id) && cfg.commonPlayers > 0) {
      final overlap = sel.where((id) => other.contains(id)).length;
      if (overlap >= cfg.commonPlayers) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Only ${cfg.commonPlayers} common player allowed.'),
          ),
        );
        return;
      }
    }
    setState(() => sel.add(p.id));
  }

  /// The draft workspace: both squads at the top, then the pool to draft from.
  ///
  /// The squad board is the tracking view — "did I put Shiva on the right
  /// team?" is answered by reading two blocks of names, not by switching a tab
  /// and remembering what the other side held. Every name in it carries its own
  /// escape hatch: ⇄ moves him across, ✕ drops him back to the bench, and the
  /// strip under the board can undo either one.
  Widget _draftView(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _squadBoard(context)),
        if (_last != null) SliverToBoxAdapter(child: _recoveryStrip(context)),
        SliverToBoxAdapter(child: _poolHeader(context)),
        ..._poolSlivers(context),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }

  // --- squad board ---------------------------------------------------------

  Widget _squadBoard(BuildContext context) {
    final a = _sorted(store.clubRoster.where((p) => _squadA.contains(p.id)));
    final b = _sorted(store.clubRoster.where((p) => _squadB.contains(p.id)));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Column(
        children: [
          _squadBlock(context, 'TEAM A', a),
          const SizedBox(height: 8),
          _squadBlock(context, 'TEAM B', b),
        ],
      ),
    );
  }

  Widget _squadBlock(BuildContext context, String side, List<Player> players) {
    final t = context.tokens;
    final sp = context.spacing;
    final isA = side == 'TEAM A';
    final color = Color(isA ? MatchStore.teamAColor : MatchStore.teamBColor);
    final name = (isA ? _teamAName : _teamBName).toUpperCase();
    final cap = cfg.playersPerSide;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(sp.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: color,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                      color: Colors.white,
                    ),
                  ),
                ),
                Text(
                  '${players.length}/$cap',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (players.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Text(
                'Nobody yet — draft from the list below',
                style: TextStyle(fontSize: 11, color: t.ink70),
              ),
            )
          else
            for (final p in players)
              PlayerRow(
                name: p.name,
                subtitle: _squadA.contains(p.id) && _squadB.contains(p.id)
                    ? 'Both XIs'
                    : null,
                selected: true,
                spine: color,
                onTap: () => _showStats(context, p),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.radio_button_checked,
                      size: 18,
                      color: color,
                    ),
                    if (!(_squadA.contains(p.id) && _squadB.contains(p.id)))
                      _boardKey(
                        icon: Icons.swap_horiz,
                        tooltip: 'Move to ${isA ? _teamBName : _teamAName}',
                        onTap: () => _moveAcrossById(
                          p.id,
                          isA ? 'TEAM A' : 'TEAM B',
                        ),
                      ),
                    _boardKey(
                      icon: Icons.close,
                      tooltip: 'Remove from $name',
                      onTap: () => _bench(p, isA),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _boardKey({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 38,
      height: 44,
      child: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 18,
        tooltip: tooltip,
        icon: Icon(icon, color: context.tokens.onSurface),
        onPressed: onTap,
      ),
    );
  }

  // --- recovery ------------------------------------------------------------

  /// What just happened, with the two ways out of it.
  ///
  /// A mis-tap used to be a hunt through two lists. Now the last draft, swap or
  /// removal stays named on a plate with `MOVE TO <OTHER>` (or `ADD BACK`) and
  /// `UNDO` beside it, so the fix is one tap at the place the mistake happened.
  Widget _recoveryStrip(BuildContext context) {
    final t = context.tokens;
    final last = _last!;
    final name = store.playerName(last.id);
    final line = switch (last.kind) {
      'add' => 'Added $name to ${last.team}',
      'move' => 'Moved $name to ${last.team}',
      _ => 'Removed $name from ${last.team}',
    };
    final otherTeam = last.team == 'TEAM A' ? 'TEAM B' : 'TEAM A';
    final otherName = otherTeam == 'TEAM A' ? _teamAName : _teamBName;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: t.primaryFill,
        borderRadius: BorderRadius.circular(context.spacing.radiusSm),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              line,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.onPrimaryFill,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 6),
          _stripKey(
            last.kind == 'remove'
                ? 'ADD BACK'
                : 'MOVE TO ${teamTag(otherName)}',
            () => last.kind == 'remove'
                ? _addTo(last.team, last.id)
                : _moveAcrossById(last.id, last.team),
          ),
          const SizedBox(width: 6),
          _stripKey('UNDO', _undoSquads),
        ],
      ),
    );
  }

  Widget _stripKey(String label, VoidCallback onTap) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: t.onPrimaryFill, width: 1.5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
                color: t.onPrimaryFill,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- pool ----------------------------------------------------------------

  Widget _poolHeader(BuildContext context) {
    final sp = context.spacing;
    return Padding(
      padding: EdgeInsets.fromLTRB(sp.md, 12, sp.md, 10),
      child: Row(
        children: [
          Expanded(
            child: RectField(
              label: 'Search players',
              controller: _searchCtrls.putIfAbsent(
                _active,
                () => TextEditingController(),
              ),
              prefixIcon: Icons.search,
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchCtrls[_active]?.clear();
                        _setQuery('');
                      },
                    ),
              onChanged: _setQuery,
            ),
          ),
          const SizedBox(width: 8),
          _addButton(context),
        ],
      ),
    );
  }

  List<Widget> _poolSlivers(BuildContext context) {
    final t = context.tokens;
    final cap = cfg.playersPerSide;
    final q = _query.toLowerCase().trim();
    // A player already drafted to EITHER side has left the pool. Cross
    // exclusion is real: nobody plays for two XIs unless double-side is on, and
    // that shared slot is chosen once from the board's ⇄, never by drafting
    // twice.
    final pool = _sorted(
      store.clubRoster.where(
        (p) =>
            p.active &&
            !_squadA.contains(p.id) &&
            !_squadB.contains(p.id) &&
            (q.isEmpty || p.searchKey.contains(q)),
      ),
    );
    final bothFull =
        _squadA.length >= cap && _squadB.length >= cap;
    if (bothFull) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(
              'BOTH XIs FULL · $cap OF $cap — REMOVE A PLAYER TO SWAP',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                color: t.ink70,
              ),
            ),
          ),
        ),
      ];
    }
    if (pool.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: EmptyState(
            compact: true,
            icon: Icons.group_add_outlined,
            title: 'NO PLAYERS LEFT',
            message:
                'Everyone on the roster is already in a squad. Add one with the + above, or build the roster first in CLUB + PLAYERS.',
          ),
        ),
      ];
    }
    return [
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, i) => _poolRow(context, pool[i]),
          childCount: pool.length,
        ),
      ),
    ];
  }

  /// One bench row: tap drafts to the active team, a swipe drafts to a named
  /// one, and the two keys say the same thing without a gesture.
  Widget _poolRow(BuildContext context, Player p) {
    final t = context.tokens;
    final cap = cfg.playersPerSide;
    final aFull = _squadA.length >= cap;
    final bFull = _squadB.length >= cap;
    final shared = _squadA.any(_squadB.contains);

    Widget swipeFace(bool toA) => Container(
      alignment: toA ? Alignment.centerLeft : Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      color: Color(toA ? MatchStore.teamAColor : MatchStore.teamBColor),
      child: Text(
        toA ? '← ${teamTag(_teamAName)}' : '${teamTag(_teamBName)} →',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 12,
          letterSpacing: 0.6,
        ),
      ),
    );

    return Dismissible(
      key: ValueKey('pool-${p.id}'),
      direction: DismissDirection.horizontal,
      // startToEnd is a rightward swipe: the right-hand team.
      background: swipeFace(false),
      secondaryBackground: swipeFace(true),
      confirmDismiss: (dir) async {
        // Never let the list own the result: the pool is rebuilt from the
        // squads, so the row leaves because the player moved, not because a
        // widget was thrown away.
        _addTo(dir == DismissDirection.endToStart ? 'TEAM A' : 'TEAM B', p.id);
        return false;
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: PlayerRow(
          name: p.name,
          onTap: () => _addTo(_active, p.id),
          onLongPress: () => _showStats(context, p),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AssignTeamBtn(
                label: '+${teamTag(_teamAName)}',
                color: const Color(MatchStore.teamAColor),
                enabled: !aFull,
                onTap: () => _addTo('TEAM A', p.id),
              ),
              const SizedBox(width: 4),
              AssignTeamBtn(
                label: '+${teamTag(_teamBName)}',
                color: const Color(MatchStore.teamBColor),
                enabled: !bFull,
                onTap: () => _addTo('TEAM B', p.id),
              ),
              if (cfg.commonPlayers > 0 && !shared) ...[
                const SizedBox(width: 4),
                AssignTeamBtn(
                  label: 'BOTH',
                  color: t.primaryFill,
                  enabled: !aFull && !bFull,
                  onTap: () => _addBoth(p.id),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // --- squad mutations -----------------------------------------------------

  /// Copies both squads so UNDO restores the exact previous shape, whichever
  /// action follows.
  void _snapshot() {
    _undoA = {..._squadA};
    _undoB = {..._squadB};
  }

  void _toast(String msg) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(msg)));

  void _addTo(String team, String id) {
    final cap = cfg.playersPerSide;
    final sel = team == 'TEAM A' ? _squadA : _squadB;
    final other = team == 'TEAM A' ? _squadB : _squadA;
    if (sel.contains(id)) return;
    if (sel.length >= cap) {
      _toast('$team is full at $cap — remove a player, or raise players per side.');
      return;
    }
    if (other.contains(id)) {
      if (cfg.commonPlayers <= 0) {
        _toast('Already in the other XI.');
        return;
      }
      final overlap = _squadA.where(_squadB.contains).length;
      if (overlap >= cfg.commonPlayers) {
        _toast('Only ${cfg.commonPlayers} common player allowed.');
        return;
      }
    }
    _snapshot();
    setState(() {
      sel.add(id);
      _last = (id: id, kind: 'add', team: team);
    });
  }

  void _addBoth(String id) {
    final cap = cfg.playersPerSide;
    if (_squadA.length >= cap || _squadB.length >= cap) {
      _toast('Both XIs must have a free slot for a shared player.');
      return;
    }
    _snapshot();
    setState(() {
      _squadA.add(id);
      _squadB.add(id);
      _last = (id: id, kind: 'add', team: 'both XIs');
    });
  }

  /// Moves a player across. Validated against the destination's cap, so a swap
  /// can never overflow the other XI.
  void _moveAcrossById(String id, String from) {
    final to = from == 'TEAM A' ? 'TEAM B' : 'TEAM A';
    final dest = to == 'TEAM A' ? _squadA : _squadB;
    final cap = cfg.playersPerSide;
    if (dest.length >= cap) {
      _toast('$to is full at $cap — remove a player there first.');
      return;
    }
    _snapshot();
    setState(() {
      _squadA.remove(id);
      _squadB.remove(id);
      dest.add(id);
      _last = (id: id, kind: 'move', team: to);
    });
  }

  void _bench(Player p, bool fromA) {
    _snapshot();
    setState(() {
      (fromA ? _squadA : _squadB).remove(p.id);
      _last = (id: p.id, kind: 'remove', team: fromA ? 'TEAM A' : 'TEAM B');
    });
  }

  void _undoSquads() {
    final a = _undoA;
    final b = _undoB;
    if (a == null || b == null) return;
    setState(() {
      _squadA
        ..clear()
        ..addAll(a);
      _squadB
        ..clear()
        ..addAll(b);
      _last = null;
      _undoA = null;
      _undoB = null;
    });
  }

  // --- stats sheet ---------------------------------------------------------

  Future<void> _showStats(BuildContext context, Player p) {
    final stats = _playerStats(store, p.id);
    return showAppSheet(
      context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader(
              title: p.name,
              caption:
                  '${_roleName(p.role)} • ${battingStyleLabel(p.battingStyle)} • ${bowlingStyleLabel(p.bowlingStyle)}',
              onClose: () => Navigator.pop(ctx),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                children: [
                  _statLine(
                    context,
                    'MATCHES',
                    '${store.playerAppearances[p.id] ?? 0}',
                  ),
                  _statLine(context, 'BATTING', stats.$1 ?? '—'),
                  _statLine(context, 'BOWLING', stats.$2 ?? '—'),
                  _statLine(context, 'ROLE', _roleName(p.role)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statLine(BuildContext context, String label, String value) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
                color: t.ink70,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: t.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  /// Career form for the squad picker: strike rate once they have faced a
  /// ball, economy once they have bowled. No match count — the umpire picks on
  /// how they play, not how often they turned up.
  (String?, String?) _playerStats(MatchStore store, String id) {
    final bat = store.careerBatting(id);
    final bowl = store.careerBowling(id);
    final sr = bat.strikeRate;
    final eco = bowl.economy;
    return (
      sr == null ? null : '${sr.toStringAsFixed(1)} SR',
      eco == null ? null : '${eco.toStringAsFixed(2)} ECO',
    );
  }

  String _roleName(PlayerRole r) => switch (r) {
    PlayerRole.batter => 'Batter',
    PlayerRole.bowler => 'Bowler',
    PlayerRole.allRounder => 'All-rounder',
    PlayerRole.keeper => 'Keeper',
  };
}
