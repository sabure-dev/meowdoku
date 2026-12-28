import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/pets/pet_skin.dart';
import '../../game/domain/domain.dart';
import '../../game/presentation/widgets/confetti_overlay.dart';
import '../../game/presentation/widgets/game_toolbar.dart';
import '../../game/presentation/widgets/game_top_bar.dart';
import '../../game/presentation/widgets/hint_card.dart';
import '../../game/presentation/widgets/lives_pill.dart';
import '../../game/presentation/widgets/puzzle_board.dart';
import '../../game/presentation/widgets/rules_banner.dart';
import '../../game/state/game_controller.dart';
import '../../game/state/saved_level_session.dart';
import '../../profile/avatar_frame.dart';
import '../../settings/app_settings_controller.dart';
import '../../settings/settings_sheet.dart';
import '../models/mp_models.dart';
import '../multiplayer_repository.dart';

/// Live Co-op or Versus Race screen matching the exact solo [GameScreen] UI,
/// with an added room code + friends progress strip.
class MultiplayerGameScreen extends StatefulWidget {
  const MultiplayerGameScreen({
    super.key,
    required this.room,
    required this.repository,
    required this.settings,
    this.campaignLevels = const <Puzzle>[],
    this.feedback,
  });

  final MultiplayerRoom room;
  final MultiplayerRepository repository;
  final AppSettingsController settings;
  final List<Puzzle> campaignLevels;
  final FeedbackService? feedback;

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
  Timer? _pingClearTimer;
  final Stopwatch _stopwatch = Stopwatch()..start();

  bool _resultShown = false;
  bool _creditedThisLevel = false;
  bool _pingMode = false;
  CellCoord? _pingCell;
  BuildContext? _openDialogContext;
  String? _coopToast;
  bool _applyingRemote = false;

  @override
  void initState() {
    super.initState();
    _room = widget.room;
    widget.settings.addListener(_onSettingsChanged);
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
    widget.settings.removeListener(_onSettingsChanged);
    _clockTimer?.cancel();
    _errorClearTimer?.cancel();
    _pingClearTimer?.cancel();
    _roomSub?.cancel();
    _moveSub?.cancel();
    _controller.removeListener(_onBoardChanged);
    _controller.dispose();
    widget.repository.disposeRoom(_room.code);
    super.dispose();
  }

  void _onSettingsChanged() {
    _controller.setAutoCrossEnabled(widget.settings.autoCrossEnabled);
    _controller.setSoftMode(widget.settings.softMode);
    if (mounted) setState(() {});
  }

