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
  bool facingRight = true;
  double hop = 0; // smooth 0..1 upward jump height
  double hopVel = 0;
  int hearts = 0;
  String? bubble;
}

class _PetBodyPainter extends CustomPainter {
  _PetBodyPainter({
    required this.furColor,
    required this.sleeping,
    required this.walkPhase,
  });

  final Color furColor;
  final bool sleeping;
  final double walkPhase;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    // Soft floor contact shadow!
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height - 4),
        width: sleeping ? 50 : 40,
        height: 11,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.16),
    );

    if (sleeping) {
      // Curled-up cozy sleeping loaf body.
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, size.height - 14), width: 46, height: 22),
        Paint()..color = furColor,
      );
      // Tucked tail.
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx + 12, size.height - 14), width: 22, height: 14),
        -0.3,
        2.2,
        false,
        Paint()
          ..color = Color.lerp(furColor, Colors.brown, 0.25)!
          ..strokeWidth = 5.5
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      return;
    }

    // Gentle swaying tail behind body.
    final tailSway = sin(walkPhase * 2 * pi) * 7;
    final tail = Path()
      ..moveTo(cx + 12, size.height - 14)
      ..quadraticBezierTo(
        cx + 26 + tailSway,
        size.height - 26,
        cx + 20 + tailSway * 1.2,
        size.height - 34,
      );
    canvas.drawPath(
      tail,
      Paint()
        ..color = Color.lerp(furColor, Colors.brown, 0.2)!
        ..strokeWidth = 6.2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Chubby rounded sitting/walking torso.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height - 17),
        width: 34,
        height: 26,
      ),
      Paint()..color = furColor,
    );
    // Soft cream belly patch.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height - 16),
        width: 18,
        height: 15,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
    // Tiny cute animated paws!
    final step = sin(walkPhase * 2 * pi) * 2.5;
    final pawPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - 8, size.height - 6 + step),
        width: 10,
        height: 7,
      ),
      pawPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + 8, size.height - 6 - step),
        width: 10,
        height: 7,
      ),
      pawPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PetBodyPainter old) =>
      old.sleeping != sleeping ||
      old.walkPhase != walkPhase ||
      old.furColor != furColor;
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

  // Interactive laser pointer state!
  bool _laserMode = false;
  Offset? _laserPos;
  final List<Offset> _laserTrail = <Offset>[];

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
      if (!_laserMode || _laserPos == null) _pickNextBehavior();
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

    // 2. Smooth pet movement + gravity hop physics (never snaps downward!).
    for (final p in _pets) {
      final speed = _laserMode && _laserPos != null ? 0.095 : 0.038;
      final dx = p.targetX - p.x;
      final dy = p.targetY - p.y;
      if (dx.abs() > 0.004 || dy.abs() > 0.004) {
        if (dx.abs() > 0.008) p.facingRight = dx >= 0;
        p.x += dx * speed;
        p.y += dy * speed;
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
    setState(() {
      p.sleeping = false;
      p.hopVel = 0.19; // springs cleanly UP from floor anchor!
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
      _laserMode = false;
      _laserPos = null;
      _statusToast = 'Ням-ням! Все питомцы сытые (+10% настроение)';
      for (var i = 0; i < _pets.length; i++) {
        _pets[i].sleeping = false;
        _pets[i].targetX = 0.30 + (i % 2) * 0.10;
        _pets[i].targetY = 0.72 + (i ~/ 2) * 0.07;
        _pets[i].hopVel = 0.16;
        _pets[i].bubble = '♥';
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
      final floorY = _roomHeight * 0.62;
      final yarnCenter = Offset(
        (_roomWidth * 0.22 + _yarnOffsetX).clamp(32.0, _roomWidth - 32.0),
        floorY + 34,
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
      }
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
                                          ? 'Водите пальцем — питомцы бегут за лазером!'
                                          : 'Настроение: $mood% ❤️',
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
                                              activeToys:
                                                  widget.settings.equippedToys,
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
                                        // Roaming pets with full bodies, paws,
                                        // swaying tails, floor shadows & bubbles
                                        // anchored cleanly in a Stack!
                                        for (final p in _pets)
                                          Positioned(
                                            left: p.x * w - 34,
                                            top: p.y * h - 46 - p.hop * 42,
                                            child: GestureDetector(
                                              onTap: _laserMode
                                                  ? null
                                                  : () => _petOne(p),
                                              child: SizedBox(
                                                width: 68,
                                                height: 76,
                                                child: Stack(
                                                  clipBehavior: Clip.none,
                                                  alignment: Alignment.topCenter,
                                                  children: <Widget>[
                                                    Positioned(
                                                      bottom: 0,
                                                      child: AnimatedBuilder(
                                                        animation: _ambient,
                                                        builder: (_, _) =>
                                                            CustomPaint(
                                                              size: const Size(
                                                                64,
                                                                40,
                                                              ),
                                                              painter: _PetBodyPainter(
                                                                furColor: switch (p
                                                                    .skin
                                                                    .id) {
                                                                  'ginger_cat' =>
                                                                    const Color(
                                                                      0xFFF2A44D,
                                                                    ),
                                                                  'calico' =>
                                                                    const Color(
                                                                      0xFFE3B994,
                                                                    ),
                                                                  'british' =>
                                                                    const Color(
                                                                      0xFF838A96,
                                                                    ),
                                                                  'corgi' =>
                                                                    const Color(
                                                                      0xFFE4A25E,
                                                                    ),
                                                                  'bunny' =>
                                                                    const Color(
                                                                      0xFFF4EDE6,
                                                                    ),
                                                                  'capybara' =>
                                                                    const Color(
                                                                      0xFFB57C4C,
                                                                    ),
                                                                  'fox' =>
                                                                    const Color(
                                                                      0xFFEA7C38,
                                                                    ),
                                                                  'panda' =>
                                                                    const Color(
                                                                      0xFF3E3642,
                                                                    ),
                                                                  'owl' =>
                                                                    const Color(
                                                                      0xFF9E775E,
                                                                    ),
                                                                  _ =>
                                                                    const Color(
                                                                      0xFF47404E,
                                                                    ),
                                                                },
                                                                sleeping:
                                                                    p.sleeping,
                                                                walkPhase:
                                                                    _ambient
                                                                        .value +
                                                                    p.seed *
                                                                        0.17,
                                                              ),
                                                            ),
                                                      ),
                                                    ),
                                                    Positioned(
                                                      top: p.sleeping ? 12 : 2,
                                                      child: SizedBox(
                                                        width: 56,
                                                        height: 56,
                                                        child: Transform.flip(
                                                          flipX: !p.facingRight,
                                                          child: AnimatedPetHead(
                                                            skin: p.skin,
                                                            size: 56,
                                                            seed: p.seed,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    if (p.bubble != null)
                                                      Positioned(
                                                        top: -18,
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 7,
                                                                vertical: 2,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: Colors.white
                                                                .withValues(
                                                                  alpha: 0.94,
                                                                ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  999,
                                                                ),
                                                            boxShadow: AppTheme
                                                                .subtleShadow,
                                                          ),
                                                          child: Text(
                                                            p.bubble!,
                                                            style:
                                                                const TextStyle(
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w800,
                                                                  color: Color(
                                                                    0xFFD85B7B,
                                                                  ),
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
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
                                        _statusToast =
                                            'Обновка установлена! Питомцы в восторге!';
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
}
