import 'dart:math';

/// Outcome of a single 0–6 Hand-Cricket number clash delivery.
class HandCricketClashResult {
  final int batterNumber;
  final int bowlerNumber;
  final bool isWicket;
  final int runs;
  final String outcomeBadge;
  final String commentary;

  const HandCricketClashResult({
    required this.batterNumber,
    required this.bowlerNumber,
    required this.isWicket,
    required this.runs,
    required this.outcomeBadge,
    required this.commentary,
  });
}

/// Core 0–6 Hand-Cricket clash resolver shared across Super Over Duel and Cricket Draft.
///
/// Rule: Both players (or player vs AI) choose an integer from 0 to 6.
/// If both choose the same number, the batter is OUT (0 runs, 1 wicket).
/// Otherwise, the game continues and the batter scores their chosen number (0..6 runs).
class HandCricketClash {
  static const List<int> validNumbers = [0, 1, 2, 3, 4, 5, 6];

  static int pickAiNumber({Random? rng}) {
    final r = rng ?? Random();
    return r.nextInt(7); // 0 to 6 inclusive
  }

  static HandCricketClashResult resolve({
    required int batterNumber,
    required int bowlerNumber,
    required String batterName,
    required String bowlerName,
  }) {
    if (batterNumber < 0 || batterNumber > 6 || bowlerNumber < 0 || bowlerNumber > 6) {
      throw ArgumentError('Numbers must be between 0 and 6 inclusive.');
    }

    if (batterNumber == bowlerNumber) {
      return HandCricketClashResult(
        batterNumber: batterNumber,
        bowlerNumber: bowlerNumber,
        isWicket: true,
        runs: 0,
        outcomeBadge: 'W',
        commentary: 'OUT! Both chose $batterNumber! $bowlerName outsmarts $batterName and claims the wicket!',
      );
    }

    final runs = batterNumber;
    final badge = runs == 0 ? '•' : '$runs';
    final String comm;
    if (runs == 6) {
      comm = 'SIX! $batterName picked 6 vs $bowlerName\'s $bowlerNumber — launched into the stands!';
    } else if (runs == 4) {
      comm = 'FOUR! $batterName picked 4 vs $bowlerName\'s $bowlerNumber — crunched to the boundary!';
    } else if (runs == 0) {
      comm = 'DOT BALL! $batterName defended (0) against $bowlerName\'s $bowlerNumber — safe, game goes on!';
    } else {
      final unit = runs == 1 ? 'run' : 'runs';
      comm = '$batterName picked $runs vs $bowlerName\'s $bowlerNumber — $runs $unit scored!';
    }

    return HandCricketClashResult(
      batterNumber: batterNumber,
      bowlerNumber: bowlerNumber,
      isWicket: false,
      runs: runs,
      outcomeBadge: badge,
      commentary: comm,
    );
  }
}
