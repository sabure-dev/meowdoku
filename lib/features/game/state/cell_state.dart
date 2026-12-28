/// Immutable state of a single cell on the active game board.
///
/// Manual crosses and auto-crosses (from placed pets) are stored separately so
/// removing a pet or pressing Undo never wipes out a player's own X marks.
class CellState {
  const CellState({
    this.hasPet = false,
    this.manualCross = false,
    this.wrongCross = false,
    this.autoCrossCount = 0,
  });

  final bool hasPet;
  final bool manualCross;

  /// True when a player tried placing a pet here incorrectly; renders a red X.
  final bool wrongCross;

  final int autoCrossCount;

  bool get hasAutoCross => autoCrossCount > 0;

  bool get showsCross =>
      !hasPet && (manualCross || wrongCross || autoCrossCount > 0);

  bool get isEmpty =>
      !hasPet && !manualCross && !wrongCross && autoCrossCount == 0;

  CellState copyWith({
    bool? hasPet,
    bool? manualCross,
    bool? wrongCross,
    int? autoCrossCount,
  }) {
    return CellState(
      hasPet: hasPet ?? this.hasPet,
      manualCross: manualCross ?? this.manualCross,
      wrongCross: wrongCross ?? this.wrongCross,
      autoCrossCount: autoCrossCount ?? this.autoCrossCount,
    );
  }
}
