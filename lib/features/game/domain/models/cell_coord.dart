/// Immutable coordinate on an N x N Meowdoku board (0-indexed).
class CellCoord {
  const CellCoord(this.row, this.col);

  factory CellCoord.fromJson(Map<String, Object?> json) {
    return CellCoord(json['r']! as int, json['c']! as int);
  }

  final int row;
  final int col;

  /// Returns true if this cell shares a side or corner with [other]
  /// (including the same cell).
  bool touches(CellCoord other) {
    final dr = (row - other.row).abs();
    final dc = (col - other.col).abs();
    return dr <= 1 && dc <= 1;
  }

  Map<String, Object?> toJson() => <String, Object?>{'r': row, 'c': col};

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is CellCoord && other.row == row && other.col == col);
  }

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => '($row, $col)';
}
