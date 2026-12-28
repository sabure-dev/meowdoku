import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/pets/animated_pet_head.dart';
import '../../core/pets/pet_skin.dart';
import '../game/presentation/widgets/confetti_overlay.dart';
import '../settings/app_settings_controller.dart';
import 'cat_house_catalog.dart';
import 'cat_room_painter.dart';
import 'room_shop_sheet.dart';

class _RoamingPet {
  _RoamingPet({
    required this.skin,
    required this.x,
    required this.y,
    required this.targetX,
    required this.targetY,
    required this.seed,
  });

  final PetSkin skin;
  double x; // normalized 0.14..0.86
  double y; // normalized 0.66..0.86
  double targetX;
  double targetY;
  final int seed;
  bool sleeping = false;
  double hop = 0;
  int hearts = 0;
  String? bubble;
}

/// Interactive living **Кото-дом**: roaming pets with AI behaviors (sleeping
/// on the bed, playing with yarn, watching the aquarium), daily gift box,
/// feeding treats, petting with voice sounds & hearts, and a full decor shop!
class CatHouseScreen extends StatefulWidget {
  const CatHouseScreen({
    super.key,
    required this.settings,
    this.feedback,
  });

  final AppSettingsController settings;
  final FeedbackService? feedback;

  @override
  State<CatHouseScreen> createState() => _CatHouseScreenState();
}

