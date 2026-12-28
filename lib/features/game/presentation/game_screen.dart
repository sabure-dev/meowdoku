import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/pets/pet_skin.dart';
import '../../levels/level_repository.dart';
import '../domain/domain.dart';
import '../state/game_controller.dart';
import 'widgets/game_result_dialog.dart';
import 'widgets/game_top_bar.dart';
import 'widgets/game_toolbar.dart';
import 'widgets/lives_pill.dart';
import 'widgets/puzzle_board.dart';
import 'widgets/rules_banner.dart';

/// Main interactive game screen for Meowdoku.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.initialPuzzle,
    this.repository = const LevelRepository(),
    this.skin = PetSkins.cat,
  });

  final Puzzle? initialPuzzle;
  final LevelRepository repository;
  final PetSkin skin;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  List<Puzzle> _levels = const <Puzzle>[];
  int _index = 0;
  GameController? _controller;
  GameStatus _lastStatus = GameStatus.playing;
  Timer? _errorClearTimer;
  bool _loading = true;
  bool _dialogOpen = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialPuzzle != null) {
      _levels = <Puzzle>[widget.initialPuzzle!];
      _attachController(widget.initialPuzzle!);
      _loading = false;
    } else {
      _loadLevels();
    }
  }

  @override
  void dispose() {
    _errorClearTimer?.cancel();
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _loadLevels() async {
    try {
      final loaded = await widget.repository.loadCampaign();
      if (!mounted) return;
      if (loaded.isEmpty) {
        setState(() {
          _error = 'Нет доступных уровней';
          _loading = false;
        });
        return;
      }
      setState(() {
        _levels = loaded;
        _index = 0;
        _attachController(loaded.first);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Не удалось загрузить уровни: $e';
        _loading = false;
      });
    }
  }

  void _attachController(Puzzle puzzle) {
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    final ctrl = GameController(puzzle: puzzle);
    ctrl.addListener(_onControllerChanged);
    _controller = ctrl;
    _lastStatus = ctrl.status;
  }

  void _onControllerChanged() {
    final ctrl = _controller;
    if (ctrl == null) return;

    if (ctrl.errorCell != null) {
      HapticFeedback.heavyImpact();
      _errorClearTimer?.cancel();
      _errorClearTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted) _controller?.clearErrorHighlight();
      });
    }

    if (ctrl.status != _lastStatus && !_dialogOpen) {
      _lastStatus = ctrl.status;
      if (ctrl.status == GameStatus.won) {
        HapticFeedback.mediumImpact();
        _showVictoryDialog(ctrl);
      } else if (ctrl.status == GameStatus.lost) {
        HapticFeedback.heavyImpact();
        _showDefeatDialog(ctrl);
      }
    } else {
      _lastStatus = ctrl.status;
    }

    if (mounted) setState(() {});
  }

  void _stepLevel(int delta) {
    final ctrl = _controller;
    if (_levels.isEmpty || ctrl == null) return;
    _index = (_index + delta + _levels.length) % _levels.length;
    ctrl.loadPuzzle(_levels[_index], resetScore: false);
    _lastStatus = ctrl.status;
  }

  Future<void> _showVictoryDialog(GameController ctrl) async {
    _dialogOpen = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => VictoryDialog(
        level: ctrl.puzzle.id,
        score: ctrl.score,
        mistakes: ctrl.mistakes,
        skin: widget.skin,
        onNextLevel: () {
          Navigator.of(dialogContext).pop();
          _stepLevel(1);
        },
        onReplay: () {
          Navigator.of(dialogContext).pop();
          ctrl.restart();
        },
      ),
    );
    _dialogOpen = false;
  }

  Future<void> _showDefeatDialog(GameController ctrl) async {
    _dialogOpen = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => DefeatDialog(
        skin: widget.skin,
        onContinue: () {
          Navigator.of(dialogContext).pop();
          ctrl.continueWithRefilledLives();
        },
        onRestart: () {
          Navigator.of(dialogContext).pop();
          ctrl.restart();
        },
      ),
    );
    _dialogOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.iconPrimary),
        ),
      );
    }
    if (_error != null || ctrl == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _error ?? 'Нет доступных уровней',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  GameTopBar(
                    level: ctrl.puzzle.id,
                    score: ctrl.score,
                    onBack: _levels.length > 1 ? () => _stepLevel(-1) : null,
                    onSettings: _levels.length > 1 ? () => _stepLevel(1) : null,
                  ),
                  const SizedBox(height: 14),
                  LivesPill(
                    lives: ctrl.softMode ? ctrl.maxLives : ctrl.lives,
                    maxLives: ctrl.maxLives,
                    skin: widget.skin,
                  ),
                  const SizedBox(height: 12),
                  RulesBanner(skin: widget.skin),
                  const SizedBox(height: 18),
                  PuzzleBoard(
                    puzzle: ctrl.puzzle,
                    pets: ctrl.pets,
                    crosses: ctrl.crosses,
                    skin: widget.skin,
                    errorCell: ctrl.errorCell,
                    errorPulseId: ctrl.errorPulseId,
                    conflictCells: ctrl.conflictCells,
                    onSingleTap: ctrl.toggleCross,
                    onDoubleTap: (coord, {required revertLastCrossToggle}) {
                      HapticFeedback.lightImpact();
                      ctrl.togglePet(
                        coord,
                        revertLastCrossToggle: revertLastCrossToggle,
                      );
                    },
                    onSwipeStart: ctrl.beginSwipe,
                    onSwipeUpdate: ctrl.updateSwipe,
                    onSwipeEnd: ctrl.endSwipe,
                  ),
                  const SizedBox(height: 16),
                  GameToolbar(
                    canUndo: ctrl.canUndo,
                    canRedo: ctrl.canRedo,
                    autoCrossEnabled: ctrl.autoCrossEnabled,
                    softMode: ctrl.softMode,
                    onUndo: ctrl.undo,
                    onRedo: ctrl.redo,
                    onClearCrosses: ctrl.clearManualCrosses,
                    onRestart: ctrl.restart,
                    onToggleAutoCross: () {
                      ctrl.setAutoCrossEnabled(!ctrl.autoCrossEnabled);
                    },
                    onToggleSoftMode: () {
                      ctrl.setSoftMode(!ctrl.softMode);
                    },
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Тап — X  •  Двойной тап — питомец  •  Свайп — линия X',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
