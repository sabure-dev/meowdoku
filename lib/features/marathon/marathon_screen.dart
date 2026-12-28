import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/pets/animated_pet_head.dart';
import '../game/domain/domain.dart';
import '../game/presentation/widgets/confetti_overlay.dart';
import '../game/presentation/widgets/puzzle_board.dart';
import '../game/state/game_controller.dart';
import '../settings/app_settings_controller.dart';

/// **Кошачий экспресс** — brisk 3-stage marathon (`5×5 → 6×6 → 6×6`) with a
/// shared timer and a juicy `+90 🐾` bonus reward!
class MarathonScreen extends StatefulWidget {
  const MarathonScreen({
    super.key,
    required this.settings,
    this.feedback,
  });

  final AppSettingsController settings;
  final FeedbackService? feedback;

  @override
  State<MarathonScreen> createState() => _MarathonScreenState();
}

class _MarathonScreenState extends State<MarathonScreen> {
  static const List<int> _sizes = <int>[5, 6, 6];

  late final List<Puzzle> _stages;
  late GameController _controller;
  int _stageIndex = 0;
  int _elapsedSec = 0;
  int _totalScore = 0;
  bool _wonAll = false;
  bool _advancing = false;
  int _prevPetsCount = 0;
  int _prevMistakes = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final baseSeed = DateTime.now().millisecondsSinceEpoch;
    _stages = List<Puzzle>.generate(
      _sizes.length,
      (i) => PuzzleGenerator(random: Random(baseSeed + i * 97)).generate(
        id: 9000 + i,
        size: _sizes[i],
        allowSingleCell: false,
        requireLogical: true,
      ),
    );
    _controller = _buildController(_stages.first);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_wonAll) setState(() => _elapsedSec++);
    });
  }

  GameController _buildController(Puzzle puzzle) {
    _prevPetsCount = 0;
    _prevMistakes = 0;
    final c = GameController(
      puzzle: puzzle,
      autoCrossEnabled: widget.settings.autoCrossEnabled,
      softMode: widget.settings.softMode,
    );
    c.addListener(_onControllerChanged);
    return c;
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (_controller.pets.length > _prevPetsCount) {
      widget.feedback?.placePetSuccess(
        streak: _controller.streak,
        skinId: widget.settings.activeSkin.id,
      );
    }
    if (_controller.mistakes > _prevMistakes) {
      widget.feedback?.mistakeError();
    }
    _prevPetsCount = _controller.pets.length;
    _prevMistakes = _controller.mistakes;

    if (_controller.status == GameStatus.won && !_advancing && !_wonAll) {
      _advancing = true;
      _handleStageWin();
    }
  }

  void _handleStageWin() {
    _totalScore += _controller.score;
    if (_stageIndex + 1 < _stages.length) {
      widget.feedback?.levelWon();
      Future<void>.delayed(const Duration(milliseconds: 520), () {
        if (!mounted) return;
        _controller.removeListener(_onControllerChanged);
        _controller.dispose();
        setState(() {
          _stageIndex++;
          _advancing = false;
          _controller = _buildController(_stages[_stageIndex]);
        });
      });
    } else {
      widget.feedback?.levelWon();
      widget.settings.recordMarathonCompleted(totalScoreEarned: _totalScore);
      setState(() => _wonAll = true);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  String _fmt(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          body: Stack(
            children: <Widget>[
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                      child: Column(
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Container(
                                width: 42,
                                height: 42,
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
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Кошачий экспресс',
                                      style: TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w900,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Этап ${_stageIndex + 1} из ${_sizes.length} • +90 🐾',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: theme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.surface,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: AppTheme.subtleShadow,
                                ),
                                child: Text(
                                  _fmt(_elapsedSec),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: theme.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              for (var i = 0; i < _sizes.length; i++) ...<Widget>[
                                if (i > 0)
                                  Container(
                                    width: 24,
                                    height: 3,
                                    color: i <= _stageIndex
                                        ? theme.accent
                                        : theme.textSecondary.withValues(
                                            alpha: 0.22,
                                          ),
                                  ),
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: i < _stageIndex || _wonAll
                                        ? const Color(0xFF5D9E4E)
                                        : (i == _stageIndex
                                              ? theme.accent
                                              : theme.surfaceSoft),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      i < _stageIndex || _wonAll
                                          ? '✓'
                                          : '${_sizes[i]}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: i <= _stageIndex || _wonAll
                                            ? Colors.white
                                            : theme.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: Center(
                              child: PuzzleBoard(
                                puzzle: _controller.puzzle,
                                pets: _controller.pets,
                                crosses: _controller.crosses,
                                wrongCrosses: _controller.wrongCrosses,
                                notes: _controller.notes,
                                skin: widget.settings.activeSkin,
                                colorTheme: theme,
                                boardEpoch: _stageIndex,
                                errorCell: _controller.errorCell,
                                errorPulseId: _controller.errorPulseId,
                                conflictCells: _controller.conflictCells,
                                hintTarget: _controller.activeHint?.target,
                                hintKind: _controller.activeHint?.kind,
                                hintHighlightCells:
                                    _controller.activeHint?.highlightCells ??
                                    const <CellCoord>{},
                                ceramicTiles:
                                    widget.settings.tileStyle == 'ceramic',
                                onSingleTap: (c) {
                                  final ok = _controller.toggleCross(c);
                                  if (ok) widget.feedback?.tapCross();
                                  return ok;
                                },
                                onDoubleTap: (c, {required revertLastCrossToggle}) {
                                  _controller.togglePet(
                                    c,
                                    revertLastCrossToggle:
                                        revertLastCrossToggle,
                                  );
                                },
                                onSwipeStart: _controller.beginSwipe,
                                onSwipeUpdate: _controller.updateSwipe,
                                onSwipeEnd: _controller.endSwipe,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_wonAll) ...<Widget>[
                const IgnorePointer(child: ConfettiOverlay()),
                Container(
                  color: Colors.black.withValues(alpha: 0.42),
                  alignment: Alignment.center,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 28),
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        AnimatedPetHead(
                          skin: widget.settings.activeSkin,
                          size: 112,
                          happyOnMount: true,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Экспресс пройден!',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: theme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Время ${_fmt(_elapsedSec)} • +$_totalScore очк. • +90 🐾',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: theme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: theme.accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text(
                              'Ура! В меню',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
