import 'package:flutter_test/flutter_test.dart';
import 'package:cricket_scoring/models.dart';

/// The fall of wickets is derived from the balls, so it has to survive the
/// awkward deliveries: a wide costs no ball, and a run-out brings its runs.
void main() {
  test('records runs and legal balls at each wicket ball', () {
    final inn = Innings(battingTeam: 'BLUE', bowlingTeam: 'RED');
    inn.overs.add(
      Over(overNumber: 1)
        ..balls.addAll([
          Ball(runs: 4, isLegal: true),
          Ball(runs: 0, isLegal: true, isWicket: true, wicketType: 'bowled'),
          Ball(runs: 0, isLegal: false, extra: 'WD', extraRuns: 1),
          Ball(runs: 2, isLegal: true, isWicket: true, wicketType: 'runOut'),
        ]),
    );

    final fow = inn.fallsOfWicket;
    expect(fow.length, 2);
    expect([fow[0].runs, fow[0].wickets, fow[0].legalBalls], [4, 1, 2]);
    // The wide advanced no ball; the run-out's two completed runs are in the
    // score it fell at, because they arrived on that same delivery.
    expect([fow[1].runs, fow[1].wickets, fow[1].legalBalls], [7, 2, 3]);
  });

  test('no wickets means no entries', () {
    final inn = Innings(battingTeam: 'BLUE', bowlingTeam: 'RED');
    inn.overs.first.balls.add(Ball(runs: 1, isLegal: true));
    expect(inn.fallsOfWicket, isEmpty);
  });

  test('crosses over boundaries in order', () {
    final inn = Innings(battingTeam: 'BLUE', bowlingTeam: 'RED');
    inn.overs
      ..clear()
      ..addAll([
        Over(overNumber: 1)
          ..balls.addAll([
            Ball(runs: 0, isWicket: true, wicketType: 'lbw'),
            Ball(runs: 6),
          ]),
        Over(overNumber: 2)
          ..balls.addAll([
            Ball(runs: 1),
            Ball(runs: 0, isWicket: true, wicketType: 'bowled'),
          ]),
      ]);
    final fow = inn.fallsOfWicket;
    expect(fow.map((f) => f.runs).toList(), [0, 7]);
    expect(fow.map((f) => f.wickets).toList(), [1, 2]);
  });
}
