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
    if (mounted) setState(() {});
  }

  void _syncToNewPuzzle(Puzzle puzzle) {
    _resultShown = false;
    _coopToast = null;
    _stopwatch
      ..reset()
      ..start();
    _applyingRemote = true;
    _controller.loadPuzzle(puzzle, resetScore: false);
    _applyingRemote = false;
    if (mounted) setState(() {});
  }

  Puzzle? _nextCampaignPuzzle() {
    final curId = _room.campaignLevelId;
    if (curId == null || widget.campaignLevels.isEmpty) return null;
    final idx = widget.campaignLevels.indexWhere((p) => p.id == curId);
    if (idx < 0 || idx + 1 >= widget.campaignLevels.length) return null;
    return widget.campaignLevels[idx + 1];
  }

  Future<void> _goToNextCampaignLevel(BuildContext dialogContext) async {
    final nextPuzzle = _nextCampaignPuzzle();
    if (nextPuzzle == null) return;
    Navigator.of(dialogContext).pop();
    final updated = await widget.repository.advanceCampaignRoom(
      roomCode: _room.code,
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
        _recordWinAndSync();
        _showFinishDialog();
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _recordWinAndSync() async {
    await widget.settings.recordMultiplayerCompleted(
      campaignLevelId: _room.campaignLevelId,
      earnedScore: _controller.score,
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
    _resultShown = true;
    final meId = widget.repository.currentUserId;
    final won = _room.mode == RoomMode.coop || _room.winnerId == meId;
    final nextPuzzle = _nextCampaignPuzzle();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.settings.activeTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pop();
            },
            child: const Text('В меню онлайн'),
          ),
          if (nextPuzzle != null)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: widget.settings.activeTheme.accent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _goToNextCampaignLevel(dialogContext),
              child: Text('Уровень ${nextPuzzle.id}'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final skin = widget.settings.activeSkin;
    final elapsedText = _formatElapsed(_stopwatch.elapsedMilliseconds);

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
                        onSingleTap: (coord) {
                          final changed = _controller.toggleCross(coord);
                          if (changed && _room.mode == RoomMode.coop) {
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
                              if (_room.mode == RoomMode.coop) {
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
