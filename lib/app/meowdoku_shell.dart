import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/feedback/feedback_service.dart';
import '../core/update/app_update_service.dart';
import '../core/update/update_dialog.dart';
import '../features/cat_house/cat_house_screen.dart';
import '../features/game/domain/domain.dart';
import '../features/game/presentation/game_screen.dart';
import '../features/home/home_screen.dart';
import '../features/levels/level_repository.dart';
import '../features/levels/levels_screen.dart';
import '../features/marathon/marathon_screen.dart';
import '../features/multiplayer/local_demo_multiplayer_repository.dart';
import '../features/multiplayer/multiplayer_repository.dart';
import '../features/multiplayer/multiplayer_service.dart';
import '../features/multiplayer/presentation/multiplayer_hub_screen.dart';
import '../features/raid/raid_demo_screen.dart';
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
  bool _updateCheckScheduled = false;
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
      bgmMode: _settings.bgmMode,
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

  void _openLevel(
    BuildContext navContext,
    int index, {
    bool pickRandomNext = false,
  }) {
    final clamped = index.clamp(0, _levels.length - 1);
    _settings.setLastLevelId(_levels[clamped].id);
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          levels: _levels,
          initialIndex: clamped,
          pickRandomNext: pickRandomNext,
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

  void _openMarathon(BuildContext navContext) {
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => MarathonScreen(
          settings: _settings,
          feedback: _feedback,
        ),
      ),
    );
  }

  void _openRaidDemo(BuildContext navContext) {
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => RaidDemoScreen(
          settings: _settings,
          feedback: _feedback,
        ),
      ),
    );
  }

  void _openRandom(BuildContext navContext) {
    if (_levels.isEmpty) return;
    final uncompletedIndices = <int>[
      for (var i = 0; i < _levels.length; i++)
        if (!_settings.isLevelCompleted(_levels[i].id)) i,
    ];
    final pickedIndex = uncompletedIndices.isNotEmpty
        ? uncompletedIndices[_random.nextInt(uncompletedIndices.length)]
        : _random.nextInt(_levels.length);
    _openLevel(navContext, pickedIndex, pickRandomNext: true);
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
              if (!_updateCheckScheduled) {
                _updateCheckScheduled = true;
                WidgetsBinding.instance.addPostFrameCallback((_) async {
                  final release = await AppUpdateService.checkForUpdate(
                    respectSessionOnce: true,
                  );
                  if (release != null && navContext.mounted) {
                    UpdateAvailableDialog.show(
                      navContext,
                      release: release,
                      skin: _settings.activeSkin,
                    );
                  }
                });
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
                  embedded: true,
                ),
                _ => HomeScreen(
                  settings: _settings,
                  totalLevels: _levels.length,
                  onContinue: () => _openContinue(navContext),
                  onOpenLevels: () => _openLevels(navContext),
                  onPlayRandom: () => _openRandom(navContext),
                  onOpenDaily: () => _openDaily(navContext),
                  onOpenStarBattle: () => _openStarBattle(navContext),
                  onOpenMarathon: () => _openMarathon(navContext),
                  onOpenRaidDemo: () => _openRaidDemo(navContext),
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
                bottomNavigationBar: _CozyBottomDock(
                  selectedIndex: _tabIndex,
                  showGiftBadge: _settings.canClaimDailyRoomGift,
                  surface: theme.surface,
                  accent: theme.accent,
                  muted: theme.textSecondary,
                  onSelect: (i) {
                    _feedback.uiPop();
                    setState(() => _tabIndex = i);
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _CozyBottomDock extends StatelessWidget {
  const _CozyBottomDock({
    required this.selectedIndex,
    required this.showGiftBadge,
    required this.surface,
    required this.accent,
    required this.muted,
    required this.onSelect,
  });

  final int selectedIndex;
  final bool showGiftBadge;
  final Color surface;
  final Color accent;
  final Color muted;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const items = <(IconData, IconData, String)>[
      (Icons.extension_outlined, Icons.extension_rounded, 'Игра'),
      (Icons.cottage_outlined, Icons.cottage_rounded, 'Кото-дом'),
      (Icons.public_outlined, Icons.public_rounded, 'Онлайн'),
    ];
    final border = Color.lerp(surface, const Color(0xFF4A2E22), 0.14)!;
    final lip = Color.lerp(surface, const Color(0xFF4A2E22), 0.20)!;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
        child: Container(
          height: 62,
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: border, width: 1.4),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: lip,
                offset: const Offset(0, 3.5),
                blurRadius: 0,
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(i),
                    child: AnimatedScale(
                      scale: selectedIndex == i ? 1.04 : 0.94,
                      duration: const Duration(milliseconds: 140),
                      curve: Curves.easeOutBack,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Stack(
                            clipBehavior: Clip.none,
                            children: <Widget>[
                              Icon(
                                selectedIndex == i ? items[i].$2 : items[i].$1,
                                color: selectedIndex == i ? accent : muted,
                                size: 24,
                              ),
                              if (i == 1 && showGiftBadge)
                                Positioned(
                                  right: -4,
                                  top: -3,
                                  child: Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF5A5F),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: surface,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].$3,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: selectedIndex == i
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: selectedIndex == i ? accent : muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: selectedIndex == i ? 16 : 0,
                            height: 3,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ],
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
