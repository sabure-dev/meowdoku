import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/pets/pet_skin.dart';
import '../../game/domain/domain.dart';
import '../../game/presentation/widgets/confetti_overlay.dart';
import '../../game/presentation/widgets/lives_pill.dart';
import '../../game/presentation/widgets/puzzle_board.dart';
import '../../game/state/game_controller.dart';
import '../../profile/avatar_frame.dart';
import '../../settings/app_settings_controller.dart';
import '../models/mp_models.dart';
import '../multiplayer_repository.dart';

/// Live Co-op or Versus Race screen sharing the exact Meowdoku board.
class MultiplayerGameScreen extends StatefulWidget {
  const MultiplayerGameScreen({
    super.key,
    required this.room,
    required this.repository,
    required this.settings,
    this.campaignLevels = const <Puzzle>[],
  });

  final MultiplayerRoom room;
  final MultiplayerRepository repository;
  final AppSettingsController settings;
  final List<Puzzle> campaignLevels;

  @override
  State<MultiplayerGameScreen> createState() => _MultiplayerGameScreenState();
}

class _MultiplayerGameScreenState extends State<MultiplayerGameScreen> {
  late final GameController _controller;
  late MultiplayerRoom _room;
  StreamSubscription<MultiplayerRoom>? _roomSub;
  StreamSubscription<CoopMoveEvent>? _moveSub;
  Timer? _clockTimer;
  Timer? _errorClearTimer;
  final Stopwatch _stopwatch = Stopwatch()..start();

  bool _resultShown = false;
  bool _creditedThisLevel = false;
  BuildContext? _openDialogContext;
  String? _coopToast;
  bool _applyingRemote = false;

  @override
  void initState() {
    super.initState();
    _room = widget.room;
    _controller = GameController(
      puzzle: _room.puzzle,
      autoCrossEnabled: widget.settings.autoCrossEnabled,
      softMode: widget.settings.softMode,
    )..addListener(_onBoardChanged);

    _roomSub = widget.repository.watchRoom(_room.code).listen((updated) {
      if (!mounted) return;
      final levelAdvanced =
          updated.campaignLevelId != null &&
          updated.campaignLevelId != _room.campaignLevelId;
      setState(() => _room = updated);
      if (levelAdvanced) {
        _syncToNewPuzzle(updated.puzzle);
        return;
      }
      if (updated.status == RoomStatus.finished && !_resultShown) {
        if (_room.mode == RoomMode.coop) {
          _ensureWinCredited();
        }
        _showFinishDialog();
      }
    });

    if (_room.mode == RoomMode.coop) {
      _moveSub = widget.repository.watchCoopMoves(_room.code).listen((move) {
        if (!mounted) return;
        _applyRemoteMove(move);
      });
    }

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _errorClearTimer?.cancel();
    _roomSub?.cancel();
    _moveSub?.cancel();
    _controller.removeListener(_onBoardChanged);
    _controller.dispose();
    widget.repository.disposeRoom(_room.code);
    super.dispose();
  }

  void _applyRemoteMove(CoopMoveEvent move) {
    final coord = CellCoord(move.row, move.col);
    _applyingRemote = true;
    switch (move.kind) {
      case CoopMoveKind.placePet:
        if (!_controller.cellAt(coord.row, coord.col).hasPet) {
          _controller.togglePet(coord);
        }
        _coopToast = '${move.senderName} поставил(а) питомца!';
      case CoopMoveKind.removePet:
        if (_controller.cellAt(coord.row, coord.col).hasPet) {
          _controller.togglePet(coord);
        }
      case CoopMoveKind.toggleCross:
        _controller.toggleCross(coord);
    }
    _applyingRemote = false;

    // If the teammate placed the final pet, ensure WE also get level credit!
    if (_controller.status == GameStatus.won && !_resultShown) {
      _stopwatch.stop();
      _ensureWinCredited();
      _showFinishDialog();
    }
    if (mounted) setState(() {});
  }

  void _syncToNewPuzzle(Puzzle puzzle) {
    // Close any open victory dialog if a teammate already advanced the room.
    final dialogCtx = _openDialogContext;
    if (dialogCtx != null && dialogCtx.mounted) {
      Navigator.of(dialogCtx).pop();
      _openDialogContext = null;
    }

    _resultShown = false;
    _creditedThisLevel = false;
    _coopToast = null;
    _stopwatch
      ..reset()
      ..start();
    _applyingRemote = true;
    _controller.loadPuzzle(puzzle, resetScore: false);
    _applyingRemote = false;

    // Reset our own room_players progress cleanly (RLS-safe).
    widget.repository.updateMyProgress(
      roomCode: _room.code,
      foundCount: 0,
      mistakes: 0,
      finished: false,
    );
    if (mounted) setState(() {});
  }

