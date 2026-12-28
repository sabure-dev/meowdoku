import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_color_theme.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/pets/pet_skin.dart';
import '../../levels/level_repository.dart';
import '../../settings/app_settings_controller.dart';
import '../../settings/settings_sheet.dart';
import '../domain/domain.dart';
import '../state/game_controller.dart';
import 'widgets/confetti_overlay.dart';
import 'widgets/game_result_dialog.dart';
import 'widgets/game_toolbar.dart';
import 'widgets/game_top_bar.dart';
import 'widgets/lives_pill.dart';
import 'widgets/puzzle_board.dart';
import 'widgets/rules_banner.dart';

/// Main interactive game screen for Meowdoku.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.initialPuzzle,
    this.levels,
    this.initialIndex = 0,
    this.isRandomMode = false,
    this.isDailyMode = false,
    this.onGenerateNextRandom,
    this.onOpenMenu,
    this.repository = const LevelRepository(),
    this.settings,
    this.skin = PetSkins.cat,
  });

  final Puzzle? initialPuzzle;
  final List<Puzzle>? levels;
  final int initialIndex;
  final bool isRandomMode;
  final bool isDailyMode;
  final Puzzle Function()? onGenerateNextRandom;
  final VoidCallback? onOpenMenu;
  final LevelRepository repository;
  final AppSettingsController? settings;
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
  bool _showConfetti = false;
  String? _error;

  bool get _autoCross => widget.settings?.autoCrossEnabled ?? true;
  bool get _softMode => widget.settings?.softMode ?? false;
  bool get _showRules => widget.settings?.showRules ?? true;
  bool get _haptics => widget.settings?.hapticsEnabled ?? true;
  PetSkin get _skin => widget.settings?.activeSkin ?? widget.skin;
  AppColorTheme get _colorTheme =>
      widget.settings?.activeTheme ?? AppThemes.cream;

  @override
  void initState() {
    super.initState();
    widget.settings?.addListener(_onSettingsChanged);

    if (widget.levels != null && widget.levels!.isNotEmpty) {
      _levels = widget.levels!;
      _index = widget.initialIndex.clamp(0, _levels.length - 1);
      _attachController(_levels[_index]);
      _loading = false;
    } else if (widget.initialPuzzle != null) {
      _levels = <Puzzle>[widget.initialPuzzle!];
      _attachController(widget.initialPuzzle!);
      _loading = false;
    } else {
      _loadLevels();
    }
  }

  @override
  void dispose() {
    widget.settings?.removeListener(_onSettingsChanged);
    _errorClearTimer?.cancel();
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    super.dispose();
  }

  void _onSettingsChanged() {
    final ctrl = _controller;
    if (ctrl != null) {
      ctrl.setAutoCrossEnabled(_autoCross);
      ctrl.setSoftMode(_softMode);
    }
    if (mounted) setState(() {});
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
        _index = widget.initialIndex.clamp(0, loaded.length - 1);
        _attachController(loaded[_index]);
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
    final ctrl = GameController(
      puzzle: puzzle,
      autoCrossEnabled: _autoCross,
      softMode: _softMode,
    );
    if (!widget.isRandomMode && !widget.isDailyMode) {
      final saved = widget.settings?.savedSessionFor(puzzle.id);
      if (saved != null && saved.hasAnyMarks) {
        ctrl.restoreSession(saved);
      }
    }
    ctrl.addListener(_onControllerChanged);
    _controller = ctrl;
    _lastStatus = ctrl.status;
  }

  void _onControllerChanged() {
    final ctrl = _controller;
    if (ctrl == null) return;

    if (!widget.isRandomMode &&
        !widget.isDailyMode &&
        ctrl.status == GameStatus.playing) {
      widget.settings?.saveLevelSession(ctrl.exportSession());
    }

    if (ctrl.errorCell != null) {
      if (_haptics) HapticFeedback.heavyImpact();
      _errorClearTimer?.cancel();
      _errorClearTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted) _controller?.clearErrorHighlight();
      });
    }

    if (ctrl.status != _lastStatus && !_dialogOpen) {
      _lastStatus = ctrl.status;
      if (ctrl.status == GameStatus.won) {
        if (_haptics) HapticFeedback.mediumImpact();
        _showConfetti = true;
        if (!widget.isRandomMode) {
          widget.settings?.clearLevelSession(ctrl.puzzle.id);
        }
        _recordCompletion(ctrl);
        _showVictoryDialog(ctrl);
      } else if (ctrl.status == GameStatus.lost) {
        if (_haptics) HapticFeedback.heavyImpact();
        _showDefeatDialog(ctrl);
      }
    } else {
      _lastStatus = ctrl.status;
    }

    if (mounted) setState(() {});
  }

  void _recordCompletion(GameController ctrl) {
    final settings = widget.settings;
    if (settings == null || widget.isRandomMode) return;
    if (widget.isDailyMode) {
      settings.recordDailyCompleted(levelScore: ctrl.score);
      return;
    }
    final nextIndex = (_index + 1) % _levels.length;
    final nextId = _levels[nextIndex].id;
    settings.recordLevelCompleted(
      levelId: ctrl.puzzle.id,
      levelScore: ctrl.score,
      nextLevelId: nextId,
    );
  }

  void _nextLevel() {
    final ctrl = _controller;
    if (ctrl == null) return;
    _showConfetti = false;
    if (widget.isRandomMode && widget.onGenerateNextRandom != null) {
      final next = widget.onGenerateNextRandom!();
      ctrl.loadPuzzle(next, resetScore: false);
      _lastStatus = ctrl.status;
      return;
    }
    if (_levels.isEmpty) return;
    _index = (_index + 1) % _levels.length;
    final nextPuzzle = _levels[_index];
    widget.settings?.setLastLevelId(nextPuzzle.id);
    ctrl.loadPuzzle(nextPuzzle, resetScore: false);
    final saved = widget.settings?.savedSessionFor(nextPuzzle.id);
    if (saved != null && saved.hasAnyMarks) {
      ctrl.restoreSession(saved);
    }
    _lastStatus = ctrl.status;
  }

  Future<void> _confirmRestart(GameController ctrl) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Начать заново?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Текущий прогресс этого уровня будет сброшен.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDE9537),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Заново'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _showConfetti = false;
      if (!widget.isRandomMode) {
        widget.settings?.clearLevelSession(ctrl.puzzle.id);
      }
      ctrl.restart();
    }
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
        skin: _skin,
        onNextLevel: () {
          Navigator.of(dialogContext).pop();
          if (widget.isDailyMode) {
            Navigator.of(context).pop();
          } else {
            _nextLevel();
          }
        },
        onReplay: () {
          Navigator.of(dialogContext).pop();
          _showConfetti = false;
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
        skin: _skin,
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

  void _openSettings() {
    final settings = widget.settings;
    if (settings != null) {
      SettingsSheet.show(context, settings);
    }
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

    final hint = ctrl.activeHint;
    final canPop = Navigator.of(context).canPop();
    final VoidCallback? backAction = canPop
        ? () => Navigator.of(context).pop()
        : widget.onOpenMenu;

    return Scaffold(
      body: Stack(
        children: <Widget>[
          SafeArea(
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
                        onBack: backAction,
                        onSettings: widget.settings != null
                            ? _openSettings
                            : null,
                      ),
                      const SizedBox(height: 14),
                      LivesPill(
                        lives: ctrl.softMode ? ctrl.maxLives : ctrl.lives,
                        maxLives: ctrl.maxLives,
                        skin: _skin,
                      ),
                      if (_showRules) ...<Widget>[
                        const SizedBox(height: 12),
                        RulesBanner(skin: _skin),
                      ],
                      const SizedBox(height: 18),
                      PuzzleBoard(
                        puzzle: ctrl.puzzle,
                        pets: ctrl.pets,
                        crosses: ctrl.crosses,
                        wrongCrosses: ctrl.wrongCrosses,
                        skin: _skin,
                        colorTheme: _colorTheme,
                        boardEpoch: ctrl.boardEpoch,
                        errorCell: ctrl.errorCell,
                        errorPulseId: ctrl.errorPulseId,
                        conflictCells: ctrl.conflictCells,
                        hintTarget: hint?.target,
                        hintKind: hint?.kind,
                        hintHighlightCells:
                            hint?.highlightCells ?? const <CellCoord>{},
                        onSingleTap: ctrl.toggleCross,
                        onDoubleTap: (coord, {required revertLastCrossToggle}) {
                          if (_haptics) HapticFeedback.lightImpact();
                          ctrl.togglePet(
                            coord,
                            revertLastCrossToggle: revertLastCrossToggle,
                          );
                        },
                        onSwipeStart: ctrl.beginSwipe,
                        onSwipeUpdate: ctrl.updateSwipe,
                        onSwipeEnd: ctrl.endSwipe,
                      ),
                      if (hint != null) ...<Widget>[
                        const SizedBox(height: 12),
                        _HintCard(
                          hint: hint,
                          onClose: ctrl.clearHint,
                        ),
                      ],
                      const SizedBox(height: 14),
                      GameToolbar(
                        canUndo: ctrl.canUndo,
                        canRedo: ctrl.canRedo,
                        onUndo: ctrl.undo,
                        onRedo: ctrl.redo,
                        onHint: ctrl.requestHint,
                        onRestart: () => _confirmRestart(ctrl),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ctrl.softMode
                            ? 'Мягкий режим: ${_skin.lifeLabel} не тратятся  •  Тап — X  •  Двойной — питомец'
                            : 'Тап — X  •  Двойной тап — питомец  •  Свайп — линия X',
                        style: const TextStyle(
                          fontSize: 11,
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
          if (_showConfetti) const ConfettiOverlay(),
        ],
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({
    required this.hint,
    required this.onClose,
  });

  final HintSuggestion hint;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isPlace = hint.kind == HintKind.placePet;
    final isWrongCross = hint.kind == HintKind.wrongCross;
    final targetColor = isPlace
        ? const Color(0xFF1B8A4E)
        : (isWrongCross ? const Color(0xFFD97706) : const Color(0xFFC62828));

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: targetColor.withValues(alpha: 0.45)),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isWrongCross
                    ? Icons.warning_amber_rounded
                    : Icons.lightbulb_rounded,
                color: targetColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hint.messageRu,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, size: 18),
                color: AppColors.textSecondary,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 28, right: 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: <Widget>[
                _LegendItem(
                  borderColor: targetColor,
                  label: isPlace
                      ? 'сюда питомца'
                      : (isWrongCross ? 'убрать этот X' : 'сюда X'),
                  icon: isPlace
                      ? Icons.pets_rounded
                      : (isWrongCross
                            ? Icons.undo_rounded
                            : Icons.close_rounded),
                ),
                const _LegendItem(
                  borderColor: Color(0xFF3B241E),
                  label: 'причина (клетки-опора)',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.borderColor,
    required this.label,
    this.icon,
  });

  final Color borderColor;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor, width: 2),
          ),
          child: icon != null
              ? Icon(icon, size: 9, color: borderColor)
              : null,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
