import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../features/game/domain/domain.dart';
import '../features/game/presentation/game_screen.dart';
import '../features/home/home_screen.dart';
import '../features/levels/level_repository.dart';
import '../features/levels/levels_screen.dart';
import '../features/settings/app_settings_controller.dart';
import 'theme/app_colors.dart';

/// Root shell loading bundled campaign levels and persisted user progress.
class MeowdokuShell extends StatefulWidget {
  const MeowdokuShell({
    super.key,
    this.repository = const LevelRepository(),
  });

  final LevelRepository repository;

  @override
  State<MeowdokuShell> createState() => _MeowdokuShellState();
}

class _MeowdokuShellState extends State<MeowdokuShell> {
  final AppSettingsController _settings = AppSettingsController();
  final PuzzleGenerator _generator = PuzzleGenerator();
  final Random _random = Random();

  List<Puzzle> _levels = const <Puzzle>[];
  bool _loading = true;
  int _randomCounter = 1;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      await _settings.loadFromStorage();
    } catch (_) {
      // Storage unavailable (e.g., restricted browser context) — use defaults.
    }
    final levels = await widget.repository.loadCampaign();
    if (!mounted) return;
    setState(() {
      _levels = levels;
      _loading = false;
    });
  }

  Puzzle _generateRandomPuzzle() {
    final sizes = <int>[6, 7, 8, 9];
    final size = sizes[_random.nextInt(sizes.length)];
    return _generator.generate(
      id: _randomCounter++,
      size: size,
      allowSingleCell: false,
      requireLogical: true,
    );
  }

  void _openLevel(int index) {
    final clamped = index.clamp(0, _levels.length - 1);
    _settings.setLastLevelId(_levels[clamped].id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          levels: _levels,
          initialIndex: clamped,
          settings: _settings,
        ),
      ),
    );
  }

  void _openContinue() {
    if (_levels.isEmpty) return;
    final idx = _levels.indexWhere((p) => p.id == _settings.lastLevelId);
    _openLevel(idx >= 0 ? idx : 0);
  }

  void _openLevels() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LevelsScreen(
          levels: _levels,
          settings: _settings,
          onSelectLevel: (index) {
            Navigator.of(context).pop();
            _openLevel(index);
          },
        ),
      ),
    );
  }

  void _openRandom() {
    final first = _generateRandomPuzzle();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          initialPuzzle: first,
          isRandomMode: true,
          onGenerateNextRandom: _generateRandomPuzzle,
          settings: _settings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.iconPrimary),
        ),
      );
    }
    return HomeScreen(
      settings: _settings,
      totalLevels: _levels.length,
      onContinue: _openContinue,
      onOpenLevels: _openLevels,
      onPlayRandom: _openRandom,
    );
  }
}
