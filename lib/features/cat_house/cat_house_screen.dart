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
import 'room_ambient_overlay.dart';
import 'room_shop_sheet.dart';

class _HouseCatSpriteSet {
  const _HouseCatSpriteSet({
    required this.walkA,
    this.walkB,
    this.strut,
    this.stroll,
    this.crouch,
    required this.hop,
    required this.sit,
    required this.sleep,
  });

  final String walkA;
  final String? walkB;
  final String? strut;
  final String? stroll;
  final String? crouch;
  final String hop;
  final String sit;
  final String sleep;

  List<String> get allAssets => <String>[
    walkA,
    ?walkB,
    ?strut,
    ?stroll,
    ?crouch,
    hop,
    sit,
    sleep,
  ];

  static const _HouseCatSpriteSet tuxedo = _HouseCatSpriteSet(
    walkA: 'assets/icons/house_tuxedo_walk_a.png',
    walkB: 'assets/icons/house_tuxedo_walk_b.png',
    strut: 'assets/icons/house_tuxedo_strut.png',
    hop: 'assets/icons/house_tuxedo_hop.png',
    sit: 'assets/icons/house_tuxedo_sit.png',
    sleep: 'assets/icons/house_tuxedo_sleep.png',
  );

  static const _HouseCatSpriteSet apricot = _HouseCatSpriteSet(
    walkA: 'assets/icons/house_apricot_walk_a.png',
    walkB: 'assets/icons/house_apricot_walk_b.png',
    strut: 'assets/icons/house_apricot_strut.png',
    stroll: 'assets/icons/house_apricot_stroll.png',
    crouch: 'assets/icons/house_apricot_crouch.png',
    hop: 'assets/icons/house_apricot_hop.png',
    sit: 'assets/icons/house_apricot_sit.png',
    sleep: 'assets/icons/house_apricot_sleep.png',
  );

  static const _HouseCatSpriteSet calico = _HouseCatSpriteSet(
    walkA: 'assets/icons/house_calico_walk_a.png',
    walkB: 'assets/icons/house_calico_walk_b.png',
    strut: 'assets/icons/house_calico_strut.png',
    stroll: 'assets/icons/house_calico_stroll.png',
    crouch: 'assets/icons/house_calico_crouch.png',
    hop: 'assets/icons/house_calico_hop.png',
    sit: 'assets/icons/house_calico_sit.png',
    sleep: 'assets/icons/house_calico_sleep.png',
  );

  static const _HouseCatSpriteSet british = _HouseCatSpriteSet(
    walkA: 'assets/icons/house_british_walk_a.png',
    walkB: 'assets/icons/house_british_walk_b.png',
    strut: 'assets/icons/house_british_strut.png',
    stroll: 'assets/icons/house_british_stroll.png',
    crouch: 'assets/icons/house_british_crouch.png',
    hop: 'assets/icons/house_british_hop.png',
    sit: 'assets/icons/house_british_sit.png',
    sleep: 'assets/icons/house_british_sleep.png',
  );

  static _HouseCatSpriteSet? forSkinId(String id) => switch (id) {
    'cat' => tuxedo,
    'ginger_cat' => apricot,
    'calico' => calico,
    'british' => british,
    _ => null,
  };
}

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
  bool facingRight = true;
  bool isMoving = false;
  double walkPhase = 0; // advances smoothly while walking
  double hop = 0; // smooth 0..1 upward jump height
  double hopVel = 0;
  int hearts = 0;
  String? bubble;
}

class _FloorShadowPainter extends CustomPainter {
  const _FloorShadowPainter({
    required this.widthFactor,
    required this.opacity,
  });

  final double widthFactor;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: size.width * widthFactor,
        height: size.height,
      ),
      Paint()..color = const Color(0xFF4E362C).withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(covariant _FloorShadowPainter old) =>
      old.widthFactor != widthFactor || old.opacity != opacity;
}

class _LaserOverlayPainter extends CustomPainter {
  _LaserOverlayPainter({required this.dot, required this.trail});

