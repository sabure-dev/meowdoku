import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/pets/pet_skin.dart';
import '../../domain/domain.dart';
import 'cross_painter.dart';
import 'pet_tracker_tab.dart';

/// Adaptive square Meowdoku board with docked [PetTrackerTab].
///
/// Supports instant single-tap X toggling, fast double-tap pet placement
/// (same cell within 280ms), and smooth cross-tile swipe painting/erasing of X.
class PuzzleBoard extends StatefulWidget {
  const PuzzleBoard({
    super.key,
    required this.puzzle,
    required this.pets,
    required this.crosses,
    required this.skin,
    this.errorCell,
    this.errorPulseId = 0,
    this.conflictCells = const <CellCoord>{},
    this.hintTarget,
    this.hintKind,
    this.hintHighlightCells = const <CellCoord>{},
    this.onSingleTap,
    this.onDoubleTap,
    this.onSwipeStart,
    this.onSwipeUpdate,
    this.onSwipeEnd,
  });

  final Puzzle puzzle;
  final Set<CellCoord> pets;
  final Set<CellCoord> crosses;
  final PetSkin skin;
  final CellCoord? errorCell;
  final int errorPulseId;
  final Set<CellCoord> conflictCells;
  final CellCoord? hintTarget;
  final HintKind? hintKind;
  final Set<CellCoord> hintHighlightCells;

  /// Returns true if the single tap actually flipped a manual X.
  final bool Function(CellCoord coord)? onSingleTap;

  /// Called on double-tap of [coord]; [revertLastCrossToggle] is true when
  /// the first tap in the pair toggled a manual X that should be rolled back.
  final void Function(CellCoord coord, {required bool revertLastCrossToggle})?
  onDoubleTap;

  final void Function(CellCoord start)? onSwipeStart;
  final void Function(CellCoord coord)? onSwipeUpdate;
  final VoidCallback? onSwipeEnd;

  @override
  State<PuzzleBoard> createState() => _PuzzleBoardState();
}

class _PuzzleBoardState extends State<PuzzleBoard> {
  static const Duration _doubleTapWindow = Duration(milliseconds: 280);

  int? _activePointer;
  CellCoord? _downCell;
  CellCoord? _lastDragCell;
  bool _isDragging = false;

  DateTime? _lastTapTime;
  CellCoord? _lastTapCell;
  bool _lastTapToggledCross = false;

  CellCoord? _coordAt(Offset localPos, Size boardSize) {
    final size = widget.puzzle.size;
    if (localPos.dx < 0 ||
        localPos.dy < 0 ||
        localPos.dx >= boardSize.width ||
        localPos.dy >= boardSize.height) {
      return null;
    }
    final col = (localPos.dx / boardSize.width * size).floor().clamp(0, size - 1);
    final row = (localPos.dy / boardSize.height * size).floor().clamp(0, size - 1);
    return CellCoord(row, col);
  }

