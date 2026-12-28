import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_color_theme.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/pets/animated_pet_head.dart';
import '../../../../core/pets/pet_skin.dart';
import '../../domain/domain.dart';
import 'cell_burst_painter.dart';
import 'cross_painter.dart';
import 'pet_tracker_tab.dart';

/// Adaptive square Meowdoku board with docked [PetTrackerTab] and rich
/// tactile animations (entrance wave, press squish, stroke X, mini pet burst).
class PuzzleBoard extends StatefulWidget {
  const PuzzleBoard({
    super.key,
    required this.puzzle,
    required this.pets,
    required this.crosses,
    this.wrongCrosses = const <CellCoord>{},
    this.notes = const <CellCoord>{},
    required this.skin,
    this.colorTheme = AppThemes.cream,
    this.boardEpoch = 0,
    this.errorCell,
    this.errorPulseId = 0,
    this.conflictCells = const <CellCoord>{},
    this.hintTarget,
    this.hintKind,
    this.hintHighlightCells = const <CellCoord>{},
    this.pingCell,
    this.petsPerRegion = 1,
    this.ceramicTiles = true,
    this.onSingleTap,
    this.onDoubleTap,
    this.onSwipeStart,
    this.onSwipeUpdate,
    this.onSwipeEnd,
  });

  final Puzzle puzzle;
  final Set<CellCoord> pets;
  final Set<CellCoord> crosses;
  final Set<CellCoord> wrongCrosses;
  final Set<CellCoord> notes;
  final PetSkin skin;
  final AppColorTheme colorTheme;
  final int boardEpoch;
  final CellCoord? errorCell;
  final int errorPulseId;
  final Set<CellCoord> conflictCells;
  final CellCoord? hintTarget;
  final HintKind? hintKind;
  final Set<CellCoord> hintHighlightCells;
  final CellCoord? pingCell;
  final int petsPerRegion;
  final bool ceramicTiles;
  final bool Function(CellCoord coord)? onSingleTap;
  final void Function(CellCoord coord, {required bool revertLastCrossToggle})?
  onDoubleTap;
  final void Function(CellCoord start)? onSwipeStart;
  final void Function(CellCoord coord)? onSwipeUpdate;
  final VoidCallback? onSwipeEnd;

  @override
  State<PuzzleBoard> createState() => _PuzzleBoardState();
}