  final Offset? dot;
  final List<Offset> trail;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < trail.length; i++) {
      final alpha = (i + 1) / (trail.length + 1) * 0.45;
      final r = 2.0 + (i / trail.length) * 4.0;
      canvas.drawCircle(
        trail[i],
        r,
        Paint()..color = const Color(0xFFFF2E4D).withValues(alpha: alpha),
      );
    }
    if (dot != null) {
      // Soft outer red glow.
      canvas.drawCircle(
        dot!,
        16,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFF2E4D).withValues(alpha: 0.72),
              const Color(0xFFFF2E4D).withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: dot!, radius: 16)),
      );
      // Bright hot laser core.
      canvas.drawCircle(
        dot!,
        5.2,
        Paint()..color = const Color(0xFFFFF2F4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LaserOverlayPainter old) =>
      old.dot != dot || old.trail.length != trail.length;
}

/// Interactive living **Кото-дом**: roaming pets with AI behaviors (sleeping
/// on the bed, playing with yarn physics, chasing the laser pointer, watching
/// the aquarium), daily gift box, feeding treats, petting with hearts & voice!
class CatHouseScreen extends StatefulWidget {
  const CatHouseScreen({
    super.key,
    required this.settings,
    this.feedback,
    this.embedded = false,
  });

  final AppSettingsController settings;
  final FeedbackService? feedback;
  final bool embedded;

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

  // Smooth yarn ball physics (offset relative to w*0.22).
  double _yarnOffsetX = 0;
  double _yarnVx = 0;
  double _roomWidth = 360;
  double _roomHeight = 420;

  // Interactive laser pointer & nap mode state!
  bool _laserMode = false;
  bool _sleepMode = false;
  Offset? _laserPos;
  Offset? _callMarker;
  final List<Offset> _laserTrail = <Offset>[];