  void _showPing(CellCoord coord, String label) {
    _pingClearTimer?.cancel();
    setState(() {
      _pingCell = coord;
      _coopToast = label;
    });
    _pingClearTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _pingCell = null);
    });
  }

  void _sendPing(CellCoord coord) {
    if (_room.mode != RoomMode.coop) return;
    _showPing(coord, 'Вы отметили клетку (${coord.row + 1}, ${coord.col + 1})');
    widget.feedback?.hintRequested();
    widget.repository.sendCoopMove(
      _room.code,
      CoopMoveEvent(
        row: coord.row,
        col: coord.col,
        kind: CoopMoveKind.ping,
        senderId: widget.repository.currentUserId ?? '',
        senderName: widget.settings.profileName,
      ),
    );
    setState(() => _pingMode = false);
  }

  void _sendReaction(String emoji, String label) {
    if (_room.mode != RoomMode.coop) return;
    setState(() => _coopToast = '$emoji ${widget.settings.profileName}: $label');
    widget.feedback?.uiPop();
    widget.repository.sendCoopMove(
      _room.code,
      CoopMoveEvent(
        row: 0,
        col: 0,
        kind: CoopMoveKind.reaction,
        message: '$emoji $label',
        senderId: widget.repository.currentUserId ?? '',
        senderName: widget.settings.profileName,
      ),
    );
  }

  void _broadcastCross(CellCoord coord, bool value) {
    if (_room.mode != RoomMode.coop) return;
    widget.repository.sendCoopMove(
      _room.code,
      CoopMoveEvent(
        row: coord.row,
        col: coord.col,
        kind: CoopMoveKind.setCross,
        value: value,
        senderId: widget.repository.currentUserId ?? '',
        senderName: widget.settings.profileName,
      ),
    );
  }

  void _broadcastFullBoard({String? toast}) {
    if (_room.mode != RoomMode.coop) return;
    widget.repository.sendCoopMove(
      _room.code,
      CoopMoveEvent(
        row: 0,
        col: 0,
        kind: CoopMoveKind.syncBoard,
        senderId: widget.repository.currentUserId ?? '',
        senderName: toast ?? widget.settings.profileName,
        boardState: _controller.exportSession().toJson(),
      ),
    );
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
      case CoopMoveKind.setCross:
        _controller.setManualCross(coord, move.value ?? true);
      case CoopMoveKind.toggleCross:
        _controller.toggleCross(coord);
      case CoopMoveKind.syncBoard:
        final raw = move.boardState;
        if (raw != null) {
          _controller.applyRemoteSession(SavedLevelSession.fromJson(raw));
          _coopToast = move.senderName;
        }
      case CoopMoveKind.ping:
        _applyingRemote = false;
        widget.feedback?.hintRequested();
        _showPing(
          coord,
          '👀 ${move.senderName} указывает на (${coord.row + 1}, ${coord.col + 1})',
        );
        return;
      case CoopMoveKind.reaction:
        _applyingRemote = false;
        widget.feedback?.uiPop();
        if (mounted) {
          setState(
            () => _coopToast = '${move.senderName}: ${move.message ?? '👍'}',
          );
        }
        return;
    }
    _applyingRemote = false;

    if (_controller.status == GameStatus.won && !_resultShown) {
      _stopwatch.stop();
      _ensureWinCredited();
      _showFinishDialog();
    }
    if (mounted) setState(() {});
  }

  void _syncToNewPuzzle(Puzzle puzzle) {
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

  Future<void> _confirmRestart() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.settings.activeTheme.surface,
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
              backgroundColor: widget.settings.activeTheme.accent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Заново'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _controller.restart();
      _broadcastFullBoard(
        toast: '${widget.settings.profileName} начал(а) заново',
      );
    }
  }

  void _onBoardChanged() {
    if (_controller.errorCell != null) {
      widget.feedback?.mistakeError();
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
    widget.feedback?.levelWon();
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
            'Время: ${_formatElapsed(_stopwatch.elapsedMilliseconds)}  •  '
            'Очки: ${_controller.score}  •  Ошибок: ${_controller.mistakes}',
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
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      GameTopBar(
                        level: _room.campaignLevelId ?? _controller.puzzle.id,
                        score: _controller.score,
                        onBack: () => Navigator.of(context).pop(),
                        onSettings: () =>
                            SettingsSheet.show(context, widget.settings),
                      ),
                      const SizedBox(height: 10),
                      // Added multiplayer strip showing room code, timer, and friends.
                      _FriendsRoomStrip(
                        room: _room,
                        elapsedText: elapsedText,
                        surfaceColor: theme.surface,
                        textColor: theme.textPrimary,
                        accentColor: theme.accent,
                        onCopyCode: () {
                          Clipboard.setData(ClipboardData(text: _room.code));
                          setState(() => _coopToast = 'Код ${_room.code} скопирован');
                        },
                      ),
                      if (_coopToast != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          _coopToast!,
                          style: TextStyle(
                            fontSize: 11.5,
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
                      if (widget.settings.showRules) ...<Widget>[
                        const SizedBox(height: 12),
                        RulesBanner(skin: skin),
                      ],
                      const SizedBox(height: 16),
                      PuzzleBoard(
                        puzzle: _controller.puzzle,
                        pets: _controller.pets,
                        crosses: _controller.crosses,
                        wrongCrosses: _controller.wrongCrosses,
                        skin: skin,
                        colorTheme: theme,
                        ceramicTiles: widget.settings.isCeramicTiles,
                        boardEpoch: _controller.boardEpoch,
                        errorCell: _controller.errorCell,
                        errorPulseId: _controller.errorPulseId,
                        hintTarget: _controller.isHintRevealed
                            ? hint?.target
                            : null,
                        hintKind: _controller.isHintRevealed
                            ? hint?.kind
                            : null,
                        hintHighlightCells:
                            hint?.highlightCells ?? const <CellCoord>{},
                        pingCell: _pingCell,
                        onSingleTap: (coord) {
                          if (_pingMode && isCoop) {
                            _sendPing(coord);
                            return false;
                          }
                          final changed = _controller.toggleCross(coord);
                          if (changed) {
                            widget.feedback?.tapCross();
                            if (isCoop) {
                              _broadcastCross(
                                coord,
                                _controller
                                    .cellAt(coord.row, coord.col)
                                    .manualCross,
                              );
                            }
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
                              final hasNow = _controller
                                  .cellAt(coord.row, coord.col)
                                  .hasPet;
                              if (hasNow &&
                                  !hadPet &&
                                  _controller.status == GameStatus.playing) {
                                widget.feedback?.placePetSuccess(
                                  streak: _controller.streak,
                                  skinId: skin.id,
                                );
                              }
                              if (isCoop && hasNow != hadPet) {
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
                            },
                        onSwipeStart: (start) {
                          final before = _controller
                              .cellAt(start.row, start.col)
                              .manualCross;
                          _controller.beginSwipe(start);
                          final after = _controller
                              .cellAt(start.row, start.col)
                              .manualCross;
                          if (after != before) {
                            widget.feedback?.tapCross();
                            _broadcastCross(start, after);
                          }
                        },
                        onSwipeUpdate: (coord) {
                          final before = _controller
                              .cellAt(coord.row, coord.col)
                              .manualCross;
                          _controller.updateSwipe(coord);
                          final after = _controller
                              .cellAt(coord.row, coord.col)
                              .manualCross;
                          if (after != before) {
                            widget.feedback?.tapCross();
                            _broadcastCross(coord, after);
                          }
                        },
                        onSwipeEnd: _controller.endSwipe,
                      ),
                      if (hint != null) ...<Widget>[
                        const SizedBox(height: 12),
                        HintCard(
                          hint: hint,
                          isNudgeOnly: !_controller.isHintRevealed,
                          onReveal: _controller.revealActiveHint,
                          onClose: _controller.clearHint,
                        ),
                      ],
                      if (isCoop) ...<Widget>[
                        const SizedBox(height: 14),
                        GameToolbar(
                          canUndo: _controller.canUndo,
                          canRedo: _controller.canRedo,
                          onUndo: () {
                            _controller.undo();
                            _broadcastFullBoard(
                              toast: '${widget.settings.profileName} отменил(а) ход',
                            );
                          },
                          onRedo: () {
                            _controller.redo();
                            _broadcastFullBoard(
                              toast: '${widget.settings.profileName} повторил(а) ход',
                            );
                          },
                          onHint: () {
                            widget.feedback?.hintRequested();
                            final hint = _controller.requestHint(
                              twoStep: widget.settings.twoStepHints,
                            );
                            if (hint == null &&
                                _controller.status == GameStatus.playing &&
                                mounted) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Не удалось найти логический шаг — проверьте лишние крестики.',
                                    ),
                                  ),
                                );
                            }
                          },
                          onRestart: _confirmRestart,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            ActionChip(
                              avatar: Icon(
                                Icons.my_location_rounded,
                                size: 15,
                                color: _pingMode
                                    ? Colors.white
                                    : const Color(0xFFDE9537),
                              ),
                              backgroundColor: _pingMode
                                  ? const Color(0xFFDE9537)
                                  : theme.surface,
                              label: Text(
                                _pingMode ? 'Тапните клетку' : 'Пинг',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: _pingMode
                                      ? Colors.white
                                      : theme.textPrimary,
                                ),
                              ),
                              onPressed: () =>
                                  setState(() => _pingMode = !_pingMode),
                            ),
                            for (final r in const <(String, String)>[
                              ('👍', 'Супер'),
                              ('🤔', 'Думаю'),
                              ('👀', 'Смотри'),
                              ('🎉', 'Ура!'),
                            ])
                              ActionChip(
                                visualDensity: VisualDensity.compact,
                                backgroundColor: theme.surface,
                                label: Text(
                                  r.$1,
                                  style: const TextStyle(fontSize: 14),
                                ),
                                onPressed: () => _sendReaction(r.$1, r.$2),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        _controller.softMode
                            ? 'Мягкий режим: ${skin.lifeLabel} не тратятся  •  Тап — X  •  Двойной — питомец'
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
          if (_controller.status == GameStatus.won) const ConfettiOverlay(),
        ],
      ),
    );
  }
}

class _FriendsRoomStrip extends StatelessWidget {
  const _FriendsRoomStrip({
    required this.room,
    required this.elapsedText,
    required this.surfaceColor,
    required this.textColor,
    required this.accentColor,
    required this.onCopyCode,
  });

  final MultiplayerRoom room;
  final String elapsedText;
  final Color surfaceColor;
  final Color textColor;
  final Color accentColor;
  final VoidCallback onCopyCode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                '${room.mode.labelRu} • ${room.code}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: onCopyCode,
                child: Icon(Icons.copy_rounded, size: 14, color: accentColor),
              ),
              const Spacer(),
              Icon(Icons.timer_outlined, size: 14, color: accentColor),
              const SizedBox(width: 3),
              Text(
                elapsedText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: <Widget>[
              for (final p in room.players)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ProfileAvatar(
                      frame: AvatarFrame.byName(p.frameId),
                      skin: PetSkins.byId(p.avatarSkinId),
                      size: 20,
                      borderWidth: 1.5,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${p.nickname}: ${p.foundCount}/${p.totalPets}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
