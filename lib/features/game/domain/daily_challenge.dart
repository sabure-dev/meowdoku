import 'dart:math';

import 'generator.dart';
import 'models/puzzle.dart';

/// Deterministic daily puzzle generator so every player receives the exact
/// same challenge on a given calendar day.
class DailyChallenge {
  const DailyChallenge._();

  /// Returns YYYY-MM-DD key for [date].
  static String dateKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  /// Board size ramps smoothly across the week (6x6 on Mon/Tue .. 9x9 on Sun).
  static int boardSizeForDate(DateTime date) {
    return switch (date.weekday) {
      DateTime.monday || DateTime.tuesday => 6,
      DateTime.wednesday || DateTime.thursday => 7,
      DateTime.friday || DateTime.saturday => 8,
      _ => 9,
    };
  }

  /// Generates the deterministic verified daily [Puzzle] for [date].
  static Puzzle forDate(DateTime date) {
    final seed = date.year * 10000 + date.month * 100 + date.day;
    final size = boardSizeForDate(date);
    final generator = PuzzleGenerator(random: Random(seed));
    return generator.generate(
      id: seed,
      size: size,
      allowSingleCell: false,
      requireLogical: true,
    );
  }
}
