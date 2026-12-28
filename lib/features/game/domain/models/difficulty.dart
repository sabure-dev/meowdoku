/// Logical difficulty tier for a Meowdoku puzzle.
enum Difficulty {
  easy,
  medium,
  hard,
  expert;

  String toJson() => name;

  static Difficulty fromJson(String value) {
    return Difficulty.values.firstWhere(
      (d) => d.name == value,
      orElse: () => Difficulty.medium,
    );
  }

  String get labelRu => switch (this) {
    Difficulty.easy => 'Лёгкий',
    Difficulty.medium => 'Средний',
    Difficulty.hard => 'Сложный',
    Difficulty.expert => 'Эксперт',
  };
}
