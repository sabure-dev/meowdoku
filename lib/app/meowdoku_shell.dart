import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/feedback/feedback_service.dart';
import '../features/cat_house/cat_house_screen.dart';
import '../features/game/domain/domain.dart';
import '../features/game/presentation/game_screen.dart';
import '../features/home/home_screen.dart';
import '../features/levels/level_repository.dart';
import '../features/levels/levels_screen.dart';
import '../features/multiplayer/local_demo_multiplayer_repository.dart';
import '../features/multiplayer/multiplayer_repository.dart';
import '../features/multiplayer/multiplayer_service.dart';
import '../features/multiplayer/presentation/multiplayer_hub_screen.dart';
import '../features/settings/app_settings_controller.dart';
import '../features/star_battle/star_battle_levels_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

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

class _MeowdokuShellState extends State<MeowdokuShell>
    with WidgetsBindingObserver {
  final AppSettingsController _settings = AppSettingsController();
  final FeedbackService _feedback = FeedbackService();
  final Random _random = Random();

  List<Puzzle> _levels = const <Puzzle>[];
  MultiplayerRepository _mpRepo = LocalDemoMultiplayerRepository();
  bool _loading = true;
  bool _directLaunchActive = false;
  int _tabIndex = 0; // 0 = Игра, 1 = Кото-дом, 2 = Онлайн

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settings.setPlatformBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
    _settings.addListener(_syncFeedback);
    _bootstrap();
  }

  @override
  void didChangePlatformBrightness() {
    _settings.setPlatformBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _feedback.handleLifecycle(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.removeListener(_syncFeedback);
    _feedback.dispose();
    _settings.dispose();
    super.dispose();
  }

  void _syncFeedback() {
    _feedback.syncSettings(
      soundEnabled: _settings.soundEnabled,
      musicEnabled: _settings.musicEnabled,
      hapticsEnabled: _settings.hapticsEnabled,
      sfxVolume: _settings.sfxVolume,
      musicVolume: _settings.musicVolume,
    );
  }

  Future<void> _bootstrap() async {
    try {
      await _settings.loadFromStorage();
    } catch (_) {
      // Storage unavailable (e.g., restricted browser context) — use defaults.
    }
    final levels = await widget.repository.loadCampaign();
    final mpRepo = await MultiplayerService.create();
    if (!mounted) return;
    _syncFeedback();
    setState(() {
      _levels = levels;
      _mpRepo = mpRepo;
      _directLaunchActive = _settings.skipHomeToGame && levels.isNotEmpty;
      _loading = false;
    });
    if (_settings.musicEnabled) {
      _feedback.ensureMusicPlaying();
    }
  }

  int _lastLevelIndex() {
    if (_levels.isEmpty) return 0;
    final idx = _levels.indexWhere((p) => p.id == _settings.lastLevelId);
    return idx >= 0 ? idx : 0;
  }

  void _openLevel(BuildContext navContext, int index) {
    final clamped = index.clamp(0, _levels.length - 1);
    _settings.setLastLevelId(_levels[clamped].id);
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          levels: _levels,
          initialIndex: clamped,
          settings: _settings,
          feedback: _feedback,
        ),
      ),
    );
  }

  void _openContinue(BuildContext navContext) {
    if (_levels.isEmpty) return;
    _openLevel(navContext, _lastLevelIndex());
  }

  void _openLevels(BuildContext navContext) {
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => LevelsScreen(
          levels: _levels,
          settings: _settings,
          onSelectLevel: (index) {
            Navigator.of(navContext).pop();
            _openLevel(navContext, index);
          },
        ),
      ),
    );
  }

  void _openRandom(BuildContext navContext) {
    if (_levels.isEmpty) return;
    // Pick a real uncompleted level from the 1,000-level campaign catalog
    // (or any level if all 1,000 are done) so its real #ID is displayed and
    // beating it counts directly toward campaign progress!
    final uncompletedIndices = <int>[
      for (var i = 0; i < _levels.length; i++)
        if (!_settings.isLevelCompleted(_levels[i].id)) i,
    ];
    final pickedIndex = uncompletedIndices.isNotEmpty
        ? uncompletedIndices[_random.nextInt(uncompletedIndices.length)]
        : _random.nextInt(_levels.length);
    _openLevel(navContext, pickedIndex);
  }

  void _openDaily(BuildContext navContext) {
    final puzzle = DailyChallenge.forDate(DateTime.now());
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          initialPuzzle: puzzle,
          isDailyMode: true,
          settings: _settings,
          feedback: _feedback,
        ),
      ),
    );
  }

  void _openStarBattle(BuildContext navContext) {
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => StarBattleLevelsScreen(
          settings: _settings,
          feedback: _feedback,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settings,
      builder: (context, _) {
        final theme = _settings.activeTheme;
        return MaterialApp(
          title: 'Meowdoku',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(theme),
          home: Builder(
            builder: (navContext) {
              if (_loading) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.iconPrimary,
                    ),
                  ),
                );
              }
              if (_directLaunchActive) {
                return GameScreen(
                  levels: _levels,
                  initialIndex: _lastLevelIndex(),
                  settings: _settings,
                  feedback: _feedback,
                  onOpenMenu: () =>
                      setState(() => _directLaunchActive = false),
                );
              }
              final tabBody = switch (_tabIndex) {
                1 => CatHouseScreen(
                  settings: _settings,
                  feedback: _feedback,
                  embedded: true,
                ),
                2 => MultiplayerHubScreen(
                  repository: _mpRepo,
                  settings: _settings,
                  campaignLevels: _levels,
                  feedback: _feedback,
                ),
                _ => HomeScreen(
                  settings: _settings,
                  totalLevels: _levels.length,
                  onContinue: () => _openContinue(navContext),
                  onOpenLevels: () => _openLevels(navContext),
                  onPlayRandom: () => _openRandom(navContext),
                  onOpenDaily: () => _openDaily(navContext),
                  onOpenStarBattle: () => _openStarBattle(navContext),
                ),
              };
              return Scaffold(
                body: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: KeyedSubtree(
                    key: ValueKey<int>(_tabIndex),
                    child: tabBody,
                  ),
                ),
                bottomNavigationBar: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: NavigationBar(
                        height: 62,
                        backgroundColor: theme.surface,
                        indicatorColor: theme.accent.withValues(alpha: 0.16),
                        selectedIndex: _tabIndex,
                        onDestinationSelected: (i) {
                          _feedback.tapCross();
                          setState(() => _tabIndex = i);
                        },
                        destinations: <NavigationDestination>[
                          NavigationDestination(
                            icon: const Icon(Icons.extension_outlined),
                            selectedIcon: Icon(
                              Icons.extension_rounded,
                              color: theme.accent,
                            ),
                            label: 'Игра',
                          ),
                          NavigationDestination(
                            icon: Badge(
                              isLabelVisible: _settings.canClaimDailyRoomGift,
                              smallSize: 8,
                              backgroundColor: const Color(0xFFFF5A5F),
                              child: const Icon(Icons.cottage_outlined),
                            ),
                            selectedIcon: Icon(
                              Icons.cottage_rounded,
                              color: theme.accent,
                            ),
                            label: 'Кото-дом',
                          ),
                          NavigationDestination(
                            icon: const Icon(Icons.public_outlined),
                            selectedIcon: Icon(
                              Icons.public_rounded,
                              color: theme.accent,
                            ),
                            label: 'Онлайн',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
