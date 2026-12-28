import '../domain/domain.dart';

/// Serializable snapshot of an in-progress level so players never lose work
/// when returning to the menu or reloading the page.
class SavedLevelSession {
  const SavedLevelSession({
    required this.levelId,
    required this.pets,
    required this.manualCrosses,
    required this.wrongCrosses,
    required this.lives,
    required this.score,
    required this.mistakes,
    required this.streak,
    this.elapsedSeconds = 0,
  });

  factory SavedLevelSession.fromJson(Map<String, Object?> json) {
    List<CellCoord> decodeCoords(String key) {
      final raw = json[key] as List<Object?>? ?? const <Object?>[];
      return raw
          .map((e) => CellCoord.fromJson(e! as Map<String, Object?>))
          .toList(growable: false);
    }

    return SavedLevelSession(
      levelId: json['levelId']! as int,
      pets: decodeCoords('pets'),
      manualCrosses: decodeCoords('manualCrosses'),
      wrongCrosses: decodeCoords('wrongCrosses'),
      lives: json['lives']! as int,
      score: json['score']! as int,
      mistakes: json['mistakes']! as int,
      streak: json['streak']! as int,
      elapsedSeconds: json['elapsedSeconds'] as int? ?? 0,
    );
  }

  final int levelId;
  final List<CellCoord> pets;
  final List<CellCoord> manualCrosses;
  final List<CellCoord> wrongCrosses;
  final int lives;
  final int score;
  final int mistakes;
  final int streak;
  final int elapsedSeconds;

  bool get hasAnyMarks =>
      pets.isNotEmpty || manualCrosses.isNotEmpty || wrongCrosses.isNotEmpty;

  Map<String, Object?> toJson() => <String, Object?>{
    'levelId': levelId,
    'pets': pets.map((c) => c.toJson()).toList(growable: false),
    'manualCrosses': manualCrosses
        .map((c) => c.toJson())
        .toList(growable: false),
    'wrongCrosses': wrongCrosses.map((c) => c.toJson()).toList(growable: false),
    'lives': lives,
    'score': score,
    'mistakes': mistakes,
    'streak': streak,
    'elapsedSeconds': elapsedSeconds,
  };
}