class _CatHouseScreenState extends State<CatHouseScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambient;
  final Random _rng = Random();
  final List<_RoamingPet> _pets = <_RoamingPet>[];
  Timer? _aiTimer;
  Timer? _motionTimer;

  double _yarnOffsetX = 0;
  bool _nightLampOn = true;
  bool _showConfetti = false;
  int _pettingBonusCount = 0;
  String? _statusToast;

  @override
  void initState() {
    super.initState();
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _initPets();
    _motionTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      _tickMotion();
    });
    _aiTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _pickNextBehavior();
    });
  }

  void _initPets() {
    final active = widget.settings.activeSkin;
    final roommates = <PetSkin>[active];
    for (final s in PetSkins.all) {
      if (roommates.length >= 4) break;
      if (s.id != active.id && widget.settings.isSkinUnlocked(s.id)) {
        roommates.add(s);
      }
    }
    _pets.clear();
    for (var i = 0; i < roommates.length; i++) {
      final startX = 0.24 + i * 0.18;
      final startY = 0.72 + (i.isEven ? 0.03 : 0.09);
      _pets.add(
        _RoamingPet(
          skin: roommates[i],
          x: startX,
          y: startY,
          targetX: startX,
          targetY: startY,
          seed: i * 17 + 3,
        ),
      );
    }
  }

  void _tickMotion() {
    if (!mounted) return;
    var dirty = false;
    for (final p in _pets) {
      final dx = p.targetX - p.x;
      final dy = p.targetY - p.y;
      if (dx.abs() > 0.005 || dy.abs() > 0.005) {
        p.x += dx * 0.045;
        p.y += dy * 0.045;
        dirty = true;
      }
      if (p.hop > 0.01) {
        p.hop = max(0.0, p.hop - 0.08);
        dirty = true;
      }
    }
    if (dirty) setState(() {});
  }

  void _pickNextBehavior() {
    if (!mounted || _pets.isEmpty) return;
    final p = _pets[_rng.nextInt(_pets.length)];
    final roll = _rng.nextDouble();
    setState(() {
      if (roll < 0.25) {
        // Curl up on the bed!
        p.sleeping = true;
        p.targetX = 0.76 + (_rng.nextDouble() - 0.5) * 0.06;
        p.targetY = 0.67;
        p.bubble = 'Zzz';
      } else if (roll < 0.45 &&
          widget.settings.equippedItemFor(RoomSlot.toy) == 'toy_aquarium') {
        // Watch the swimming fish!
        p.sleeping = false;
        p.targetX = 0.20 + (_rng.nextDouble() - 0.5) * 0.06;
        p.targetY = 0.67;
        p.bubble = '🐟';
      } else {
        p.sleeping = false;
        p.targetX = 0.16 + _rng.nextDouble() * 0.68;
        p.targetY = 0.69 + _rng.nextDouble() * 0.14;
        p.bubble = null;
      }
    });
  }

  void _petOne(_RoamingPet p) {
    setState(() {
      p.sleeping = false;
      p.hop = 1.0;
      p.hearts++;
      p.bubble = '♥';
      _pettingBonusCount++;
      _statusToast = '${p.skin.displayName} мурчит от радости!';
    });
    widget.feedback?.placePetSuccess(
      streak: (p.hearts % 6) + 1,
      skinId: p.skin.id,
    );
    widget.settings.boostPetMood(4);
    if (_pettingBonusCount == 5) {
      widget.settings.addPaws(5);
      _statusToast = 'Бонус за ласку: +5 🐾 лапок!';
    }
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted && p.bubble == '♥') setState(() => p.bubble = null);
    });
  }

  void _feedPets() {
    widget.feedback?.placePetSuccess(
      streak: 4,
      skinId: widget.settings.activeSkin.id,
    );
    widget.settings.boostPetMood(10);
    setState(() {
      _statusToast = 'Ням-ням! Все питомцы сытые и довольные (+10% настроение)';
      for (var i = 0; i < _pets.length; i++) {
        _pets[i].sleeping = false;
        _pets[i].targetX = 0.30 + (i % 2) * 0.10;
        _pets[i].targetY = 0.72 + (i ~/ 2) * 0.07;
        _pets[i].hop = 0.85;
        _pets[i].bubble = '♥';
      }
    });
  }

  void _rollYarn() {
    widget.feedback?.tapCross();
    setState(() {
      _yarnOffsetX = (_rng.nextDouble() - 0.3) * 140;
      if (_pets.isNotEmpty) {
        final chaser = _pets.first;
        chaser.sleeping = false;
        chaser.targetX = (0.22 + _yarnOffsetX / 360).clamp(0.14, 0.84);
        chaser.targetY = 0.75;
        chaser.hop = 0.9;
        chaser.bubble = '✨';
      }
    });
  }

  Future<void> _claimGift() async {
    final ok = await widget.settings.claimDailyRoomGift();
    if (!ok || !mounted) return;
    widget.feedback?.levelWon();
    setState(() {
      _showConfetti = true;
      _statusToast = 'Ежедневный подарок: +25 🐾 лапок!';
    });
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showConfetti = false);
    });
  }

  @override
  void dispose() {
    _ambient.dispose();
    _aiTimer?.cancel();
    _motionTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final theme = widget.settings.activeTheme;
        final canGift = widget.settings.canClaimDailyRoomGift;
        final mood = widget.settings.petMood;

        return Scaffold(
          body: Stack(
            children: <Widget>[
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: AppColors.surface,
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
                                      'Кото-дом',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Настроение: $mood% ❤️',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: theme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEBC2),
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: AppTheme.subtleShadow,
                                ),
                                child: Text(
                                  '🐾 ${widget.settings.paws}',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFB36E18),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final w = constraints.maxWidth;
                                  final h = constraints.maxHeight;
                                  return GestureDetector(
                                    onTapUp: (details) {
                                      // Tapping upper window toggles cozy night lamp.
                                      if (details.localPosition.dy < h * 0.45) {
                                        setState(
                                          () => _nightLampOn = !_nightLampOn,
                                        );
                                        widget.feedback?.tapCross();
                                      } else if (widget.settings
                                              .equippedItemFor(RoomSlot.toy) ==
                                          'toy_yarn') {
                                        _rollYarn();
                                      }
                                    },
                                    child: Stack(
                                      children: <Widget>[
                                        AnimatedBuilder(
                                          animation: _ambient,
                                          builder: (_, _) => CustomPaint(
                                            size: Size(w, h),
                                            painter: CatRoomPainter(
                                              t: _ambient.value,
                                              windowId: widget.settings
                                                  .equippedItemFor(
                                                    RoomSlot.window,
                                                  ),
                                              rugId: widget.settings
                                                  .equippedItemFor(RoomSlot.rug),
                                              bedId: widget.settings
                                                  .equippedItemFor(RoomSlot.bed),
                                              toyId: widget.settings
                                                  .equippedItemFor(RoomSlot.toy),
                                              plantId: widget.settings
                                                  .equippedItemFor(
                                                    RoomSlot.plant,
                                                  ),
                                              bowlId: widget.settings
                                                  .equippedItemFor(
                                                    RoomSlot.bowl,
                                                  ),
                                              yarnOffsetX: _yarnOffsetX,
                                              nightLampOn: _nightLampOn,
                                              fountainBoost: 0,
                                            ),
                                          ),
                                        ),
                                        // Daily gift box!
                                        if (canGift)
                                          Positioned(
                                            left: w * 0.46,
                                            top: h * 0.56,
                                            child: GestureDetector(
                                              onTap: _claimGift,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFFFE590),
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                  boxShadow: AppTheme.softShadow,
                                                  border: Border.all(
                                                    color: const Color(
                                                      0xFFDE9537,
                                                    ),
                                                    width: 2.2,
                                                  ),
                                                ),
                                                child: const Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: <Widget>[
                                                    Icon(
                                                      Icons.card_giftcard_rounded,
                                                      color: Color(0xFFC85D32),
                                                      size: 26,
                                                    ),
                                                    Text(
                                                      '+25 🐾',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        color: Color(0xFFB36E18),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        // Roaming living pets!
                                        for (final p in _pets)
                                          Positioned(
                                            left: p.x * w - 32,
                                            top: p.y * h - 38 - p.hop * 28,
                                            child: GestureDetector(
                                              onTap: () => _petOne(p),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: <Widget>[
                                                  if (p.bubble != null)
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: Colors.white
                                                            .withValues(
                                                              alpha: 0.92,
                                                            ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              999,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        p.bubble!,
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color:
                                                              Color(0xFFD85B7B),
                                                        ),
                                                      ),
                                                    ),
                                                  SizedBox(
                                                    width: 64,
                                                    height: 64,
                                                    child: AnimatedPetHead(
                                                      skin: p.skin,
                                                      seed: p.seed,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        if (_statusToast != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              _statusToast!,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: theme.textSecondary,
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                    side: const BorderSide(
                                      color: Color(0xFFDE9537),
                                      width: 1.8,
                                    ),
                                    foregroundColor: theme.textPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  onPressed: _feedPets,
                                  icon: const Icon(
                                    Icons.restaurant_rounded,
                                    color: Color(0xFFDE9537),
                                  ),
                                  label: const Text(
                                    'Покормить',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                    backgroundColor: const Color(0xFFDE9537),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  onPressed: () => RoomShopSheet.show(
                                    context,
                                    widget.settings,
                                    feedback: widget.feedback,
                                  ),
                                  icon: const Icon(Icons.storefront_rounded),
                                  label: const Text(
                                    'Магазин',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_showConfetti) const IgnorePointer(child: ConfettiOverlay()),
            ],
          ),
        );
      },
    );
  }
}
