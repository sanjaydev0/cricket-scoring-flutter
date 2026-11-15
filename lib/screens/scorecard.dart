import 'package:flutter/material.dart';

import '../store.dart';
import 'match_detail.dart';
import 'widgets.dart';

/// The live innings scorecard.
///
/// Reachable from the players sheet and the overs history. It shows ONE
/// innings at a time — the team pills at the top switch between them — plus a
/// SUMMARY tab with the top performers of the match.
class ScorecardScreen extends StatelessWidget {
  final MatchStore store;
  final int inningsNo;
  const ScorecardScreen({
    required this.store,
    required this.inningsNo,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const RectAppBar(title: 'Scorecard'),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 640,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
            // Flat: the card is the page here. It used to sit in a RectCard
            // inside its own 12dp padding, which is a card inside a card and
            // an extra 24dp of dead width on a 412dp phone.
            child: MatchDetail(
              store: store,
              initialInnings: inningsNo,
              showBallsLink: true,
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the live scorecard as its own screen.
void showScorecard(BuildContext context, MatchStore store, {int? inningsNo}) {
  final no = inningsNo ?? store.match?.currentInnings ?? 1;
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ScorecardScreen(store: store, inningsNo: no),
    ),
  );
}