  static const List<String> _purrQuotes = <String>[
    '♥',
    'Мрр…',
    'Мяу!',
    'Ещё!',
    'Люблю!',
    'Пррр!',
  ];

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
    _motionTimer = Timer.periodic(const Duration(milliseconds: 32), (_) {
      _tickPhysics();
    });
    _aiTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_sleepMode && (!_laserMode || _laserPos == null)) {
        _pickNextBehavior();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final bg in const <String>[
      'assets/icons/room_day.jpg',
      'assets/icons/room_night.jpg',
      'assets/icons/room_sunset.jpg',
      'assets/icons/room_snow.jpg',
      'assets/icons/room_rain.jpg',
      'assets/icons/room_sakura.jpg',
      'assets/icons/furn_basket.png',
      'assets/icons/furn_tent.png',
      'assets/icons/furn_tower.png',
      'assets/icons/furn_bowls.png',
      'assets/icons/furn_aquarium.png',
      'assets/icons/furn_fireplace.png',
      'assets/icons/furn_fountain.png',
      'assets/icons/furn_sakura_bowl.png',
      'assets/icons/furn_box.png',
      'assets/icons/furn_pillow.png',
      'assets/icons/furn_royal.png',
      'assets/icons/furn_monstera.png',
    ]) {
      precacheImage(AssetImage(bg), context);
    }
    for (final p in _pets) {
      final set = _HouseCatSpriteSet.forSkinId(p.skin.id);
      if (set != null) {
        for (final asset in set.allAssets) {
          precacheImage(AssetImage(asset), context);
        }
      }
    }
  }

  void _initPets() {
    final active = widget.settings.activeSkin;
    final roommates = <PetSkin>[];
    if (!active.isRandomMix) {
      roommates.add(active);
    } else {
      roommates.addAll(PetSkins.handDrawnCats);
    }
    for (final s in PetSkins.all) {
      if (roommates.length >= 4) break;
      if (!roommates.any((r) => r.id == s.id)) {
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

  void _tickPhysics() {
    if (!mounted) return;
    var dirty = false;

    // 1. Yarn ball rolling physics with friction & soft wall bounces.
    if (_yarnVx.abs() > 0.25) {
      _yarnOffsetX += _yarnVx;
      _yarnVx *= 0.93;
      final minOff = -(0.22 * _roomWidth - 34);
      final maxOff = 0.78 * _roomWidth - 34;
      if (_yarnOffsetX < minOff) {
        _yarnOffsetX = minOff;
        _yarnVx = -_yarnVx * 0.65;
      } else if (_yarnOffsetX > maxOff) {
        _yarnOffsetX = maxOff;
        _yarnVx = -_yarnVx * 0.65;
      }
      dirty = true;
    }

    // 2. Smooth pet movement + walk cycle + gravity hop physics.
    final chasingLaser = _laserMode && _laserPos != null;
    for (final p in _pets) {
      final speed = chasingLaser ? 0.095 : 0.038;
      final dx = p.targetX - p.x;
      final dy = p.targetY - p.y;
      final dist = sqrt(dx * dx + dy * dy);
      if (dist > 0.008) {
        if (dx.abs() > 0.006) p.facingRight = dx >= 0;
        p.x += dx * speed;
        p.y += dy * speed;
        p.isMoving = true;
        // Stride speed scales gently with actual movement speed!
        p.walkPhase += (chasingLaser ? 0.28 : 0.14) + dist * 0.12;
        dirty = true;
      } else if (p.isMoving) {
        p.isMoving = false;
        dirty = true;
      }
      if (p.hop > 0 || p.hopVel > 0) {
        p.hop += p.hopVel;
        p.hopVel -= 0.022; // gentle cozy gravity
        if (p.hop <= 0) {
          p.hop = 0;
          p.hopVel = 0;
        }
        dirty = true;
      }
    }

    // 3. Laser trail fade.
    if (_laserPos == null && _laserTrail.isNotEmpty) {
      _laserTrail.removeAt(0);
      dirty = true;
    }

    if (dirty) setState(() {});
  }

  void _pickNextBehavior() {
    if (!mounted || _pets.isEmpty) return;
    final p = _pets[_rng.nextInt(_pets.length)];
    final roll = _rng.nextDouble();
    setState(() {
      if (roll < 0.25) {
        p.sleeping = true;
        p.targetX = 0.76 + (_rng.nextDouble() - 0.5) * 0.06;
        p.targetY = 0.67;
        p.bubble = 'Zzz';
      } else if (roll < 0.45 &&
          widget.settings.isToyEquipped('toy_aquarium')) {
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
    final quote = _purrQuotes[_rng.nextInt(_purrQuotes.length)];
    setState(() {
      _sleepMode = false;
      p.sleeping = false;
      p.hopVel = 0.19; // springs cleanly UP from floor anchor!
      p.hearts++;
      p.bubble = quote;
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
      if (mounted && p.bubble == quote) setState(() => p.bubble = null);
    });
  }

  void _toggleSleepMode() {
    widget.feedback?.uiPop();
    setState(() {
      _sleepMode = !_sleepMode;
      _laserMode = false;
      _laserPos = null;
      _callMarker = null;
      if (_sleepMode) {
        _nightLampOn = true;
        _statusToast = 'Тихий час… Котики уснули калачиком 🌙';
        for (var i = 0; i < _pets.length; i++) {
          _pets[i].sleeping = true;
          _pets[i].targetX = 0.24 + i * 0.17;
          _pets[i].targetY = 0.72 + (i.isEven ? 0.0 : 0.07);
          _pets[i].bubble = 'Zzz';
        }
      } else {
        _statusToast = 'Доброе утро! Пора играть!';
        for (final p in _pets) {
          p.sleeping = false;
          p.hopVel = 0.16;
          p.bubble = 'Мяу!';
        }
      }
    });
  }

  void _feedPets() {
    widget.feedback?.placePetSuccess(
      streak: 4,
      skinId: widget.settings.activeSkin.id,
    );
    widget.settings.boostPetMood(10);
    setState(() {
      _sleepMode = false;
      _laserMode = false;
      _laserPos = null;
      _callMarker = null;
      _statusToast = 'Ням-ням! Все питомцы сытые (+10% настроение)';
      for (var i = 0; i < _pets.length; i++) {
        _pets[i].sleeping = false;
        _pets[i].targetX = 0.30 + (i % 2) * 0.12;
        _pets[i].targetY = 0.72 + (i ~/ 2) * 0.07;
        _pets[i].hopVel = 0.17;
        _pets[i].bubble = i.isEven ? '♥' : 'Ням!';
      }
    });
  }

  void _updateLaser(Offset local) {
    final nx = (local.dx / _roomWidth).clamp(0.10, 0.90);
    final ny = (local.dy / _roomHeight).clamp(0.64, 0.88);
    setState(() {
      _laserPos = local;
      _laserTrail.add(local);
      if (_laserTrail.length > 10) _laserTrail.removeAt(0);
      for (var i = 0; i < _pets.length; i++) {
        final p = _pets[i];
        p.sleeping = false;
        // Slight offset per pet so they playfully crowd around the dot.
        p.targetX = (nx + (i - 1.5) * 0.045).clamp(0.10, 0.90);
        p.targetY = (ny + (i.isEven ? -0.01 : 0.025)).clamp(0.64, 0.88);
        if (p.bubble != '✨') p.bubble = '✨';
        if (p.hop == 0 && _rng.nextDouble() < 0.06) p.hopVel = 0.13;
      }
    });
  }

  void _handleRoomTapUp(Offset local) {
    // 1. Tapping upper window toggles cozy night lamp.
    if (local.dy < _roomHeight * 0.45) {
      setState(() => _nightLampOn = !_nightLampOn);
      widget.feedback?.uiPop();
      return;
    }

    // 2. Only kick/roll the yarn ball if tapping NEAR the ball itself!
    if (widget.settings.isToyEquipped('toy_yarn')) {
      final imgRect = RoomAmbientOverlayPainter.coverRect(
        Size(_roomWidth, _roomHeight),
      );
      final yarnCenter = Offset(
        (_roomWidth * 0.22 + _yarnOffsetX).clamp(28.0, _roomWidth - 28.0),
        imgRect.top + imgRect.height * 0.73,
      );
      if ((local - yarnCenter).distance <= 48) {
        widget.feedback?.uiPop();
        // Roll away from where the user tapped (smooth velocity, zero teleport!).
        final pushDir = local.dx > yarnCenter.dx ? -1.0 : 1.0;
        final kick = (8.0 + _rng.nextDouble() * 5.0) * pushDir;
        setState(() {
          _yarnVx = kick;
          if (_pets.isNotEmpty) {
            final chaser = _pets.first;
            chaser.sleeping = false;
            chaser.hopVel = 0.15;
            chaser.bubble = '✨';
            final predictedX =
                (_roomWidth * 0.22 + _yarnOffsetX + kick * 8) / _roomWidth;
            chaser.targetX = predictedX.clamp(0.14, 0.86);
            chaser.targetY = 0.75;
          }
          _statusToast = 'Клубочек покатился!';
        });
        return;
      }
    }

    // 3. Tapping anywhere on the floor gently calls the nearest cats over!
    if (local.dy >= _roomHeight * 0.60) {
      widget.feedback?.uiPop();
      final nx = (local.dx / _roomWidth).clamp(0.14, 0.86);
      final ny = (local.dy / _roomHeight).clamp(0.67, 0.86);
      final marker = Offset(local.dx, local.dy);
      setState(() {
        _sleepMode = false;
        _callMarker = marker;
        final sorted = List<_RoamingPet>.of(_pets)
          ..sort(
            (a, b) => ((a.x - nx).abs() + (a.y - ny).abs()).compareTo(
              (b.x - nx).abs() + (b.y - ny).abs(),
            ),
          );
        final callers = sorted.take(2).toList();
        for (var i = 0; i < callers.length; i++) {
          final p = callers[i];
          p.sleeping = false;
          p.targetX = (nx + (i == 0 ? -0.05 : 0.05)).clamp(0.14, 0.86);
          p.targetY = (ny + (i == 0 ? 0.0 : 0.03)).clamp(0.67, 0.86);
          p.bubble = '?';
          if (p.hop == 0) p.hopVel = 0.12;
        }
      });
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        if (mounted && _callMarker == marker) {
          setState(() => _callMarker = null);
        }
      });
    }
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
                              if (!widget.embedded) ...<Widget>[
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: const BoxDecoration(
                                    color: AppColors.surface,
                                    shape: BoxShape.circle,
                                    boxShadow: AppTheme.softShadow,
                                  ),
                                  child: IconButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                    icon: const Icon(
                                      Icons.arrow_back_rounded,
                                      color: AppColors.iconPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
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
                                      _laserMode
                                          ? 'Водите пальцем — котики охотятся за лазером!'
                                          : 'Настроение: $mood% • Уют: ${widget.settings.ownedRoomItems.length}/${CatHouseCatalog.all.length}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: _laserMode
                                            ? const Color(0xFFE0314D)
                                            : theme.textSecondary,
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
                                  _roomWidth = constraints.maxWidth;
                                  _roomHeight = constraints.maxHeight;
                                  final w = _roomWidth;
                                  final h = _roomHeight;
                                  final windowId = widget.settings
                                      .equippedItemFor(RoomSlot.window);
                                  final rugId = widget.settings
                                      .equippedItemFor(RoomSlot.rug);
                                  final bedId = widget.settings
                                      .equippedItemFor(RoomSlot.bed);
                                  final activeToys =
                                      widget.settings.equippedToys;
                                  final plantId = widget.settings
                                      .equippedItemFor(RoomSlot.plant);
                                  final bowlId = widget.settings
                                      .equippedItemFor(RoomSlot.bowl);
                                  final showNightRoom =
                                      _sleepMode || !_nightLampOn;
                                  final dayRoomAsset = switch (windowId) {
                                    'win_sunset' => 'assets/icons/room_sunset.jpg',
                                    'win_snow' => 'assets/icons/room_snow.jpg',
                                    'win_rain' => 'assets/icons/room_rain.jpg',
                                    'win_sakura' => 'assets/icons/room_sakura.jpg',
                                    _ => 'assets/icons/room_day.jpg',
                                  };
                                  final activeRoomAsset = showNightRoom
                                      ? 'assets/icons/room_night.jpg'
                                      : dayRoomAsset;
                                  final imgRect =
                                      RoomAmbientOverlayPainter.coverRect(
                                        Size(w, h),
                                      );

                                  return GestureDetector(
                                    onTapUp: _laserMode
                                        ? null
                                        : (d) =>
                                              _handleRoomTapUp(d.localPosition),
                                    onPanStart: _laserMode
                                        ? (d) => _updateLaser(d.localPosition)
                                        : null,
                                    onPanUpdate: _laserMode
                                        ? (d) => _updateLaser(d.localPosition)
                                        : null,
                                    onPanEnd: _laserMode
                                        ? (_) => setState(() {
                                            _laserPos = null;
                                            for (final p in _pets) {
                                              if (p.bubble == '✨') {
                                                p.bubble = '♥';
                                              }
                                            }
                                            widget.settings.boostPetMood(6);
                                          })
                                        : null,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: <Widget>[
                                        // 1. Hand-painted watercolor room with smooth crossfade across all seasons & night!
                                        AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 480,
                                          ),
                                          child: SizedBox.expand(
                                            key: ValueKey<String>(
                                              activeRoomAsset,
                                            ),
                                            child: Image.asset(
                                              activeRoomAsset,
                                              fit: BoxFit.cover,
                                              gaplessPlayback: true,
                                            ),
                                          ),
                                        ),
                                        // 2. Live rugs, fairy lights, fireplace glow, butterfly, mouse & yarn!
                                        AnimatedBuilder(
                                          animation: _ambient,
                                          builder: (_, _) => CustomPaint(
                                            size: Size(w, h),
                                            painter: RoomAmbientOverlayPainter(
                                              t: _ambient.value,
                                              rugId: rugId,
                                              plantId: plantId,
                                              activeToys: activeToys,
                                              yarnOffsetX: _yarnOffsetX,
                                            ),
                                          ),
                                        ),
                                        // 3. Hand-drawn watercolor furniture PNGs (zero primitive shapes!)
                                        if (activeToys.contains('toy_tower'))
                                          Positioned(
                                            left: imgRect.left +
                                                imgRect.width * 0.015,
                                            top: imgRect.top +
                                                imgRect.height * 0.39,
                                            width: imgRect.width * 0.25,
                                            child: IgnorePointer(
                                              child: Image.asset(
                                                'assets/icons/furn_tower.png',
                                                fit: BoxFit.contain,
                                                gaplessPlayback: true,
                                              ),
                                            ),
                                          ),
                                        if (activeToys.contains('toy_aquarium'))
                                          Positioned(
                                            left: imgRect.left +
                                                imgRect.width *
                                                    (activeToys.contains(
                                                          'toy_tower',
                                                        )
                                                        ? 0.25
                                                        : 0.03),
                                            top: imgRect.top +
                                                imgRect.height * 0.48,
                                            width: imgRect.width * 0.21,
                                            child: IgnorePointer(
                                              child: Image.asset(
                                                'assets/icons/furn_aquarium.png',
                                                fit: BoxFit.contain,
                                                gaplessPlayback: true,
                                              ),
                                            ),
                                          ),
                                        if (plantId == 'plant_fireplace')
                                          Positioned(
                                            left: imgRect.left +
                                                imgRect.width * 0.39,
                                            top: imgRect.top +
                                                imgRect.height * 0.44,
                                            width: imgRect.width * 0.23,
                                            child: IgnorePointer(
                                              child: Image.asset(
                                                'assets/icons/furn_fireplace.png',
                                                fit: BoxFit.contain,
                                                gaplessPlayback: true,
                                              ),
                                            ),
                                          )
                                        else if (plantId == 'plant_monstera')
                                          Positioned(
                                            left: imgRect.left +
                                                imgRect.width * 0.41,
                                            top: imgRect.top +
                                                imgRect.height * 0.47,
                                            width: imgRect.width * 0.20,
                                            child: IgnorePointer(
                                              child: Image.asset(
                                                'assets/icons/furn_monstera.png',
                                                fit: BoxFit.contain,
                                                gaplessPlayback: true,
                                              ),
                                            ),
                                          ),
                                        Positioned(
                                          left: imgRect.left +
                                              imgRect.width *
                                                  (bedId == 'bed_tent'
                                                      ? 0.69
                                                      : 0.70),
                                          top: imgRect.top +
                                              imgRect.height *
                                                  (bedId == 'bed_tent'
                                                      ? 0.44
                                                      : 0.56),
                                          width: imgRect.width *
                                              (bedId == 'bed_tent'
                                                  ? 0.29
                                                  : 0.26),
                                          child: IgnorePointer(
                                            child: Image.asset(
                                              switch (bedId) {
                                                'bed_tent' =>
                                                  'assets/icons/furn_tent.png',
                                                'bed_basket' =>
                                                  'assets/icons/furn_basket.png',
                                                'bed_pillow' =>
                                                  'assets/icons/furn_pillow.png',
                                                'bed_royal' =>
                                                  'assets/icons/furn_royal.png',
                                                _ =>
                                                  'assets/icons/furn_box.png',
                                              },
                                              fit: BoxFit.contain,
                                              gaplessPlayback: true,
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          left: imgRect.left +
                                              imgRect.width * 0.145,
                                          top: imgRect.top +
                                              imgRect.height *
                                                  (bowlId == 'bowl_fountain'
                                                      ? 0.605
                                                      : 0.635),
                                          width: imgRect.width *
                                              (bowlId == 'bowl_basic'
                                                  ? 0.22
                                                  : 0.16),
                                          child: IgnorePointer(
                                            child: Image.asset(
                                              switch (bowlId) {
                                                'bowl_fountain' =>
                                                  'assets/icons/furn_fountain.png',
                                                'bowl_sakura' =>
                                                  'assets/icons/furn_sakura_bowl.png',
                                                _ =>
                                                  'assets/icons/furn_bowls.png',
                                              },
                                              fit: BoxFit.contain,
                                              gaplessPlayback: true,
                                            ),
                                          ),
                                        ),
                                        if (_callMarker != null)
                                          Positioned(
                                            left: _callMarker!.dx - 16,
                                            top: _callMarker!.dy - 10,
                                            child: IgnorePointer(
                                              child: TweenAnimationBuilder<double>(
                                                key: ValueKey<Offset>(_callMarker!),
                                                tween: Tween<double>(begin: 0.4, end: 1.4),
                                                duration: const Duration(milliseconds: 650),
                                                builder: (_, s, _) => Opacity(
                                                  opacity: (1.4 - s).clamp(0.0, 0.8),
                                                  child: Transform.scale(
                                                    scale: s,
                                                    child: Container(
                                                      width: 32,
                                                      height: 18,
                                                      decoration: BoxDecoration(
                                                        borderRadius: BorderRadius.circular(999),
                                                        border: Border.all(
                                                          color: const Color(0xFFFFF4C2),
                                                          width: 2.5,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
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
                                        // Depth-sorted roaming pets (full hand-drawn
                                        // sprites where available, clean rounded
                                        // animated heads elsewhere — zero creepy
                                        // primitive bodies!).
                                        for (final p in List<_RoamingPet>.of(_pets)
                                          ..sort((a, b) => a.y.compareTo(b.y)))
                                          _buildRoomPet(p, w, h),
                                        // Glowing laser dot overlay on top!
                                        if (_laserMode)
                                          IgnorePointer(
                                            child: CustomPaint(
                                              size: Size(w, h),
                                              painter: _LaserOverlayPainter(
                                                dot: _laserPos,
                                                trail: _laserTrail,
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
                                      vertical: 12,
                                    ),
                                    side: const BorderSide(
                                      color: Color(0xFFDE9537),
                                      width: 1.8,
                                    ),
                                    foregroundColor: theme.textPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: _feedPets,
                                  icon: const Icon(
                                    Icons.restaurant_rounded,
                                    size: 18,
                                    color: Color(0xFFDE9537),
                                  ),
                                  label: const Text(
                                    'Еда',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    backgroundColor: _laserMode
                                        ? const Color(0xFFE0314D)
                                        : const Color(0xFFFDE4E8),
                                    foregroundColor: _laserMode
                                        ? Colors.white
                                        : const Color(0xFFC92A43),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: () {
                                    widget.feedback?.uiPop();
                                    setState(() {
                                      _laserMode = !_laserMode;
                                      if (!_laserMode) {
                                        _laserPos = null;
                                        _laserTrail.clear();
                                      } else {
                                        _statusToast =
                                            'Лазер включён! Водите пальцем по комнате 🔴';
                                      }
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.flare_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Лазер',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: _toggleSleepMode,
                                tooltip: _sleepMode ? 'Разбудить' : 'Тихий час',
                                style: IconButton.styleFrom(
                                  backgroundColor: _sleepMode
                                      ? const Color(0xFF5C528A)
                                      : const Color(0xFFEDE6FA),
                                  foregroundColor: _sleepMode
                                      ? Colors.white
                                      : const Color(0xFF5C528A),
                                  minimumSize: const Size(44, 44),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: Icon(
                                  _sleepMode
                                      ? Icons.wb_sunny_rounded
                                      : Icons.bedtime_rounded,
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    backgroundColor: const Color(0xFFDE9537),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: () async {
                                    final beforeOwned =
                                        widget.settings.ownedRoomItems.length;
                                    await RoomShopSheet.show(
                                      context,
                                      widget.settings,
                                      feedback: widget.feedback,
                                    );
                                    if (!mounted) return;
                                    if (widget.settings.ownedRoomItems.length >
                                        beforeOwned) {
                                      setState(() {
                                        _showConfetti = true;
                                        for (final p in _pets) {
                                          p.sleeping = false;
                                          p.hopVel = 0.19;
                                          p.bubble = '♥';
                                        }
                                        _statusToast =
                                            'Обновка установлена! Котики в восторге!';
                                      });
                                      Future<void>.delayed(
                                        const Duration(seconds: 2),
                                        () {
                                          if (mounted) {
                                            setState(
                                              () => _showConfetti = false,
                                            );
                                          }
                                        },
                                      );
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.storefront_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Магазин',
                                    style: TextStyle(
                                      fontSize: 13,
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

  Widget _buildRoomPet(_RoamingPet p, double w, double h) {
    final spriteSet = _HouseCatSpriteSet.forSkinId(p.skin.id);
    final chasingLaser = _laserMode && _laserPos != null;
    final boxW = spriteSet != null ? 104.0 : 68.0;
    final boxH = spriteSet != null ? 104.0 : 68.0;
    final lift = p.hop * 42.0;
    final shadowFactor = (1.0 - p.hop * 0.45).clamp(0.45, 1.0);
    final shadowOpacity = (0.18 - p.hop * 0.08).clamp(0.06, 0.20);

    return Positioned(
      left: p.x * w - boxW / 2,
      top: p.y * h - boxH + 14,
      child: GestureDetector(
        onTap: _laserMode ? null : () => _petOne(p),
        behavior: HitTestBehavior.translucent,
        child: SizedBox(
          width: boxW,
          height: boxH,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: <Widget>[
              // Soft floor shadow anchored to ground even while hopping!
              Positioned(
                bottom: 2,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: Size(spriteSet != null ? 72 : 48, 12),
                    painter: _FloorShadowPainter(
                      widthFactor:
                          (p.sleeping ? 1.08 : 0.92) * shadowFactor,
                      opacity: shadowOpacity,
                    ),
                  ),
                ),
              ),
              // Pet body / sprite with smooth alive motion.
              AnimatedBuilder(
                animation: _ambient,
                builder: (_, _) {
                  final phase = _ambient.value * 2 * pi + p.seed * 0.7;
                  final double bobY;
                  final double tilt;
                  final double scaleX;
                  final double scaleY;

                  if (p.sleeping) {
                    final purr = sin(phase) * 0.036;
                    bobY = 0;
                    tilt = 0;
                    scaleX = 1.0 + purr * 0.55;
                    scaleY = 1.0 - purr;
                  } else if (p.isMoving) {
                    bobY = -sin(p.walkPhase * 1.4).abs() *
                        (chasingLaser ? 6.0 : 3.4);
                    tilt = sin(p.walkPhase * 0.7) *
                        (chasingLaser ? 0.06 : 0.038);
                    final stretch = sin(p.walkPhase * 1.4) * 0.028;
                    scaleX = 1.0 - stretch * 0.6;
                    scaleY = 1.0 + stretch;
                  } else if (chasingLaser &&
                      !p.isMoving &&
                      spriteSet?.crouch != null) {
                    // Cute playful butt-wiggle crouch locking onto the laser!
                    bobY = 0;
                    tilt = sin(phase * 5.0) * 0.032;
                    scaleX = 1.0 + sin(phase * 5.0) * 0.028;
                    scaleY = 1.0 - sin(phase * 5.0) * 0.024;
                  } else {
                    final breath = sin(phase * 1.5) * 0.028;
                    bobY = 0;
                    tilt = sin(phase * 0.75) * 0.026;
                    scaleX = 1.0 - breath * 0.55;
                    scaleY = 1.0 + breath;
                  }

                  Widget visual;
                  if (spriteSet != null) {
                    final String asset;
                    if (p.sleeping) {
                      asset = spriteSet.sleep;
                    } else if (p.hop > 0.025 ||
                        (chasingLaser && p.isMoving)) {
                      asset = spriteSet.hop;
                    } else if (chasingLaser &&
                        !p.isMoving &&
                        spriteSet.crouch != null) {
                      asset = spriteSet.crouch!;
                    } else if (p.isMoving) {
                      if (spriteSet.walkB != null && spriteSet.strut != null) {
                        // Smooth 4-beat stroll: walkA -> walkB -> strut -> stroll/walkB!
                        final beat = (p.walkPhase / 1.25).floor().abs() % 4;
                        asset = switch (beat) {
                          0 => spriteSet.walkA,
                          1 => spriteSet.walkB!,
                          2 => spriteSet.strut!,
                          _ => spriteSet.stroll ?? spriteSet.walkB!,
                        };
                      } else {
                        // Single-stride sheet: lively bouncy walkA gait!
                        asset = spriteSet.walkA;
                      }
                    } else {
                      asset = spriteSet.sit;
                    }
                    visual = Image.asset(
                      asset,
                      width: 98,
                      height: 98,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    );
                  } else {
                    // Clean rounded animated head until full sprite sheet arrives.
                    visual = Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: AnimatedPetHead(
                        skin: p.skin,
                        size: p.sleeping ? 52 : 58,
                        seed: p.seed,
                        useBoardHead: true,
                      ),
                    );
                  }

                  return Transform.translate(
                    offset: Offset(0, -lift + bobY),
                    child: Transform.flip(
                      flipX: !p.facingRight,
                      child: Transform.rotate(
                        alignment: Alignment.bottomCenter,
                        angle: tilt,
                        child: Transform.scale(
                          alignment: Alignment.bottomCenter,
                          scaleX: scaleX,
                          scaleY: scaleY,
                          child: visual,
                        ),
                      ),
                    ),
                  );
                },
              ),
              if (p.bubble != null)
                Positioned(
                  top: (spriteSet != null ? 4 : -8) - lift,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: AppTheme.subtleShadow,
                    ),
                    child: Text(
                      p.bubble!,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFD85B7B),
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