  Puzzle? _nextCampaignPuzzleFor(int? currentLevelId) {
    if (currentLevelId == null || widget.campaignLevels.isEmpty) return null;
    final idx = widget.campaignLevels.indexWhere(
      (p) => p.id == currentLevelId,
    );
    if (idx < 0 || idx + 1 >= widget.campaignLevels.length) return null;
    return widget.campaignLevels[idx + 1];
  }

  Future<void> _goToNextCampaignLevel(
    BuildContext dialogContext, {
    required int expectedCurrentLevelId,
    required Puzzle nextPuzzle,
  }) async {
    if (dialogContext.mounted) {
      Navigator.of(dialogContext).pop();
      _openDialogContext = null;
    }
    final updated = await widget.repository.advanceCampaignRoom(
      roomCode: _room.code,
      expectedCurrentLevelId: expectedCurrentLevelId,
      nextLevelId: nextPuzzle.id,
      nextPuzzle: nextPuzzle,
    );
    if (!mounted) return;
    setState(() => _room = updated);
    _syncToNewPuzzle(updated.puzzle);
  }

  void _onBoardChanged() {
    if (_controller.errorCell != null) {
      _errorClearTimer?.cancel();
      _errorClearTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted) _controller.clearErrorHighlight();
      });
    }

    if (!_applyingRemote) {
      final finished = _controller.status == GameStatus.won;
      widget.repository.updateMyProgress(
        roomCode: _room.code,
        foundCount: _controller.pets.length,
        mistakes: _controller.mistakes,
        elapsedMs: finished ? _stopwatch.elapsedMilliseconds : null,
        finished: finished,
      );
      if (finished && !_resultShown) {
        _stopwatch.stop();
        _ensureWinCredited();
        _showFinishDialog();
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _ensureWinCredited() async {
    if (_creditedThisLevel) return;
    _creditedThisLevel = true;
    await widget.settings.recordMultiplayerCompleted(
      campaignLevelId: _room.campaignLevelId,
      earnedScore: _controller.score > 0 ? _controller.score : 50,
    );
    await widget.repository.syncProfile(
      nickname: widget.settings.profileName,
      avatarSkinId: widget.settings.profileAvatarSkinId,
      frameId: widget.settings.profileFrame.name,
      totalScore: widget.settings.totalScore,
      completedCount: widget.settings.completedLevels.length,
      dailyStreak: widget.settings.currentStreak,
    );
  }

  String _formatElapsed(int ms) {
    final totalSec = ms ~/ 1000;
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _showFinishDialog() async {
    if (_resultShown) return;
    _resultShown = true;

    final meId = widget.repository.currentUserId;
    final won = _room.mode == RoomMode.coop || _room.winnerId == meId;
    // Capture current level ID snapshot at dialog open time to prevent +1+1 jumps.
    final capturedLevelId = _room.campaignLevelId;
    final nextPuzzle = _nextCampaignPuzzleFor(capturedLevelId);

    if (_room.mode == RoomMode.coop) {
      _ensureWinCredited();
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        _openDialogContext = dialogContext;
        return AlertDialog(
          backgroundColor: widget.settings.activeTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            _room.mode == RoomMode.coop
                ? 'Командная победа!'
                : (won ? 'Вы победили в гонке!' : 'Гонка завершена'),
            style: const TextStyle(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          content: Text(
            'Время: ${_formatElapsed(_stopwatch.elapsedMilliseconds)}  •  Ошибок: ${_controller.mistakes}',
            textAlign: TextAlign.center,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                _openDialogContext = null;
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
              },
              child: const Text('В меню онлайн'),
            ),
            if (nextPuzzle != null && capturedLevelId != null)
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: widget.settings.activeTheme.accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _goToNextCampaignLevel(
                  dialogContext,
                  expectedCurrentLevelId: capturedLevelId,
                  nextPuzzle: nextPuzzle,
                ),
                child: Text('Уровень ${nextPuzzle.id}'),
              ),
          ],
        );
      },
    );
    _openDialogContext = null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final skin = widget.settings.activeSkin;
    final elapsedText = _formatElapsed(_stopwatch.elapsedMilliseconds);
    final isCoop = _room.mode == RoomMode.coop;
    final hint = isCoop ? _controller.activeHint : null;

    return Scaffold(
      body: Stack(
        children: <Widget>[
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: theme.surface,
                              shape: BoxShape.circle,
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                color: AppColors.iconPrimary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: <Widget>[
                                Text(
                                  _room.campaignLevelId != null
                                      ? 'Ур. ${_room.campaignLevelId} • ${_room.mode.labelRu} • ${_room.code}'
                                      : '${_room.mode.labelRu} • ${_room.code}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: theme.textPrimary,
                                  ),
                                ),
                                Text(
                                  elapsedText,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: theme.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'Скопировать код',
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: _room.code),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 18),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: <Widget>[
                          for (final p in _room.players)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: theme.surface,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: AppTheme.subtleShadow,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  ProfileAvatar(
                                    frame: AvatarFrame.byName(p.frameId),
                                    skin: PetSkins.byId(p.avatarSkinId),
                                    size: 22,
                                    borderWidth: 1.5,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${p.nickname}: ${p.foundCount}/${p.totalPets}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      if (_coopToast != null) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          _coopToast!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.accent,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      LivesPill(
                        lives: _controller.softMode
                            ? _controller.maxLives
                            : _controller.lives,
                        maxLives: _controller.maxLives,
                        skin: skin,
                      ),
                      const SizedBox(height: 14),
                      PuzzleBoard(
                        puzzle: _controller.puzzle,
                        pets: _controller.pets,
                        crosses: _controller.crosses,
                        wrongCrosses: _controller.wrongCrosses,
                        skin: skin,
                        colorTheme: theme,
                        boardEpoch: _controller.boardEpoch,
                        errorCell: _controller.errorCell,
                        errorPulseId: _controller.errorPulseId,
                        hintTarget: hint?.target,
                        hintKind: hint?.kind,
                        hintHighlightCells:
                            hint?.highlightCells ?? const <CellCoord>{},
                        onSingleTap: (coord) {
                          final changed = _controller.toggleCross(coord);
                          if (changed && isCoop) {
                            widget.repository.sendCoopMove(
                              _room.code,
                              CoopMoveEvent(
                                row: coord.row,
                                col: coord.col,
                                kind: CoopMoveKind.toggleCross,
                                senderId:
                                    widget.repository.currentUserId ?? '',
                                senderName: widget.settings.profileName,
                              ),
                            );
                          }
                          return changed;
                        },
                        onDoubleTap:
                            (coord, {required revertLastCrossToggle}) {
                              final hadPet = _controller
                                  .cellAt(coord.row, coord.col)
                                  .hasPet;
                              _controller.togglePet(
                                coord,
                                revertLastCrossToggle: revertLastCrossToggle,
                              );
                              if (isCoop) {
                                final hasNow = _controller
                                    .cellAt(coord.row, coord.col)
                                    .hasPet;
                                if (hasNow != hadPet) {
                                  widget.repository.sendCoopMove(
                                    _room.code,
                                    CoopMoveEvent(
                                      row: coord.row,
                                      col: coord.col,
                                      kind: hasNow
                                          ? CoopMoveKind.placePet
                                          : CoopMoveKind.removePet,
                                      senderId:
                                          widget.repository.currentUserId ?? '',
                                      senderName: widget.settings.profileName,
                                    ),
                                  );
                                }
                              }
                            },
                        onSwipeStart: _controller.beginSwipe,
                        onSwipeUpdate: _controller.updateSwipe,
                        onSwipeEnd: _controller.endSwipe,
                      ),
                      if (isCoop) ...<Widget>[
                        if (hint != null) ...<Widget>[
                          const SizedBox(height: 12),
                          _CoopHintCard(
                            hint: hint,
                            onClose: _controller.clearHint,
                          ),
                        ],
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: theme.surface,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: AppTheme.subtleShadow,
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: _controller.canUndo
                                      ? _controller.undo
                                      : null,
                                  icon: const Icon(Icons.undo_rounded, size: 19),
                                  label: const Text('Отмена'),
                                ),
                              ),
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: _controller.canRedo
                                      ? _controller.redo
                                      : null,
                                  icon: const Icon(Icons.redo_rounded, size: 19),
                                  label: const Text('Повтор'),
                                ),
                              ),
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFDE9537),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: _controller.requestHint,
                                  icon: const Icon(
                                    Icons.lightbulb_outline_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Подсказка'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_controller.status == GameStatus.won) const ConfettiOverlay(),
        ],
      ),
    );
  }
}

class _CoopHintCard extends StatelessWidget {
  const _CoopHintCard({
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
      child: Row(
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
    );
  }
}
