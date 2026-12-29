import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/feedback/feedback_service.dart';
import '../game/domain/domain.dart';
import '../game/presentation/widgets/confetti_overlay.dart';
import '../game/presentation/widgets/puzzle_board.dart';
import '../game/state/game_controller.dart';
import '../settings/app_settings_controller.dart';
import 'raid_boss_painter.dart';
import 'raid_models.dart';

/// Playable standalone MVP demo of **Кото-поход** (Squad RPG + Gacha + Meowdoku).
/// Runs strictly in-memory so the player can freely test combat feel, funny
/// bosses, skills, and capsule pulls without affecting campaign progress.
class RaidDemoScreen extends StatefulWidget {
  const RaidDemoScreen({
    super.key,
    required this.settings,
    this.feedback,
  });

  final AppSettingsController settings;
  final FeedbackService? feedback;

  @override
  State<RaidDemoScreen> createState() => _RaidDemoScreenState();
}

class _RaidDemoScreenState extends State<RaidDemoScreen>
    with TickerProviderStateMixin {
  final Random _rng = Random();

  late final AnimationController _bossIdle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  late final AnimationController _bossHit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );

  late final List<Puzzle> _puzzles;
  late GameController _controller;

  int _bossIndex = 0;
  int _bossHp = 0;
  int _playerHp = 3;
  bool _shieldActive = true;
  bool _bossDefeated = false;
  bool _playerLost = false;
  bool _wonAll = false;
  int _demoTickets = 3;
  int _combo = 0;
  int _prevPets = 0;
  int _prevMistakes = 0;
  int _prevRegionsDone = 0;
  int _lastAttackerIdx = -1;
  int _pullCounter = 0;
  String? _floatingText;
  Color _floatingColor = const Color(0xFFD85B7B);
  int _floatingId = 0;

  // In-memory star ranks (`1★..5★`) for the 4 starter cats.
  final Map<String, int> _stars = <String, int>{
    'tuxedo': 1,
    'apricot': 1,
    'calico': 1,
    'british': 1,
  };

  RaidBoss get _boss => RaidCatalog.bosses[_bossIndex];

  @override
  void initState() {
    super.initState();
    final seed = DateTime.now().millisecondsSinceEpoch;
    _puzzles = List<Puzzle>.generate(
      RaidCatalog.bosses.length,
      (i) => PuzzleGenerator(random: Random(seed + i * 131)).generate(
        id: 8800 + i,
        size: RaidCatalog.bosses[i].boardSize,
        allowSingleCell: false,
        requireLogical: true,
      ),
    );
    _startBoss(0, resetHp: true);
  }

  void _startBoss(int index, {bool resetHp = false}) {
    if (index > 0 || resetHp) {
      try {
        _controller.removeListener(_onControllerChanged);
        _controller.dispose();
      } catch (_) {}
    }
    _bossIndex = index;
    _bossHp = RaidCatalog.bosses[index].maxHp;
    _bossDefeated = false;
    _playerLost = false;
    if (resetHp) _playerHp = 3;
    _shieldActive = true; // Британец refreshes his belly-shield every battle!
    _combo = 0;
    _prevPets = 0;
    _prevMistakes = 0;
    _prevRegionsDone = 0;
    _lastAttackerIdx = -1;

    _controller = GameController(
      puzzle: _puzzles[index],
      autoCrossEnabled: widget.settings.autoCrossEnabled,
      softMode: true, // Battle screen owns HP, shield & healing!
    )..addListener(_onControllerChanged);
    if (mounted) setState(() {});
  }

  int _completedRegionsCount() {
    final p = _controller.puzzle;
    final regionWithPet = <int>{};
    for (final c in _controller.pets) {
      regionWithPet.add(p.regionAt(c.row, c.col));
    }
    return regionWithPet.length;
  }

  void _showFloat(String text, Color color) {
    setState(() {
      _floatingText = text;
      _floatingColor = color;
      _floatingId++;
    });
  }

  void _onControllerChanged() {
    if (!mounted || _bossDefeated || _playerLost) return;

    final petsNow = _controller.pets.length;
    final mistakesNow = _controller.mistakes;
    final regionsNow = _completedRegionsCount();

    if (petsNow > _prevPets) {
      _combo++;
      final idx = (_lastAttackerIdx + 1) % RaidCatalog.heroes.length;
      final hero = RaidCatalog.heroes[idx];
      final star = _stars[hero.id] ?? 1;
      final starMult = 1.0 + (star - 1) * 0.22;
      var dmg = (hero.baseAttack * starMult).round();
      var label = '-$dmg!';
      var color = hero.accent;

      // Котик crit bonus!
      if (hero.id == 'tuxedo' && _combo >= 2 && _rng.nextDouble() < 0.45) {
        dmg *= 2;
        label = 'КРИТ -$dmg!';
        color = const Color(0xFFD84315);
      } else if (hero.id == 'apricot' && _combo >= 2) {
        // Рыжик combo passive!
        dmg = (dmg * 1.4).round();
        label = 'КОМБО -$dmg!';
        color = const Color(0xFFE07A3C);
      }

      // Bonus burst for finishing a color region!
      if (regionsNow > _prevRegionsDone) {
        final bonus = 16 + (_stars['calico'] ?? 1) * 4;
        dmg += bonus;
        if (_playerHp < 3) {
          _playerHp++;
          label = 'РЕГИОН -$dmg · +1 🐟';
          color = const Color(0xFF40916C);
        } else {
          label = 'РЕГИОН -$dmg!';
          color = const Color(0xFF8B5CF6);
        }
      }

      _lastAttackerIdx = idx;
      _bossHp = max(1, _bossHp - dmg);
      _bossHit.forward(from: 0);
      _showFloat(label, color);
      widget.feedback?.placePetSuccess(
        streak: _combo,
        skinId: widget.settings.activeSkin.id,
      );
      setState(() {});
    }

    if (mistakesNow > _prevMistakes) {
      _combo = 0;
      if (_shieldActive) {
        _shieldActive = false;
        _showFloat('БЛОК! 🛡', const Color(0xFF3A7CA5));
        widget.feedback?.uiPop();
      } else {
        _playerHp = max(0, _playerHp - 1);
        _showFloat('ОЙ! -1 🐟', AppColors.danger);
        widget.feedback?.mistakeError();
        if (_playerHp == 0) {
          _playerLost = true;
        }
      }
      setState(() {});
    }

    _prevPets = petsNow;
    _prevMistakes = mistakesNow;
    _prevRegionsDone = regionsNow;

    if (_controller.status == GameStatus.won && !_bossDefeated) {
      _bossDefeated = true;
      _bossHp = 0;
      _demoTickets += 1;
      _bossHit.forward(from: 0);
      _showFloat('КОШАЧИЙ ЗАЛП!', const Color(0xFFE09F1F));
      widget.feedback?.levelWon();
      if (_bossIndex + 1 >= RaidCatalog.bosses.length) {
        _wonAll = true;
      }
      setState(() {});
    }
  }

  Future<void> _openGachaModal() async {
    final theme = widget.settings.activeTheme;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.textSecondary.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Волшебная корзинка (Демо)',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3CC),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '🎫 $_demoTickets',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF9C6B00),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Демо-крутка прокачивает звёзды отряда (+22% к урону за ★). Реальные лапки не тратятся!',
                style: TextStyle(fontSize: 12.5, color: theme.textSecondary),
              ),
              const SizedBox(height: 14),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.38,
                children: <Widget>[
                  for (final h in RaidCatalog.heroes)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: h.rarity.bg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: h.rarity.color.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Image.asset(h.asset, width: 46, height: 46),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  h.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: theme.textPrimary,
                                  ),
                                ),
                                Text(
                                  '★' * (_stars[h.id] ?? 1),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFE09F1F),
                                  ),
                                ),
                                Text(
                                  h.skillTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: h.rarity.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: const Color(0xFFE09F1F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _demoTickets <= 0
                      ? null
                      : () async {
                          _pullCounter++;
                          final hero = _rollHero();
                          final prev = _stars[hero.id] ?? 1;
                          final next = min(5, prev + 1);
                          setState(() {
                            _demoTickets--;
                            _stars[hero.id] = next;
                          });
                          setSheet(() {});
                          widget.feedback?.levelWon();
                          if (ctx.mounted) {
                            await showDialog<void>(
                              context: ctx,
                              builder: (dCtx) => AlertDialog(
                                backgroundColor: hero.rarity.bg,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  side: BorderSide(
                                    color: hero.rarity.color,
                                    width: 2.5,
                                  ),
                                ),
                                title: Center(
                                  child: Text(
                                    hero.rarity.label.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 13,
                                      letterSpacing: 1.2,
                                      fontWeight: FontWeight.w900,
                                      color: hero.rarity.color,
                                    ),
                                  ),
                                ),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    TweenAnimationBuilder<double>(
                                      tween: Tween<double>(begin: 0.4, end: 1),
                                      duration: const Duration(
                                        milliseconds: 420,
                                      ),
                                      curve: Curves.elasticOut,
                                      builder: (_, s, child) => Transform.scale(
                                        scale: s,
                                        child: child,
                                      ),
                                      child: Image.asset(
                                        hero.asset,
                                        width: 110,
                                        height: 110,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      hero.name,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      prev < 5
                                          ? '${'★' * prev} → ${'★' * next}'
                                          : 'МАКС ★★★★★',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFFE09F1F),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${hero.skillTitle}: ${hero.skillDesc}',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ],
                                ),
                                actions: <Widget>[
                                  Center(
                                    child: FilledButton(
                                      onPressed: () =>
                                          Navigator.of(dCtx).pop(),
                                      child: const Text('Ура!'),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: Text(
                    _demoTickets > 0
                        ? 'Крутить корзинку (1 🎫)'
                        : 'Победи босса, чтобы получить 🎫',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  RaidHero _rollHero() {
    // Simple fair gacha weights with guaranteed rare/epic every 5th pull!
    final guaranteedRare = _pullCounter % 5 == 0;
    final roll = _rng.nextDouble();
    if (roll < 0.22) return RaidCatalog.heroes[3]; // British (Epic)
    if (roll < 0.56 || guaranteedRare) {
      return _rng.nextBool() ? RaidCatalog.heroes[1] : RaidCatalog.heroes[2];
    }
    return RaidCatalog.heroes[0]; // Tuxedo (Common)
  }

  @override
  void dispose() {
    _bossIdle.dispose();
    _bossHit.dispose();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final hpFrac = (_bossHp / _boss.maxHp).clamp(0.0, 1.0);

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
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                      child: Column(
                        children: <Widget>[
                          // Top header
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
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Кото-поход · Демо',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Босс ${_bossIndex + 1}/${RaidCatalog.bosses.length}  •  🐟 $_playerHp/3${_shieldActive ? '  🛡' : ''}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: theme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _openGachaModal,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFFFF3CC),
                                  foregroundColor: const Color(0xFF8C5F00),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 8,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.card_giftcard_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  '🎫 $_demoTickets',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // Battle Arena Card with funny boss & 4-cat squad!
                          Container(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: <Color>[_boss.bgTop, _boss.bgBottom],
                              ),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: Column(
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    // Animated funny boss
                                    AnimatedBuilder(
                                      animation: Listenable.merge(<Listenable>[
                                        _bossIdle,
                                        _bossHit,
                                      ]),
                                      builder: (_, _) {
                                        final v = _bossHit.value;
                                        final shakeX =
                                            sin(v * pi * 5) * 8 * (1 - v);
                                        final flash = (1 - v) * (v > 0 ? 1 : 0);
                                        return Transform.translate(
                                          offset: Offset(shakeX, 0),
                                          child: CustomPaint(
                                            size: const Size(92, 86),
                                            painter: RaidBossPainter(
                                              bossId: _boss.id,
                                              t: _bossIdle.value,
                                              defeated: _bossDefeated,
                                              hitFlash: flash,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 10),
                                    // Boss name, HP bar & floating damage text!
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Row(
                                            children: <Widget>[
                                              Expanded(
                                                child: Text(
                                                  '${_boss.name} · ${_boss.title}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w900,
                                                    color: Color(0xFF4E362C),
                                                  ),
                                                ),
                                              ),
                                              if (_floatingText != null)
                                                TweenAnimationBuilder<double>(
                                                  key: ValueKey<int>(
                                                    _floatingId,
                                                  ),
                                                  tween: Tween<double>(
                                                    begin: 1.25,
                                                    end: 1.0,
                                                  ),
                                                  duration: const Duration(
                                                    milliseconds: 280,
                                                  ),
                                                  builder: (_, s, child) =>
                                                      Transform.scale(
                                                        scale: s,
                                                        child: child,
                                                      ),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 7,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: _floatingColor,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            999,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      _floatingText!,
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            _bossDefeated
                                                ? 'Ой, всё! Убегаю…'
                                                : '«${_boss.quip}»',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF6B5347),
                                            ),
                                          ),
                                          const SizedBox(height: 7),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            child: TweenAnimationBuilder<double>(
                                              tween: Tween<double>(end: hpFrac),
                                              duration: const Duration(
                                                milliseconds: 280,
                                              ),
                                              builder: (_, v, _) =>
                                                  LinearProgressIndicator(
                                                    value: v,
                                                    minHeight: 11,
                                                    backgroundColor:
                                                        Colors.white.withValues(
                                                          alpha: 0.72,
                                                        ),
                                                    color: const Color(
                                                      0xFFE05D74,
                                                    ),
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            'HP $_bossHp / ${_boss.maxHp}${_combo >= 2 ? '   •   Комбо ×$_combo 🔥' : ''}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF5A4035),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                // 4-cat squad strip with real watercolor portraits!
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: <Widget>[
                                    for (
                                      var i = 0;
                                      i < RaidCatalog.heroes.length;
                                      i++
                                    )
                                      _SquadChip(
                                        hero: RaidCatalog.heroes[i],
                                        stars:
                                            _stars[RaidCatalog.heroes[i].id] ??
                                            1,
                                        active: i == _lastAttackerIdx,
                                        hasShield:
                                            RaidCatalog.heroes[i].id ==
                                                'british' &&
                                            _shieldActive,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Live Meowdoku board powering the attacks!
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
                                boardEpoch: _bossIndex,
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
                                onDoubleTap:
                                    (c, {required revertLastCrossToggle}) {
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
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              FilledButton.tonalIcon(
                                onPressed: _controller.canUndo
                                    ? _controller.undo
                                    : null,
                                icon: const Icon(Icons.undo_rounded, size: 18),
                                label: const Text('Отмена'),
                              ),
                              const SizedBox(width: 10),
                              FilledButton.tonalIcon(
                                onPressed: () {
                                  final h = _controller.requestHint();
                                  if (h == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Нет доступной подсказки'),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.lightbulb_rounded,
                                  size: 18,
                                ),
                                label: const Text('Подсказка'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_bossDefeated || _playerLost) ...<Widget>[
                if (_bossDefeated)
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
                        Text(
                          _playerLost
                              ? 'Проказник победил!'
                              : (_wonAll
                                    ? 'Все боссы прогнаны!'
                                    : '${_boss.name} побеждён!'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: theme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _playerLost
                              ? 'Попробуем ещё раз — Британец снова прикроет щитом!'
                              : 'Отряд получает +1 🎫 билетик для Волшебной корзинки!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: theme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_bossDefeated)
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _openGachaModal,
                              icon: const Icon(Icons.auto_awesome_rounded),
                              label: Text('Крутить корзинку (🎫 $_demoTickets)'),
                            ),
                          ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () {
                              if (_playerLost) {
                                _startBoss(_bossIndex, resetHp: true);
                              } else if (_wonAll) {
                                _wonAll = false;
                                _startBoss(0, resetHp: true);
                              } else {
                                _startBoss(_bossIndex + 1);
                              }
                            },
                            child: Text(
                              _playerLost
                                  ? 'Реванш'
                                  : (_wonAll
                                        ? 'Пройти демо заново'
                                        : 'Следующий босс →'),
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

class _SquadChip extends StatelessWidget {
  const _SquadChip({
    required this.hero,
    required this.stars,
    required this.active,
    required this.hasShield,
  });

  final RaidHero hero;
  final int stars;
  final bool active;
  final bool hasShield;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: active ? 1.12 : 1.0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.elasticOut,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(6, 4, 6, 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: active ? 0.96 : 0.78),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: active ? hero.accent : hero.rarity.color.withValues(alpha: 0.45),
                width: active ? 2.2 : 1.3,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Image.asset(hero.asset, width: 34, height: 34),
                Text(
                  '★$stars',
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFD89000),
                  ),
                ),
              ],
            ),
          ),
          if (hasShield)
            const Positioned(
              right: -4,
              top: -4,
              child: Text('🛡', style: TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
  }
}