  void _handlePointerDown(PointerDownEvent event, Size boardSize) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    _downCell = _coordAt(event.localPosition, boardSize);
    _lastDragCell = _downCell;
    _isDragging = false;
  }

  void _handlePointerMove(PointerMoveEvent event, Size boardSize) {
    if (event.pointer != _activePointer || _downCell == null) return;
    final cell = _coordAt(event.localPosition, boardSize);
    if (cell == null) return;

    if (!_isDragging && cell != _downCell) {
      _isDragging = true;
      _lastTapCell = null;
      _lastTapTime = null;
      widget.onSwipeStart?.call(_downCell!);
      widget.onSwipeUpdate?.call(cell);
      _lastDragCell = cell;
    } else if (_isDragging && cell != _lastDragCell) {
      widget.onSwipeUpdate?.call(cell);
      _lastDragCell = cell;
    }
  }

  void _handlePointerUp(PointerUpEvent event, Size boardSize) {
    if (event.pointer != _activePointer) return;
    final downCell = _downCell;
    final wasDragging = _isDragging;

    _activePointer = null;
    _downCell = null;
    _lastDragCell = null;
    _isDragging = false;

    if (wasDragging) {
      widget.onSwipeEnd?.call();
      return;
    }
    if (downCell == null) return;

    final now = DateTime.now();
    final isDoubleTap =
        _lastTapCell == downCell &&
        _lastTapTime != null &&
        now.difference(_lastTapTime!) <= _doubleTapWindow;

    if (isDoubleTap) {
      final revert = _lastTapToggledCross;
      _lastTapCell = null;
      _lastTapTime = null;
      _lastTapToggledCross = false;
      widget.onDoubleTap?.call(downCell, revertLastCrossToggle: revert);
    } else {
      final toggled = widget.onSingleTap?.call(downCell) ?? false;
      _lastTapCell = downCell;
      _lastTapTime = now;
      _lastTapToggledCross = toggled;
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (event.pointer != _activePointer) return;
    final wasDragging = _isDragging;
    _activePointer = null;
    _downCell = null;
    _lastDragCell = null;
    _isDragging = false;
    if (wasDragging) {
      widget.onSwipeEnd?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final completedRegions = <int>{
      for (final pet in widget.pets) widget.puzzle.regionAtCoord(pet),
    };

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 34),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppTheme.softShadow,
            ),
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final boardSize = constraints.biggest;
                  final size = widget.puzzle.size;
                  final gap = size >= 9 ? 2.8 : (size >= 7 ? 3.5 : 4.5);
                  final radius = size >= 9 ? 6.0 : (size >= 7 ? 8.0 : 10.0);

                  return Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) => _handlePointerDown(e, boardSize),
                    onPointerMove: (e) => _handlePointerMove(e, boardSize),
                    onPointerUp: (e) => _handlePointerUp(e, boardSize),
                    onPointerCancel: _handlePointerCancel,
                    child: Column(
                      children: <Widget>[
                        for (var r = 0; r < size; r++) ...<Widget>[
                          if (r > 0) SizedBox(height: gap),
                          Expanded(
                            child: Row(
                              children: <Widget>[
                                for (var c = 0; c < size; c++) ...<Widget>[
                                  if (c > 0) SizedBox(width: gap),
                                  Expanded(
                                    child: _BoardTile(
                                      coord: CellCoord(r, c),
                                      color: AppColors.regionColor(
                                        widget.puzzle.regionAt(r, c),
                                      ),
                                      radius: radius,
                                      hasPet: widget.pets.contains(
                                        CellCoord(r, c),
                                      ),
                                      hasCross: widget.crosses.contains(
                                        CellCoord(r, c),
                                      ),
                                      isError:
                                          widget.errorCell == CellCoord(r, c),
                                      errorPulseId: widget.errorPulseId,
                                      hasConflict: widget.conflictCells
                                          .contains(CellCoord(r, c)),
                                      isHintTarget:
                                          widget.hintTarget == CellCoord(r, c),
                                      hintKind: widget.hintKind,
                                      isHintArea: widget.hintHighlightCells
                                          .contains(CellCoord(r, c)),
                                      dimForHint:
                                          widget.hintTarget != null &&
                                          widget.hintTarget !=
                                              CellCoord(r, c) &&
                                          !widget.hintHighlightCells.contains(
                                            CellCoord(r, c),
                                          ),
                                      skin: widget.skin,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        PetTrackerTab(
          regionCount: widget.puzzle.size,
          completedRegions: completedRegions,
          skin: widget.skin,
        ),
      ],
    );
  }
}

class _BoardTile extends StatelessWidget {
  const _BoardTile({
    required this.coord,
    required this.color,
    required this.radius,
    required this.hasPet,
    required this.hasCross,
    required this.isError,
    required this.errorPulseId,
    required this.hasConflict,
    required this.isHintTarget,
    required this.hintKind,
    required this.isHintArea,
    required this.dimForHint,
    required this.skin,
  });

  final CellCoord coord;
  final Color color;
  final double radius;
  final bool hasPet;
  final bool hasCross;
  final bool isError;
  final int errorPulseId;
  final bool hasConflict;
  final bool isHintTarget;
  final HintKind? hintKind;
  final bool isHintArea;
  final bool dimForHint;
  final PetSkin skin;

  @override
  Widget build(BuildContext context) {
    final targetColor = hintKind == HintKind.placePet
        ? const Color(0xFF1B8A4E)
        : const Color(0xFFC62828);

    final tileColor = isError
        ? Color.lerp(color, AppColors.danger, 0.35)!
        : (dimForHint ? Color.lerp(color, const Color(0xFF6B4D44), 0.32)! : color);

    Widget inner = AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      transitionBuilder: (child, anim) {
        return ScaleTransition(scale: anim, child: child);
      },
      child: hasPet
          ? Padding(
              key: const ValueKey<String>('pet'),
              padding: EdgeInsets.all(radius * 0.35),
              child: SvgPicture.asset(skin.headAsset),
            )
          : (hasCross
                ? const SizedBox.expand(
                    key: ValueKey<String>('cross'),
                    child: CustomPaint(painter: CrossMarkPainter()),
                  )
                : const SizedBox.expand(key: ValueKey<String>('empty'))),
    );

    if (isHintTarget && !hasPet && !hasCross) {
      inner = Stack(
        fit: StackFit.expand,
        children: <Widget>[
          inner,
          Center(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.94),
                shape: BoxShape.circle,
                border: Border.all(color: targetColor, width: 2.2),
              ),
              child: Icon(
                hintKind == HintKind.placePet
                    ? Icons.pets_rounded
                    : Icons.close_rounded,
                size: 13,
                color: targetColor,
              ),
            ),
          ),
        ],
      );
    }

    Widget content = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        color: tileColor,
        borderRadius: BorderRadius.circular(radius),
        border: isError || hasConflict
            ? Border.all(color: AppColors.danger, width: 2.6)
            : (isHintTarget
                  ? Border.all(color: Colors.white, width: 3.0)
                  : (isHintArea
                        ? Border.all(
                            color: const Color(0xFF3B241E),
                            width: 2.6,
                          )
                        : null)),
      ),
      foregroundDecoration: isHintTarget
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: targetColor, width: 3.0),
            )
          : null,
      child: inner,
    );

    if (isError) {
      content = TweenAnimationBuilder<double>(
        key: ValueKey<int>(errorPulseId),
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 340),
        builder: (context, t, child) {
          // Damped horizontal shake on wrong pet placement.
          final decay = 1 - t;
          final dx = 5.0 * decay * ((t * 6).floor().isEven ? 1 : -1);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: content,
      );
    }

    return content;
  }
}