class _PuzzleBoardState extends State<PuzzleBoard>
    with SingleTickerProviderStateMixin {
  static const Duration _doubleTapWindow = Duration(milliseconds: 280);

  late final AnimationController _introController;

  int? _activePointer;
  CellCoord? _downCell;
  CellCoord? _lastDragCell;
  CellCoord? _pressedCell;
  bool _isDragging = false;

  DateTime? _lastTapTime;
  CellCoord? _lastTapCell;
  bool _lastTapToggledCross = false;

  // Tracks cells currently playing a brief pet burst after placement.
  final Set<CellCoord> _prevPets = <CellCoord>{};
  final Map<CellCoord, int> _burstPulse = <CellCoord, int>{};
  // Tracks completed rows/regions to trigger a subtle shimmer micro-feedback!
  final Set<int> _prevDoneRows = <int>{};
  final Set<int> _prevDoneRegions = <int>{};
  final Map<CellCoord, int> _shimmerPulse = <CellCoord, int>{};

  // Stable per-cell cat assignments for random mix mode (never repeats twice in a row).
  final Random _mixRng = Random();
  final Map<CellCoord, PetSkin> _mixAssigned = <CellCoord, PetSkin>{};
  String? _lastMixCatId;

  void _syncRandomCatAssignments({bool reset = false}) {
    if (reset || !widget.skin.isRandomMix) {
      _mixAssigned.clear();
      _lastMixCatId = null;
      if (!widget.skin.isRandomMix) return;
    }
    _mixAssigned.removeWhere((coord, _) => !widget.pets.contains(coord));
    for (final pet in widget.pets) {
      if (_mixAssigned.containsKey(pet)) continue;
      final candidates = PetSkins.handDrawnCats
          .where((s) => s.id != _lastMixCatId)
          .toList(growable: false);
      final chosen = candidates[_mixRng.nextInt(candidates.length)];
      _mixAssigned[pet] = chosen;
      _lastMixCatId = chosen.id;
    }
  }

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..forward();
    _prevPets.addAll(widget.pets);
    _syncRandomCatAssignments();
  }

  @override
  void didUpdateWidget(covariant PuzzleBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final boardChanged = widget.boardEpoch != oldWidget.boardEpoch ||
        widget.puzzle.id != oldWidget.puzzle.id;
    if (boardChanged) {
      _introController.forward(from: 0);
      _burstPulse.clear();
      _prevDoneRows.clear();
      _prevDoneRegions.clear();
      _shimmerPulse.clear();
    } else {
      for (final pet in widget.pets) {
        if (!_prevPets.contains(pet)) {
          _burstPulse[pet] = (_burstPulse[pet] ?? 0) + 1;
        }
      }
      final sz = widget.puzzle.size;
      final rowCounts = <int, int>{};
      final regCounts = <int, int>{};
      for (final p in widget.pets) {
        rowCounts[p.row] = (rowCounts[p.row] ?? 0) + 1;
        final rg = widget.puzzle.regionAt(p.row, p.col);
        regCounts[rg] = (regCounts[rg] ?? 0) + 1;
      }
      final doneRows = rowCounts.entries
          .where((e) => e.value >= widget.petsPerRegion)
          .map((e) => e.key)
          .toSet();
      final doneRegs = regCounts.entries
          .where((e) => e.value >= widget.petsPerRegion)
          .map((e) => e.key)
          .toSet();
      final freshRows = doneRows.difference(_prevDoneRows);
      final freshRegs = doneRegs.difference(_prevDoneRegions);
      if (freshRows.isNotEmpty || freshRegs.isNotEmpty) {
        for (var r = 0; r < sz; r++) {
          for (var c = 0; c < sz; c++) {
            final rg = widget.puzzle.regionAt(r, c);
            if (freshRows.contains(r) || freshRegs.contains(rg)) {
              final coord = CellCoord(r, c);
              _shimmerPulse[coord] = (_shimmerPulse[coord] ?? 0) + 1;
            }
          }
        }
      }
      _prevDoneRows
        ..clear()
        ..addAll(doneRows);
      _prevDoneRegions
        ..clear()
        ..addAll(doneRegs);
    }
    _syncRandomCatAssignments(reset: boardChanged);
    _prevPets
      ..clear()
      ..addAll(widget.pets);
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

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
    final cell = _coordAt(event.localPosition, boardSize);
    _downCell = cell;
    _lastDragCell = cell;
    _isDragging = false;
    if (cell != null) setState(() => _pressedCell = cell);
  }

  void _handlePointerMove(PointerMoveEvent event, Size boardSize) {
    if (event.pointer != _activePointer || _downCell == null) return;
    final cell = _coordAt(event.localPosition, boardSize);
    if (cell == null) return;

    if (!_isDragging && cell != _downCell) {
      _isDragging = true;
      _lastTapCell = null;
      _lastTapTime = null;
      setState(() => _pressedCell = cell);
      widget.onSwipeStart?.call(_downCell!);
      widget.onSwipeUpdate?.call(cell);
      _lastDragCell = cell;
    } else if (_isDragging && cell != _lastDragCell) {
      setState(() => _pressedCell = cell);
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
    setState(() => _pressedCell = null);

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
    setState(() => _pressedCell = null);
    if (wasDragging) widget.onSwipeEnd?.call();
  }

  @override
  Widget build(BuildContext context) {
    final regionPetCounts = <int, int>{};
    for (final pet in widget.pets) {
      final reg = widget.puzzle.regionAtCoord(pet);
      regionPetCounts[reg] = (regionPetCounts[reg] ?? 0) + 1;
    }
    final completedRegions = <int>{
      for (final e in regionPetCounts.entries)
        if (e.value >= widget.petsPerRegion) e.key,
    };

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: <Widget>[
        Padding(
          // Overlap ONLY the 6px white board frame so the tab never touches
          // colored tiles even on 5x5 boards.
          padding: EdgeInsets.only(
            top: PetTrackerTab.heightFor(widget.puzzle.size) - 6,
          ),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: widget.colorTheme.surface,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppTheme.softShadow,
            ),
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final boardSize = constraints.biggest;
                  final size = widget.puzzle.size;
                  final gap = size >= 10 ? 2.2 : (size >= 9 ? 2.8 : (size >= 7 ? 3.5 : 4.5));
                  final radius = size >= 10 ? 5.0 : (size >= 9 ? 6.0 : (size >= 7 ? 8.0 : 10.0));
                  final maxDiag = (size - 1) * 2;

                  return Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) => _handlePointerDown(e, boardSize),
                    onPointerMove: (e) => _handlePointerMove(e, boardSize),
                    onPointerUp: (e) => _handlePointerUp(e, boardSize),
                    onPointerCancel: _handlePointerCancel,
                    child: AnimatedBuilder(
                      animation: _introController,
                      builder: (context, _) {
                        return Column(
                          children: <Widget>[
                            for (var r = 0; r < size; r++) ...<Widget>[
                              if (r > 0) SizedBox(height: gap),
                              Expanded(
                                child: Row(
                                  children: <Widget>[
                                    for (var c = 0; c < size; c++) ...<Widget>[
                                      if (c > 0) SizedBox(width: gap),
                                      Expanded(
                                        child: _buildAnimatedTile(
                                          r: r,
                                          c: c,
                                          size: size,
                                          maxDiag: maxDiag,
                                          radius: radius,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ],
                        );
                      },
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
          regionPetCounts: regionPetCounts,
          petsPerRegion: widget.petsPerRegion,
          skin: widget.skin,
          colorTheme: widget.colorTheme,
        ),
      ],
    );
  }

  Widget _buildAnimatedTile({
    required int r,
    required int c,
    required int size,
    required int maxDiag,
    required double radius,
  }) {
    final coord = CellCoord(r, c);
    // Diagonal wave from bottom-left (r=size-1, c=0) to top-right (r=0, c=size-1).
    final diag = (size - 1 - r) + c;
    final start = maxDiag == 0 ? 0.0 : (diag / maxDiag) * 0.58;
    final end = (start + 0.42).clamp(0.0, 1.0);
    final raw = ((_introController.value - start) / (end - start)).clamp(0.0, 1.0);
    final wave = Curves.easeOutBack.transform(raw).clamp(0.0, 1.08);
    final opacity = raw.clamp(0.0, 1.0);

    final tile = _BoardTile(
      coord: coord,
      color: widget.colorTheme.regionColor(widget.puzzle.regionAt(r, c)),
      radius: radius,
      isPressed: _pressedCell == coord,
      hasPet: widget.pets.contains(coord),
      hasCross: widget.crosses.contains(coord),
      isWrongCross: widget.wrongCrosses.contains(coord),
      hasNote: widget.notes.contains(coord),
      isError: widget.errorCell == coord,
      errorPulseId: widget.errorPulseId,
      burstId: _burstPulse[coord] ?? 0,
      shimmerId: _shimmerPulse[coord] ?? 0,
      hasConflict: widget.conflictCells.contains(coord),
      isHintTarget: widget.hintTarget == coord,
      hintKind: widget.hintKind,
      isHintArea: widget.hintHighlightCells.contains(coord),
      isPinged: widget.pingCell == coord,
      ceramicTiles: widget.ceramicTiles,
      dimForHint:
          (widget.hintTarget != null || widget.hintHighlightCells.isNotEmpty) &&
          widget.hintTarget != coord &&
          !widget.hintHighlightCells.contains(coord),
      skin: widget.skin.isRandomMix
          ? (_mixAssigned[coord] ?? PetSkins.cat)
          : widget.skin,
    );

    if (raw >= 1.0) return tile;
    return Opacity(
      opacity: opacity,
      child: Transform.scale(scale: 0.45 + 0.55 * wave, child: tile),
    );
  }
}

class _BoardTile extends StatelessWidget {
  const _BoardTile({
    required this.coord,
    required this.color,
    required this.radius,
    required this.isPressed,
    required this.hasPet,
    required this.hasCross,
    required this.isWrongCross,
    this.hasNote = false,
    required this.isError,
    required this.errorPulseId,
    required this.burstId,
    this.shimmerId = 0,
    required this.hasConflict,
    required this.isHintTarget,
    required this.hintKind,
    required this.isHintArea,
    this.isPinged = false,
    this.ceramicTiles = true,
    required this.dimForHint,
    required this.skin,
  });

  final CellCoord coord;
  final Color color;
  final double radius;
  final bool isPressed;
  final bool hasPet;
  final bool hasCross;
  final bool isWrongCross;
  final bool hasNote;
  final bool isError;
  final int errorPulseId;
  final int burstId;
  final int shimmerId;
  final bool hasConflict;
  final bool isHintTarget;
  final HintKind? hintKind;
  final bool isHintArea;
  final bool isPinged;
  final bool ceramicTiles;
  final bool dimForHint;
  final PetSkin skin;

  @override
  Widget build(BuildContext context) {
    final targetColor = switch (hintKind) {
      HintKind.placePet => const Color(0xFF1B8A4E),
      HintKind.wrongCross => const Color(0xFFD97706),
      _ => const Color(0xFFC62828),
    };

    final tileColor = isError
        ? Color.lerp(color, AppColors.danger, 0.38)!
        : (dimForHint
              ? Color.lerp(color, const Color(0xFF5A403A), 0.34)!
              : color);

    Widget inner;
    if (hasPet) {
      inner = Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: <Widget>[
          Padding(
            key: const ValueKey<String>('pet'),
            padding: EdgeInsets.all(radius * 0.16),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.35, end: 1.0),
              duration: const Duration(milliseconds: 280),
              curve: Curves.elasticOut,
              builder: (context, s, child) =>
                  Transform.scale(scale: s, child: child),
              child: AnimatedPetHead(
                skin: skin,
                seed: coord.row * 13 + coord.col * 7,
                happyOnMount: true,
                useBoardHead: true,
              ),
            ),
          ),
          if (burstId > 0)
            CellBurstOverlay(key: ValueKey<String>('burst_$burstId')),
        ],
      );
    } else if (hasCross) {
      inner = AnimatedCrossMark(
        key: ValueKey<String>(isWrongCross ? 'wrong_cross' : 'cross'),
        color: isWrongCross ? const Color(0xFFD92626) : Colors.white,
      );
    } else if (hasNote) {
      inner = Center(
        key: const ValueKey<String>('note'),
        child: Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF3B241E).withValues(alpha: 0.55),
              width: 1.6,
            ),
          ),
        ),
      );
    } else {
      inner = const SizedBox.expand(key: ValueKey<String>('empty'));
    }

    final Widget animatedInner = AnimatedSwitcher(
      duration: const Duration(milliseconds: 170),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) {
        final isRemoving = child.key == const ValueKey<String>('empty');
        if (isRemoving) return child;
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.35, end: 1.0).animate(anim),
            child: child,
          ),
        );
      },
      child: inner,
    );

    Widget content = animatedInner;
    if (isHintTarget &&
        !hasPet &&
        (!hasCross || hintKind == HintKind.wrongCross)) {
      final hintIcon = switch (hintKind) {
        HintKind.placePet => Icons.pets_rounded,
        HintKind.wrongCross => Icons.undo_rounded,
        _ => Icons.close_rounded,
      };
      content = Stack(
        fit: StackFit.expand,
        children: <Widget>[
          animatedInner,
          Center(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                shape: BoxShape.circle,
                border: Border.all(color: targetColor, width: 2.2),
              ),
              child: Icon(hintIcon, size: 13, color: targetColor),
            ),
          ),
        ],
      );
    }

    // Use a stateful shake wrapper with a stable tree position so clearing
    // `isError` never remounts the child or replays the red X draw animation.
    return _ErrorShakeWrapper(
      isError: isError,
      errorPulseId: errorPulseId,
      child: AnimatedScale(
        scale: isPressed ? 0.87 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: ceramicTiles ? null : tileColor,
            borderRadius: BorderRadius.circular(radius),
            gradient: ceramicTiles
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      Color.lerp(tileColor, Colors.white, 0.14)!,
                      tileColor,
                      Color.lerp(tileColor, const Color(0xFF432A20), 0.10)!,
                    ],
                    stops: const <double>[0.0, 0.25, 1.0],
                  )
                : null,
            boxShadow: !ceramicTiles || isPressed || dimForHint
                ? const <BoxShadow>[]
                : <BoxShadow>[
                    BoxShadow(
                      color: Color.lerp(
                        tileColor,
                        const Color(0xFF3E261C),
                        0.26,
                      )!,
                      offset: const Offset(0, 2.2),
                      blurRadius: 0,
                    ),
                  ],
            border: isError || hasConflict
                ? Border.all(color: AppColors.danger, width: 2.6)
                : (isHintTarget
                      ? Border.all(color: Colors.white, width: 3.0)
                      : (isHintArea
                            ? Border.all(
                                color: const Color(0xFF3B241E),
                                width: 2.6,
                              )
                            : (ceramicTiles
                                  ? Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.22,
                                      ),
                                      width: 0.9,
                                    )
                                  : null))),
          ),
          foregroundDecoration: isHintTarget
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: targetColor, width: 3.0),
                )
              : (isPinged
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(radius),
                        border: Border.all(
                          color: const Color(0xFFFFB703),
                          width: 4.0,
                        ),
                        color: const Color(0xFFFFB703).withValues(alpha: 0.22),
                      )
                    : null),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              content,
              if (shimmerId > 0)
                IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey<String>('shim_$shimmerId'),
                    tween: Tween<double>(begin: 1.0, end: 0.0),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => Opacity(
                      opacity: v * 0.48,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(radius),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              Color(0xFFFFFFFF),
                              Color(0xFFFFF4C2),
                              Color(0xFFFFFFFF),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorShakeWrapper extends StatefulWidget {
  const _ErrorShakeWrapper({
    required this.isError,
    required this.errorPulseId,
    required this.child,
  });

  final bool isError;
  final int errorPulseId;
  final Widget child;

  @override
  State<_ErrorShakeWrapper> createState() => _ErrorShakeWrapperState();
}

class _ErrorShakeWrapperState extends State<_ErrorShakeWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    if (widget.isError) _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant _ErrorShakeWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isError &&
        (!oldWidget.isError || widget.errorPulseId != oldWidget.errorPulseId)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final dx = (t > 0 && t < 1)
            ? 5.0 * (1 - t) * ((t * 6).floor().isEven ? 1 : -1)
            : 0.0;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
