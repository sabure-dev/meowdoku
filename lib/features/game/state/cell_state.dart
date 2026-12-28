/// Immutable state of a single cell on the active game board.
///
/// Manual crosses and auto-crosses (from placed pets) are stored separately so
/// removing a pet or pressing Undo never wipes out a player's own X marks.
class CellState {
  const CellState({
    this.hasPet = false,
    this.manualCross = false,
    this.wrongCross = false,
    this.noteDot = false,
    this.autoCrossCount = 0,
  });

  final bool hasPet;
  final bool manualCross;

  /// True when a player tried placing a pet here incorrectly; renders a red X.
  final bool wrongCross;

  /// Optional lightweight draft dot for hypothesis testing on large boards.
  final bool noteDot;

  final int autoCrossCount;

  bool get hasAutoCross => autoCrossCount > 0;

  bool get showsCross =>
      !hasPet && (manualCross || wrongCross || autoCrossCount > 0);

  bool get showsNote => !hasPet && !showsCross && noteDot;

  bool get isEmpty =>
      !hasPet &&
      !manualCross &&
      !wrongCross &&
      !noteDot &&
      autoCrossCount == 0;

  CellState copyWith({
    bool? hasPet,
    bool? manualCross,
    bool? wrongCross,
    bool? noteDot,
    int? autoCrossCount,
  }) {
    return CellState(
      hasPet: hasPet ?? this.hasPet,
      manualCross: manualCross ?? this.manualCross,
      wrongCross: wrongCross ?? this.wrongCross,
      noteDot: noteDot ?? this.noteDot,
      autoCrossCount: autoCrossCount ?? this.autoCrossCount,
    );
  }
}
