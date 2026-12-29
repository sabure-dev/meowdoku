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
import 'attic_room_view.dart';
import 'cat_accessory_placement.dart';
import 'cat_house_catalog.dart';
import 'cat_house_snapshot.dart';
import 'cat_house_social_service.dart';
import 'cat_roster_sheet.dart';
import 'garden_room_view.dart';
import 'guestbook_sheet.dart';
import 'house_events_catalog.dart';
import 'kitchen_room_view.dart';
import 'rare_visitors_catalog.dart';
import 'room_ambient_overlay.dart';
import 'room_shop_sheet.dart';
import 'visitor_album_sheet.dart';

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
  bool wantsSleep = false;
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
    this.visitFriendId,
    this.visitFriendName,
    this.initialSnapshot,
  });

  final AppSettingsController settings;
  final FeedbackService? feedback;
  final bool embedded;
  final String? visitFriendId;
  final String? visitFriendName;
  final CatHouseSnapshot? initialSnapshot;

  bool get isVisiting => visitFriendId != null;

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

  // Interactive furniture particle bursts, visit mode, rooms, design mode, visitors & parcels!
  final List<RoomFxParticle> _fxParticles = <RoomFxParticle>[];
  CatHouseSnapshot? _visitSnapshot;
  int _visitLikes = 0;
  bool _likedThisVisit = false;
  int _roomTab = 0; // 0 = Гостиная, 1 = Садик
  bool _designMode = false;
  RareVisitorCat? _activeVisitor;
  bool _visitorGreeted = false;
  List<RoomGiftEntry> _pendingGifts = const <RoomGiftEntry>[];
  final List<String> _diary = <String>[];
  final Map<String, Offset> _dragOverrides = <String, Offset>{};

  bool _nightLampOn = true;
  bool _showConfetti = false;
  int _pettingBonusCount = 0;
  String? _statusToast;
  String? _lastPettedFriendCat;

  @override
  void initState() {
    super.initState();
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _initPets();
    if (widget.isVisiting) {
      _visitSnapshot = widget.initialSnapshot ?? const CatHouseSnapshot();
      _visitLikes = _visitSnapshot!.likes;
      _loadFriendRoom();
    } else {
      // Gently keep our shared Supabase room snapshot up-to-date.
      CatHouseSocialService.publishMyRoom(
        CatHouseSnapshot.fromSettings(widget.settings),
      );
      _spawnRareVisitor();
      _loadPendingGifts();
      _appendDiaryEntry();
    }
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
      'assets/icons/furn_cactus.png',
      'assets/icons/furn_flowerbox.png',
      'assets/icons/rug_pink.png',
      'assets/icons/rug_meadow.png',
      'assets/icons/rug_patchwork.png',
      'assets/icons/rug_tartan.png',
      'assets/icons/acc_bow.png',
      'assets/icons/acc_crown.png',
      'assets/icons/acc_daisy.png',
      'assets/icons/room_garden.jpg',
      'assets/icons/room_attic.jpg',
      'assets/icons/room_kitchen.jpg',
      'assets/icons/postcard_attic.jpg',
      'assets/icons/postcard_tea.jpg',
      'assets/icons/postcard_garden.jpg',
      'assets/icons/postcard_friends.jpg',
      'assets/icons/furn_gift_parcel.png',
      'assets/icons/tree_v2_1.png',
      'assets/icons/tree_v2_2.png',
      'assets/icons/tree_v2_3.png',
      'assets/icons/tree_v2_4.png',
      'assets/icons/tree_v2_5.png',
      'assets/icons/tree_v2_6.png',
      'assets/icons/tree_v2_7.png',
      'assets/icons/tree_v2_8.png',
      'assets/icons/garden_watering_can.png',
      'assets/icons/garden_bench.png',
      'assets/icons/attic_moon_lamp.png',
      'assets/icons/attic_cushion.png',
      'assets/icons/attic_globe.png',
      'assets/icons/attic_books.png',
      'assets/icons/kitchen_cake.png',
      'assets/icons/kitchen_breadbox.png',
      'assets/icons/kitchen_toaster.png',
      'assets/icons/kitchen_stool.png',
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
      final minOff = -(0.26 * _roomWidth - 34);
      final maxOff = 0.74 * _roomWidth - 34;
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
      } else {
        if (p.isMoving) {
          p.isMoving = false;
          dirty = true;
        }
        if (p.wantsSleep && !p.sleeping) {
          p.sleeping = true;
          p.bubble = 'Zzz';
          dirty = true;
        }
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

    // 4. Interactive furniture particle bursts (bubbles, sparks, splashes).
    if (_fxParticles.isNotEmpty) {
      for (final pt in _fxParticles) {
        pt.origin = pt.origin.translate(pt.vx, pt.vy);
        if (pt.kind == RoomFxKind.droplet) {
          pt.vy += 0.25;
        } else {
          pt.vx += sin(pt.age * 10 + pt.radius) * 0.14;
        }
        pt.age += 0.038;
      }
      _fxParticles.removeWhere((p) => p.done);
      dirty = true;
    }

    if (dirty) setState(() {});
  }

  Future<void> _loadFriendRoom() async {
    final fid = widget.visitFriendId;
    if (fid == null) return;
    final snap = await CatHouseSocialService.fetchFriendRoom(fid);
    if (!mounted) return;
    setState(() {
      _visitSnapshot = snap;
      _visitLikes = snap.likes;
    });
  }

  Future<void> _loadPendingGifts() async {
    final gifts = await CatHouseSocialService.fetchMyPendingGifts();
    if (!mounted || gifts.isEmpty) return;
    setState(() => _pendingGifts = gifts);
  }

  /// Resolves the live `(leftN, bottomN)` anchor of a draggable furniture item
  /// so cats, FX bursts, and glows ALWAYS follow moved furniture!
  Offset _furnPos(String key, double defLeft, double defBottom) {
    final saved = widget.isVisiting
        ? (_visitSnapshot?.furnitureOffsets ?? const <String, Offset>{})
        : widget.settings.furnitureLayout;
    return _dragOverrides[key] ?? saved[key] ?? Offset(defLeft, defBottom);
  }

  Future<void> _claimParcel(RoomGiftEntry gift) async {
    widget.feedback?.levelWon();
    final isLetter = gift.giftKind == 'letter';
    setState(() {
      _pendingGifts = _pendingGifts.where((g) => g.id != gift.id).toList();
      _showConfetti = true;
      _statusToast = isLetter
          ? 'Письмо от ${gift.senderName}! (+${gift.pawsAmount} 🐾)'
          : 'Посылка от ${gift.senderName}: ${gift.message} (+${gift.pawsAmount} 🐾)';
      _diary.insert(
        0,
        isLetter
            ? 'Письмо от ${gift.senderName}: «${gift.message}»'
            : 'Пришла посылка от ${gift.senderName}: ${gift.message}',
      );
      for (final p in _pets) {
        p.wantsSleep = false;
        p.sleeping = false;
        p.hopVel = 0.20;
        p.bubble = isLetter ? '💌' : '🎁';
      }
    });
    await widget.settings.addPaws(gift.pawsAmount);
    await CatHouseSocialService.claimGiftParcel(gift.id);
    if (isLetter && mounted) {
      await showDialog<void>(
        context: context,
        builder: (dCtx) => AlertDialog(
          backgroundColor: const Color(0xFFFFFAF0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: <Widget>[
              const Icon(Icons.mail_rounded, color: Color(0xFF4FA29A)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Письмо от ${gift.senderName}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF4E362C),
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            gift.message,
            style: const TextStyle(
              fontSize: 15,
              height: 1.4,
              color: Color(0xFF4E362C),
            ),
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(dCtx).pop(),
              child: Text('Спасибо! (+${gift.pawsAmount} 🐾)'),
            ),
          ],
        ),
      );
    }
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showConfetti = false);
    });
  }

  void _spawnRareVisitor() {
    // Only ~5% chance per room visit so rare guests feel truly special!
    if (_rng.nextDouble() > 0.05) {
      _activeVisitor = null;
      return;
    }
    final treeStage = catTreeStageForLevels(
      widget.settings.completedLevels.length,
    );
    final matches = RareVisitorsCatalog.all
        .where(
          (v) => v.isAttractedBy(
            windowId: _curWindowId,
            rugId: _curRugId,
            bowlId: _curBowlId,
            toys: _curToys,
            plants: _curPlants,
            treeStage: treeStage,
          ),
        )
        .toList();
    if (matches.isEmpty) return;
    final rares = matches.where((v) => v.id != 'postman').toList();
    final pool = rares.isNotEmpty && _rng.nextDouble() < 0.72 ? rares : matches;
    _activeVisitor = pool[_rng.nextInt(pool.length)];
    _visitorGreeted = false;
  }

  String _appendDiaryEntry() {
    final names = PetSkins.handDrawnCats
        .map((s) => widget.settings.catNameFor(s))
        .toList();
    final line = HouseEventsCatalog.generateLine(
      rng: _rng,
      catNames: names,
      windowId: _curWindowId,
      toys: _curToys,
      plants: _curPlants,
      treeStage: catTreeStageForLevels(widget.settings.completedLevels.length),
      recentLines: _diary,
    );
    _diary.insert(0, line);
    if (_diary.length > 40) _diary.removeLast();
    return line;
  }

  Future<void> _greetVisitor(RareVisitorCat v) async {
    if (_visitorGreeted) return;
    final quote = v.quotes[_rng.nextInt(v.quotes.length)];
    widget.feedback?.levelWon();
    setState(() {
      _visitorGreeted = true;
      _showConfetti = true;
      _statusToast = '${v.name}: «$quote» (+${v.rewardPaws} 🐾 • ${v.souvenir})';
      _diary.insert(
        0,
        'В гости заглянул(а) ${v.name} и оставил(а) сувенир «${v.souvenir}»!',
      );
    });
    await widget.settings.addPaws(v.rewardPaws);
    await widget.settings.recordVisitorMet(v.id);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showConfetti = false);
    });
  }

  Future<void> _sendFriendLike() async {
    if (_likedThisVisit || widget.visitFriendId == null) return;
    widget.feedback?.placePetSuccess(streak: 5, skinId: widget.settings.activeSkin.id);
    setState(() {
      _likedThisVisit = true;
      _visitLikes++;
      _showConfetti = true;
      _statusToast = 'Вы оставили ♥ и получили +1 🐾 за визит!';
      for (final p in _pets) {
        p.wantsSleep = false;
        p.sleeping = false;
        p.hopVel = 0.18;
        p.bubble = '♥';
      }
    });
    await widget.settings.addPaws(1);
    final note = _lastPettedFriendCat != null
        ? 'оставил(а) ♥ и погладил(а) $_lastPettedFriendCat'
        : 'оставил(а) ♥ твоему домику';
    await CatHouseSocialService.signGuestbook(
      ownerId: widget.visitFriendId!,
      visitorName: widget.settings.profileName,
      visitorSkinId: widget.settings.profileAvatarSkinId,
      message: note,
    );
    final serverLikes = await CatHouseSocialService.likeFriendRoom(
      widget.visitFriendId!,
    );
    if (mounted && serverLikes != null) {
      setState(() => _visitLikes = serverLikes);
    }
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showConfetti = false);
    });
  }

  void _spawnBurst(Offset center, RoomFxKind kind, int count) {
    for (var i = 0; i < count; i++) {
      final vx = (_rng.nextDouble() - 0.5) * (kind == RoomFxKind.droplet ? 4.4 : 2.2);
      final vy = kind == RoomFxKind.droplet
          ? -(2.4 + _rng.nextDouble() * 2.2)
          : -(1.4 + _rng.nextDouble() * 1.9);
      _fxParticles.add(
        RoomFxParticle(
          kind: kind,
          origin: center.translate(
            (_rng.nextDouble() - 0.5) * 26,
            (_rng.nextDouble() - 0.5) * 14,
          ),
          vx: vx,
          vy: vy,
          radius: kind == RoomFxKind.bubble
              ? 4.0 + _rng.nextDouble() * 4.5
              : 2.5 + _rng.nextDouble() * 2.8,
        ),
      );
    }
  }

  String get _curWindowId => widget.isVisiting
      ? (_visitSnapshot?.windowId ?? 'win_sunny')
      : widget.settings.equippedItemFor(RoomSlot.window);
  String get _curRugId => widget.isVisiting
      ? (_visitSnapshot?.rugId ?? 'rug_cream')
      : widget.settings.equippedItemFor(RoomSlot.rug);
  String get _curBedId => widget.isVisiting
      ? (_visitSnapshot?.bedId ?? 'bed_box')
      : widget.settings.equippedItemFor(RoomSlot.bed);
  String get _curBowlId => widget.isVisiting
      ? (_visitSnapshot?.bowlId ?? 'bowl_basic')
      : widget.settings.equippedItemFor(RoomSlot.bowl);
  String get _curAccessoryId => widget.isVisiting
      ? (_visitSnapshot?.accessoryId ?? 'acc_none')
      : widget.settings.equippedItemFor(RoomSlot.accessory);
  String _curCatName(PetSkin skin) => widget.isVisiting
      ? (_visitSnapshot?.catNames[skin.id] ?? skin.displayName)
      : widget.settings.catNameFor(skin);
  String _curCatAccessory(String skinId) {
    if (widget.isVisiting) {
      final a = _visitSnapshot?.catAccessories[skinId] ?? _curAccessoryId;
      return a == 'acc_scarf' ? 'acc_none' : a;
    }
    return widget.settings.catAccessoryFor(skinId);
  }
  Set<String> get _curToys => widget.isVisiting
      ? (_visitSnapshot?.toys ?? const <String>{'toy_yarn'})
      : widget.settings.equippedToys;
  Set<String> get _curPlants => widget.isVisiting
      ? (_visitSnapshot?.plants ?? const <String>{})
      : widget.settings.equippedPlants;

  void _pickNextBehavior() {
    if (!mounted || _pets.isEmpty) return;
    final p = _pets[_rng.nextInt(_pets.length)];
    final roll = _rng.nextDouble();
    final hasTower = _curToys.contains('toy_tower');
    final bedDefL = _curBedId == 'bed_tent' ? 0.720 : 0.722;
    final bedDefB = _curBedId == 'bed_tent' ? 0.742 : 0.736;
    final bedPos = _furnPos('bed', bedDefL, bedDefB);
    final towerPos = _furnPos('tower', 0.012, 0.718);
    final aqDefL = hasTower ? 0.232 : 0.055;
    final aqPos = _furnPos('aquarium', aqDefL, 0.706);

    setState(() {
      if (roll < 0.25) {
        // Trot to the ACTUAL (possibly moved!) bed position first!
        p.wantsSleep = true;
        p.sleeping = false;
        p.targetX = (bedPos.dx + 0.11 + (_rng.nextDouble() - 0.5) * 0.06)
            .clamp(0.12, 0.88);
        p.targetY = (bedPos.dy + 0.01).clamp(0.64, 0.90);
        p.bubble = '🥱';
      } else if (roll < 0.40 && hasTower) {
        // Hop happily right up onto the ACTUAL moved cat tower perch!
        p.wantsSleep = false;
        p.sleeping = false;
        p.targetX = (towerPos.dx + 0.105).clamp(0.10, 0.90);
        p.targetY = (towerPos.dy - 0.248).clamp(0.36, 0.74);
        p.hopVel = 0.16;
        p.bubble = '😸';
      } else if (roll < 0.55 && _curToys.contains('toy_aquarium')) {
        p.wantsSleep = false;
        p.sleeping = false;
        p.targetX = (aqPos.dx + 0.10 + (_rng.nextDouble() - 0.5) * 0.05)
            .clamp(0.12, 0.88);
        p.targetY = (aqPos.dy + 0.035).clamp(0.66, 0.90);
        p.bubble = '🐟';
      } else {
        p.wantsSleep = false;
        p.sleeping = false;
        p.targetX = 0.18 + _rng.nextDouble() * 0.62;
        p.targetY = 0.73 + _rng.nextDouble() * 0.13;
        p.bubble = null;
      }
    });
  }

  void _petOne(_RoamingPet p) {
    final quote = _purrQuotes[_rng.nextInt(_purrQuotes.length)];
    setState(() {
      _sleepMode = false;
      p.wantsSleep = false;
      p.sleeping = false;
      p.hopVel = 0.19; // springs cleanly UP from floor anchor!
      p.hearts++;
      p.bubble = quote;
      _pettingBonusCount++;
      final catName = _curCatName(p.skin);
      _statusToast = '$catName мурчит от радости!';
      if (widget.isVisiting) _lastPettedFriendCat = catName;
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
        _statusToast = 'Тихий час… Котики идут спать 🌙';
        final bedDefL = _curBedId == 'bed_tent' ? 0.720 : 0.722;
        final bedDefB = _curBedId == 'bed_tent' ? 0.742 : 0.736;
        final bedPos = _furnPos('bed', bedDefL, bedDefB);
        final fpPos = _furnPos('fireplace', 0.505, 0.706);
        final napSpots = <Offset>[
          Offset((bedPos.dx + 0.11).clamp(0.12, 0.88), bedPos.dy.clamp(0.66, 0.88)),
          Offset((fpPos.dx + 0.10).clamp(0.16, 0.84), (fpPos.dy + 0.07).clamp(0.70, 0.88)),
          const Offset(0.45, 0.80),
          const Offset(0.28, 0.78),
        ];
        for (var i = 0; i < _pets.length; i++) {
          final spot = napSpots[i % napSpots.length];
          final p = _pets[i];
          p.wantsSleep = true;
          // If already right next to spot, curl up immediately; else walk first!
          final dx = spot.dx - p.x;
          final dy = spot.dy - p.y;
          if (sqrt(dx * dx + dy * dy) <= 0.015) {
            p.sleeping = true;
            p.bubble = 'Zzz';
          } else {
            p.sleeping = false;
            p.bubble = '🥱';
          }
          p.targetX = spot.dx;
          p.targetY = spot.dy;
        }
      } else {
        _statusToast = 'Доброе утро! Пора играть!';
        for (final p in _pets) {
          p.wantsSleep = false;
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
    final bowlPos = _furnPos('bowl', 0.028, 0.785);
    setState(() {
      _sleepMode = false;
      _laserMode = false;
      _laserPos = null;
      _callMarker = null;
      _statusToast = 'Ням-ням! Все питомцы сытые (+10% настроение)';
      for (var i = 0; i < _pets.length; i++) {
        _pets[i].wantsSleep = false;
        _pets[i].sleeping = false;
        _pets[i].targetX =
            (bowlPos.dx + 0.10 + (i % 2) * 0.10).clamp(0.12, 0.88);
        _pets[i].targetY =
            (bowlPos.dy - 0.01 + (i ~/ 2) * 0.06).clamp(0.66, 0.89);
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
        p.wantsSleep = false;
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
    if (_designMode) return;
    final imgRect = RoomAmbientOverlayPainter.coverRect(
      Size(_roomWidth, _roomHeight),
    );
    Offset imgPt(double nx, double ny) =>
        Offset(imgRect.left + nx * imgRect.width, imgRect.top + ny * imgRect.height);

    // 1. Interactive furniture taps using LIVE moved positions!
    if (_curToys.contains('toy_aquarium')) {
      final defL = _curToys.contains('toy_tower') ? 0.232 : 0.055;
      final aqPos = _furnPos('aquarium', defL, 0.706);
      final aqRect = Rect.fromLTWH(
        imgRect.left + aqPos.dx * imgRect.width,
        imgRect.top + (aqPos.dy - 0.23) * imgRect.height,
        0.198 * imgRect.width,
        0.23 * imgRect.height,
      );
      if (aqRect.contains(local)) {
        widget.feedback?.playRoomFx('aquarium');
        setState(() {
          _spawnBurst(
            imgPt(aqPos.dx + 0.10, aqPos.dy - 0.15),
            RoomFxKind.bubble,
            9,
          );
          _statusToast = 'Буль-буль! Рыбки поплыли к стеклу 🫧';
          if (_pets.isNotEmpty) {
            final p = _pets.last;
            p.wantsSleep = false;
            p.sleeping = false;
            p.targetX = (aqPos.dx + 0.10).clamp(0.14, 0.86);
            p.targetY = (aqPos.dy + 0.03).clamp(0.66, 0.88);
            p.bubble = '🐟';
          }
        });
        return;
      }
    }
    if (_curPlants.contains('plant_fireplace')) {
      final fpPos = _furnPos('fireplace', 0.505, 0.706);
      final fpRect = Rect.fromLTWH(
        imgRect.left + fpPos.dx * imgRect.width,
        imgRect.top + (fpPos.dy - 0.24) * imgRect.height,
        0.205 * imgRect.width,
        0.24 * imgRect.height,
      );
      if (fpRect.contains(local)) {
        widget.feedback?.playRoomFx('fireplace');
        setState(() {
          _spawnBurst(
            imgPt(fpPos.dx + 0.10, fpPos.dy - 0.08),
            RoomFxKind.spark,
            11,
          );
          _statusToast = 'Тепло и уютно! Камин потрескивает ✨';
        });
        return;
      }
    }
    if (_curBowlId == 'bowl_fountain') {
      final fnPos = _furnPos('bowl', 0.028, 0.785);
      final fnRect = Rect.fromLTWH(
        imgRect.left + fnPos.dx * imgRect.width,
        imgRect.top + (fnPos.dy - 0.13) * imgRect.height,
        0.155 * imgRect.width,
        0.14 * imgRect.height,
      );
      if (fnRect.contains(local)) {
        widget.feedback?.playRoomFx('fountain');
        setState(() {
          _spawnBurst(
            imgPt(fnPos.dx + 0.075, fnPos.dy - 0.065),
            RoomFxKind.droplet,
            9,
          );
          _statusToast = 'Свежая водичка зажурчала 💧';
        });
        return;
      }
    }

    // 2. Tapping upper window toggles cozy night lamp.
    if (local.dy < _roomHeight * 0.45) {
      setState(() => _nightLampOn = !_nightLampOn);
      widget.feedback?.uiPop();
      return;
    }

    // 3. Only kick/roll the yarn ball if tapping NEAR the ball itself!
    if (_curToys.contains('toy_yarn')) {
      final imgRect = RoomAmbientOverlayPainter.coverRect(
        Size(_roomWidth, _roomHeight),
      );
      final yarnCenter = Offset(
        (_roomWidth * 0.26 + _yarnOffsetX).clamp(28.0, _roomWidth - 28.0),
        imgRect.top + imgRect.height * 0.805,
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
            chaser.wantsSleep = false;
            chaser.sleeping = false;
            chaser.hopVel = 0.15;
            chaser.bubble = '✨';
            final predictedX =
                (_roomWidth * 0.26 + _yarnOffsetX + kick * 8) / _roomWidth;
            chaser.targetX = predictedX.clamp(0.14, 0.86);
            chaser.targetY = 0.805;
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
          p.wantsSleep = false;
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
                                      widget.isVisiting
                                          ? 'В гостях: ${widget.visitFriendName ?? "Друг"}'
                                          : 'Кото-дом',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      widget.isVisiting
                                          ? 'Погладьте котиков • ♥ $_visitLikes'
                                          : (_laserMode
                                                ? 'Водите пальцем по комнате 🔴'
                                                : 'Настроение: $mood% • Уют: ${widget.settings.ownedRoomItems.length}/${CatHouseCatalog.all.length}'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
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
                              if (!widget.isVisiting) ...<Widget>[
                                IconButton(
                                  tooltip: 'Коллекция встреч и дневник',
                                  onPressed: () {
                                    widget.feedback?.uiPop();
                                    VisitorAlbumSheet.show(
                                      context,
                                      settings: widget.settings,
                                      diaryEntries: _diary,
                                      onGenerateStory: _appendDiaryEntry,
                                    );
                                  },
                                  style: IconButton.styleFrom(
                                    backgroundColor: const Color(0xFFEAF7EE),
                                    foregroundColor: const Color(0xFF2D6A4F),
                                    minimumSize: const Size(36, 36),
                                  ),
                                  icon: const Icon(
                                    Icons.menu_book_rounded,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: 'Питомцы и наряды',
                                  onPressed: () {
                                    widget.feedback?.uiPop();
                                    CatRosterSheet.show(
                                      context,
                                      widget.settings,
                                    );
                                  },
                                  style: IconButton.styleFrom(
                                    backgroundColor: const Color(0xFFFFF4DE),
                                    foregroundColor: const Color(0xFFB36E18),
                                    minimumSize: const Size(36, 36),
                                  ),
                                  icon: const Icon(
                                    Icons.checkroom_rounded,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: 'Почта и визиты',
                                  onPressed: () {
                                    widget.feedback?.uiPop();
                                    GuestbookSheet.show(
                                      context,
                                      widget.settings,
                                    );
                                  },
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.surface,
                                    foregroundColor: AppColors.iconPrimary,
                                    minimumSize: const Size(36, 36),
                                  ),
                                  icon: const Icon(
                                    Icons.mail_rounded,
                                    size: 17,
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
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
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: SegmentedButton<int>(
                                  style: const ButtonStyle(
                                    visualDensity: VisualDensity.compact,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  segments: const <ButtonSegment<int>>[
                                    ButtonSegment<int>(
                                      value: 0,
                                      label: Text(
                                        'Зал',
                                        maxLines: 1,
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    ButtonSegment<int>(
                                      value: 1,
                                      label: Text(
                                        'Садик',
                                        maxLines: 1,
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    ButtonSegment<int>(
                                      value: 2,
                                      label: Text(
                                        'Чердак',
                                        maxLines: 1,
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    ButtonSegment<int>(
                                      value: 3,
                                      label: Text(
                                        'Кухня',
                                        maxLines: 1,
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ],
                                  selected: <int>{_roomTab},
                                  onSelectionChanged: (s) {
                                    widget.feedback?.uiPop();
                                    setState(() {
                                      _roomTab = s.first;
                                      _designMode = false;
                                    });
                                  },
                                ),
                              ),
                              if (!widget.isVisiting) ...<Widget>[
                                const SizedBox(width: 8),
                                IconButton.filledTonal(
                                    tooltip: _designMode
                                        ? 'Готово'
                                        : 'Переставить мебель',
                                    style: IconButton.styleFrom(
                                      backgroundColor: _designMode
                                          ? const Color(0xFF5D9E4E)
                                          : AppColors.surface,
                                      foregroundColor: _designMode
                                          ? Colors.white
                                          : AppColors.iconPrimary,
                                      minimumSize: const Size(40, 40),
                                    ),
                                    onPressed: () {
                                      widget.feedback?.uiPop();
                                      setState(() {
                                        _designMode = !_designMode;
                                        _laserMode = false;
                                        _statusToast = _designMode
                                            ? 'Тяните для переноса • тап = зеркало ⇄'
                                            : 'Расстановка сохранена ✨';
                                      });
                                      if (!_designMode) {
                                        CatHouseSocialService.publishMyRoom(
                                          CatHouseSnapshot.fromSettings(
                                            widget.settings,
                                          ),
                                        );
                                      }
                                    },
                                    icon: Icon(
                                      _designMode
                                          ? Icons.check_rounded
                                          : Icons.open_with_rounded,
                                      size: 19,
                                    ),
                                  ),
                                ],
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: _roomTab == 3
                                  ? KitchenRoomView(
                                      ambient: _ambient,
                                      showNight: _sleepMode || !_nightLampOn,
                                      windowId: _curWindowId,
                                      kitchenItems: widget.isVisiting
                                          ? (_visitSnapshot?.kitchenItems ??
                                                const <String>{})
                                          : widget
                                                .settings
                                                .equippedKitchenItems,
                                      catAccessories: <String, String>{
                                        for (final id in const <String>[
                                          'cat',
                                          'ginger_cat',
                                          'calico',
                                          'british',
                                        ])
                                          id: _curCatAccessory(id),
                                      },
                                      designMode:
                                          _designMode && !widget.isVisiting,
                                      furnitureLayout: widget.isVisiting
                                          ? (_visitSnapshot?.furnitureOffsets ??
                                                const <String, Offset>{})
                                          : widget.settings.furnitureLayout,
                                      furnitureFlips: widget.isVisiting
                                          ? (_visitSnapshot?.furnitureFlips ??
                                                const <String>{})
                                          : widget.settings.furnitureFlips,
                                      onMoveItem: (k, p) => widget.settings
                                          .saveFurnitureOffset(k, p),
                                      onFlipItem: (k) {
                                        widget.feedback?.uiPop();
                                        widget.settings.toggleFurnitureFlip(k);
                                      },
                                      onResetLayout: () async {
                                        await widget.settings
                                            .resetFurnitureLayout();
                                        if (mounted) {
                                          setState(
                                            () => _statusToast =
                                                'Расстановка сброшена',
                                          );
                                        }
                                      },
                                      canBrewTea:
                                          widget.settings.canBrewTeaToday,
                                      isVisiting: widget.isVisiting,
                                      feedback: widget.feedback,
                                      onBrewTea: () async {
                                        final ok = await widget.settings
                                            .brewKitchenTeaToday();
                                        if (ok && mounted) {
                                          setState(() {
                                            _statusToast =
                                                'Мятный чай готов! +15 🐾';
                                          });
                                        }
                                      },
                                      onTapStatus: (msg) =>
                                          setState(() => _statusToast = msg),
                                    )
                                  : _roomTab == 2
                                  ? AtticRoomView(
                                      settings: widget.settings,
                                      ambient: _ambient,
                                      windowId: _curWindowId,
                                      showNight: _sleepMode || !_nightLampOn,
                                      atticItems: widget.isVisiting
                                          ? (_visitSnapshot?.atticItems ??
                                                const <String>{})
                                          : widget.settings.equippedAtticItems,
                                      catAccessories: <String, String>{
                                        for (final id in const <String>[
                                          'cat',
                                          'ginger_cat',
                                          'calico',
                                          'british',
                                        ])
                                          id: _curCatAccessory(id),
                                      },
                                      designMode:
                                          _designMode && !widget.isVisiting,
                                      furnitureLayout: widget.isVisiting
                                          ? (_visitSnapshot?.furnitureOffsets ??
                                                const <String, Offset>{})
                                          : widget.settings.furnitureLayout,
                                      furnitureFlips: widget.isVisiting
                                          ? (_visitSnapshot?.furnitureFlips ??
                                                const <String>{})
                                          : widget.settings.furnitureFlips,
                                      onMoveItem: (k, p) => widget.settings
                                          .saveFurnitureOffset(k, p),
                                      onFlipItem: (k) {
                                        widget.feedback?.uiPop();
                                        widget.settings.toggleFurnitureFlip(k);
                                      },
                                      onResetLayout: () async {
                                        await widget.settings
                                            .resetFurnitureLayout();
                                        if (mounted) {
                                          setState(
                                            () => _statusToast =
                                                'Расстановка сброшена',
                                          );
                                        }
                                      },
                                      feedback: widget.feedback,
                                      visitFlawlessWins: widget.isVisiting
                                          ? (_visitSnapshot?.flawlessWins ?? 0)
                                          : null,
                                      visitPostcards: widget.isVisiting
                                          ? (_visitSnapshot?.unlockedPostcards ??
                                                const <String>[])
                                          : null,
                                      onTapStatus: (msg) =>
                                          setState(() => _statusToast = msg),
                                    )
                                  : _roomTab == 1
                                  ? GardenRoomView(
                                      completedLevels: widget
                                          .settings
                                          .completedLevels
                                          .length,
                                      ambient: _ambient,
                                      windowId: _curWindowId,
                                      showNight: _sleepMode || !_nightLampOn,
                                      gardenItems: widget.isVisiting
                                          ? (_visitSnapshot?.gardenItems ??
                                                const <String>{})
                                          : widget.settings.equippedGardenItems,
                                      catAccessories: <String, String>{
                                        for (final id in const <String>[
                                          'cat',
                                          'ginger_cat',
                                          'calico',
                                          'british',
                                        ])
                                          id: _curCatAccessory(id),
                                      },
                                      designMode: _designMode && !widget.isVisiting,
                                      furnitureLayout: widget.isVisiting
                                          ? (_visitSnapshot?.furnitureOffsets ??
                                                const <String, Offset>{})
                                          : widget.settings.furnitureLayout,
                                      furnitureFlips: widget.isVisiting
                                          ? (_visitSnapshot?.furnitureFlips ??
                                                const <String>{})
                                          : widget.settings.furnitureFlips,
                                      onMoveItem: (k, p) => widget.settings
                                          .saveFurnitureOffset(k, p),
                                      onFlipItem: (k) {
                                        widget.feedback?.uiPop();
                                        widget.settings.toggleFurnitureFlip(k);
                                      },
                                      onResetLayout: () async {
                                        await widget.settings
                                            .resetFurnitureLayout();
                                        if (mounted) {
                                          setState(
                                            () => _statusToast =
                                                'Расстановка сброшена',
                                          );
                                        }
                                      },
                                      feedback: widget.feedback,
                                      visitTreeStage: widget.isVisiting
                                          ? (_visitSnapshot?.treeStage ?? 0)
                                          : null,
                                      canWaterTree:
                                          widget.settings.canWaterTreeToday,
                                      canHarvestBlossom: widget
                                          .settings
                                          .canHarvestBlossomToday,
                                      onWaterTree: () async {
                                        final ok = await widget.settings
                                            .waterTreeToday();
                                        if (ok && mounted) {
                                          setState(
                                            () => _statusToast =
                                                'Дерево полито! +10 🐾 💧',
                                          );
                                        }
                                      },
                                      onHarvestBlossom: () async {
                                        final ok = await widget.settings
                                            .harvestBlossomToday();
                                        if (ok && mounted) {
                                          setState(
                                            () => _statusToast =
                                                'Собран цветочек! +12 🐾 🌸',
                                          );
                                        }
                                      },
                                      canWaterFriendTree:
                                          widget.isVisiting &&
                                          widget.settings
                                              .canWaterFriendTreeToday(
                                                widget.visitFriendId!,
                                              ),
                                      onWaterFriendTree: widget.isVisiting
                                          ? () async {
                                              final ok = await widget.settings
                                                  .markFriendTreeWatered(
                                                    widget.visitFriendId!,
                                                  );
                                              if (!ok) return;
                                              await CatHouseSocialService.signGuestbook(
                                                ownerId: widget.visitFriendId!,
                                                visitorName: widget
                                                    .settings
                                                    .profileName,
                                                visitorSkinId: widget
                                                    .settings
                                                    .activeSkin
                                                    .id,
                                                message:
                                                    'полил(а) твоё Кото-дерево 💧',
                                              );
                                              if (mounted) {
                                                setState(
                                                  () => _statusToast =
                                                      'Вы полили дерево друга! +5 🐾',
                                                );
                                              }
                                            }
                                          : null,
                                      onTreeTap: () => setState(
                                        () => _statusToast =
                                            'Листочки приятно шелестят 🌿',
                                      ),
                                    )
                                  : LayoutBuilder(
                                builder: (context, constraints) {
                                  _roomWidth = constraints.maxWidth;
                                  _roomHeight = constraints.maxHeight;
                                  final w = _roomWidth;
                                  final h = _roomHeight;
                                  final windowId = _curWindowId;
                                  final rugId = _curRugId;
                                  final bedId = _curBedId;
                                  final activeToys = _curToys;
                                  final activePlants = _curPlants;
                                  final bowlId = _curBowlId;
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

                                  return TweenAnimationBuilder<Color?>(
                                    tween: ColorTween(
                                      end: showNightRoom
                                          ? const Color(0xFFB4BBD8)
                                          : Colors.white,
                                    ),
                                    duration: const Duration(milliseconds: 420),
                                    builder: (context, nightTint, _) {
                                      final tintColor =
                                          nightTint ?? Colors.white;
                                      final spriteTintFilter = ColorFilter.mode(
                                        tintColor,
                                        BlendMode.modulate,
                                      );
                                      // Fireplace stays slightly warmer so the hearth fire glows!
                                      final fireTintColor = Color.lerp(
                                        Colors.white,
                                        const Color(0xFFD9CBC9),
                                        showNightRoom ? 1.0 : 0.0,
                                      )!;
                                      final fireplaceTintFilter =
                                          ColorFilter.mode(
                                            fireTintColor,
                                            BlendMode.modulate,
                                          );
                                      return GestureDetector(
                                        onTapUp: _laserMode
                                            ? null
                                            : (d) => _handleRoomTapUp(
                                                d.localPosition,
                                              ),
                                        onPanStart: _laserMode
                                            ? (d) =>
                                                  _updateLaser(d.localPosition)
                                            : null,
                                        onPanUpdate: _laserMode
                                            ? (d) =>
                                                  _updateLaser(d.localPosition)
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
                                            // 2. Live rugs, fairy lights, fireplace glow, mouse & yarn!
                                            if (rugId == 'rug_pink' ||
                                                rugId == 'rug_meadow' ||
                                                rugId == 'rug_patchwork' ||
                                                rugId == 'rug_tartan')
                                              Positioned(
                                                left: imgRect.left +
                                                    imgRect.width * 0.036,
                                                top: imgRect.top +
                                                    imgRect.height * 0.728,
                                                width: imgRect.width * 0.928,
                                                height: imgRect.height * 0.186,
                                                child: IgnorePointer(
                                                  child: ColorFiltered(
                                                    colorFilter:
                                                        spriteTintFilter,
                                                    child: Image.asset(
                                                      'assets/icons/$rugId.png',
                                                      fit: BoxFit.fill,
                                                      gaplessPlayback: true,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                        AnimatedBuilder(
                                          animation: _ambient,
                                          builder: (_, _) {
                                            final fpPos = _furnPos(
                                              'fireplace',
                                              0.505,
                                              0.706,
                                            );
                                            return CustomPaint(
                                              size: Size(w, h),
                                              painter:
                                                  RoomAmbientOverlayPainter(
                                                t: _ambient.value,
                                                rugId: rugId,
                                                activePlants: activePlants,
                                                activeToys: activeToys,
                                                yarnOffsetX: _yarnOffsetX,
                                                fireplaceAnchorN: Offset(
                                                  fpPos.dx + 0.085,
                                                  fpPos.dy - 0.01,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        // 3. Hand-drawn watercolor decor & furniture PNGs (bottom-anchored with soft shadows!)
                                        if (activePlants.contains('plant_arch'))
                                          _groundedFurniture(
                                            imgRect: imgRect,
                                            asset: 'assets/icons/furn_flowerbox.png',
                                            leftN: 0.376,
                                            bottomN: 0.420,
                                            widthN: 0.285,
                                            aspect: 360 / 230,
                                            shadow: false,
                                            tintFilter: spriteTintFilter,
                                          ),
                                        if (activeToys.contains('toy_tower'))
                                          _groundedFurniture(
                                            imgRect: imgRect,
                                            layoutKey: 'tower',
                                            asset: 'assets/icons/furn_tower.png',
                                            leftN: 0.012,
                                            bottomN: 0.718,
                                            widthN: 0.215,
                                            aspect: 232 / 360,
                                            tintFilter: spriteTintFilter,
                                          ),
                                        if (activeToys.contains('toy_aquarium'))
                                          _groundedFurniture(
                                            imgRect: imgRect,
                                            layoutKey: 'aquarium',
                                            asset: 'assets/icons/furn_aquarium.png',
                                            leftN: activeToys.contains('toy_tower')
                                                ? 0.232
                                                : 0.055,
                                            bottomN: 0.706,
                                            widthN: 0.198,
                                            aspect: 309 / 360,
                                            tintFilter: spriteTintFilter,
                                          ),
                                        if (activePlants.contains('plant_fireplace'))
                                          _groundedFurniture(
                                            imgRect: imgRect,
                                            layoutKey: 'fireplace',
                                            asset: 'assets/icons/furn_fireplace.png',
                                            leftN: 0.505,
                                            bottomN: 0.706,
                                            widthN: 0.205,
                                            aspect: 290 / 360,
                                            tintFilter: fireplaceTintFilter,
                                          ),
                                        if (activePlants.contains('plant_cactus'))
                                          _groundedFurniture(
                                            imgRect: imgRect,
                                            layoutKey: 'cactus',
                                            asset: 'assets/icons/furn_cactus.png',
                                            leftN: 0.432,
                                            bottomN: 0.716,
                                            widthN: 0.072,
                                            aspect: 171 / 280,
                                            tintFilter: spriteTintFilter,
                                          ),
                                        _groundedFurniture(
                                          imgRect: imgRect,
                                          layoutKey: 'bed',
                                          asset: switch (bedId) {
                                            'bed_tent' =>
                                              'assets/icons/furn_tent.png',
                                            'bed_basket' =>
                                              'assets/icons/furn_basket.png',
                                            'bed_pillow' =>
                                              'assets/icons/furn_pillow.png',
                                            'bed_royal' =>
                                              'assets/icons/furn_royal.png',
                                            _ => 'assets/icons/furn_box.png',
                                          },
                                          leftN: bedId == 'bed_tent'
                                              ? 0.720
                                              : 0.722,
                                          bottomN: bedId == 'bed_tent'
                                              ? 0.742
                                              : 0.736,
                                          widthN: bedId == 'bed_tent'
                                              ? 0.260
                                              : 0.258,
                                          aspect: switch (bedId) {
                                            'bed_tent' => 322 / 360,
                                            'bed_basket' => 360 / 236,
                                            'bed_pillow' => 360 / 235,
                                            'bed_royal' => 360 / 237,
                                            _ => 360 / 268,
                                          },
                                          tintFilter: spriteTintFilter,
                                        ),
                                        _groundedFurniture(
                                          imgRect: imgRect,
                                          layoutKey: 'bowl',
                                          asset: switch (bowlId) {
                                            'bowl_fountain' =>
                                              'assets/icons/furn_fountain.png',
                                            'bowl_sakura' =>
                                              'assets/icons/furn_sakura_bowl.png',
                                            _ => 'assets/icons/furn_bowls.png',
                                          },
                                          leftN: 0.028,
                                          bottomN: 0.785,
                                          widthN: bowlId == 'bowl_basic'
                                              ? 0.200
                                              : 0.145,
                                          aspect: switch (bowlId) {
                                            'bowl_fountain' => 341 / 285,
                                            'bowl_sakura' => 317 / 215,
                                            _ => 360 / 150,
                                          },
                                          tintFilter: spriteTintFilter,
                                        ),
                                        if (activePlants.contains('plant_monstera'))
                                          _groundedFurniture(
                                            imgRect: imgRect,
                                            layoutKey: 'monstera',
                                            asset: 'assets/icons/furn_monstera.png',
                                            leftN: 0.822,
                                            bottomN: 0.905,
                                            widthN: 0.165,
                                            aspect: 324 / 360,
                                            tintFilter: spriteTintFilter,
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
                                        if (_designMode)
                                          Positioned(
                                            right: 12,
                                            top: 12,
                                            child: FilledButton.tonalIcon(
                                              onPressed: () async {
                                                _dragOverrides.clear();
                                                await widget.settings
                                                    .resetFurnitureLayout();
                                                setState(
                                                  () => _statusToast =
                                                      'Расстановка сброшена',
                                                );
                                              },
                                              icon: const Icon(
                                                Icons.restart_alt_rounded,
                                                size: 16,
                                              ),
                                              label: const Text('Сброс'),
                                            ),
                                          ),
                                        if (!widget.isVisiting &&
                                            !_designMode &&
                                            _pendingGifts.isNotEmpty)
                                          Positioned(
                                            left: imgRect.left +
                                                imgRect.width * 0.43,
                                            top: imgRect.top +
                                                imgRect.height * 0.73,
                                            width: 68,
                                            child: GestureDetector(
                                              onTap: () => _claimParcel(
                                                _pendingGifts.first,
                                              ),
                                              child: Stack(
                                                clipBehavior: Clip.none,
                                                children: <Widget>[
                                                  ColorFiltered(
                                                    colorFilter:
                                                        spriteTintFilter,
                                                    child: Image.asset(
                                                      'assets/icons/furn_gift_parcel.png',
                                                      width: 64,
                                                      fit: BoxFit.contain,
                                                    ),
                                                  ),
                                                  Positioned(
                                                    right: -4,
                                                    top: -6,
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: const Color(
                                                          0xFFD85B7B,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                          999,
                                                        ),
                                                      ),
                                                      child: Text(
                                                        _pendingGifts.first.giftKind == 'letter'
                                                            ? '💌 ${_pendingGifts.length}'
                                                            : '🎁 ${_pendingGifts.length}',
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
                                            ),
                                          ),
                                        if (!widget.isVisiting &&
                                            !_designMode &&
                                            _activeVisitor != null)
                                          Positioned(
                                            left: imgRect.left +
                                                imgRect.width * 0.62,
                                            top: imgRect.top +
                                                imgRect.height * 0.64,
                                            width: 78,
                                            child: GestureDetector(
                                              onTap: () => _greetVisitor(
                                                _activeVisitor!,
                                              ),
                                              child: Stack(
                                                clipBehavior: Clip.none,
                                                alignment: Alignment.topCenter,
                                                children: <Widget>[
                                                  ColorFiltered(
                                                    colorFilter:
                                                        spriteTintFilter,
                                                    child: Image.asset(
                                                      _activeVisitor!.asset,
                                                      width: 74,
                                                      fit: BoxFit.contain,
                                                    ),
                                                  ),
                                                  if (!_visitorGreeted)
                                                    Positioned(
                                                      top: -10,
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                          horizontal: 7,
                                                          vertical: 2,
                                                        ),
                                                        decoration: BoxDecoration(
                                                          color: const Color(
                                                            0xFFFFD86B,
                                                          ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                            999,
                                                          ),
                                                          boxShadow: AppTheme
                                                              .subtleShadow,
                                                        ),
                                                        child: const Text(
                                                          'Гость! ✨',
                                                          style: TextStyle(
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                            color: Color(
                                                              0xFF4E362C,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        if (canGift && !widget.isVisiting)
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
                                          _buildRoomPet(
                                            p,
                                            w,
                                            h,
                                            tintFilter: spriteTintFilter,
                                          ),
                                        // Foreground butterfly & interactive furniture bursts!
                                        if (activeToys.contains('toy_butterfly') ||
                                            _fxParticles.isNotEmpty)
                                          IgnorePointer(
                                            child: AnimatedBuilder(
                                              animation: _ambient,
                                              builder: (_, _) => CustomPaint(
                                                size: Size(w, h),
                                                painter:
                                                    RoomForegroundOverlayPainter(
                                                  t: _ambient.value,
                                                  activeToys: activeToys,
                                                  particles: _fxParticles,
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
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        // Fixed 24px slot so the room canvas NEVER jumps/resizes when a toast appears!
                        SizedBox(
                          height: 24,
                          child: Center(
                            child: _statusToast == null
                                ? null
                                : Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      _statusToast!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: theme.textSecondary,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                          child: widget.isVisiting
                              ? SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      backgroundColor: _likedThisVisit
                                          ? const Color(0xFF5D9E4E)
                                          : const Color(0xFFD85B7B),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: _likedThisVisit
                                        ? null
                                        : _sendFriendLike,
                                    icon: Icon(
                                      _likedThisVisit
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                    ),
                                    label: Text(
                                      _likedThisVisit
                                          ? 'Лайк оставлен! (♥ $_visitLikes)'
                                          : 'Нравится домик! Оставить ♥ (+1 🐾)',
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                )
                              : Row(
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
                                      initialSlot: switch (_roomTab) {
                                        1 => RoomSlot.garden,
                                        2 => RoomSlot.attic,
                                        3 => RoomSlot.kitchen,
                                        _ => RoomSlot.window,
                                      },
                                    );
                                    if (!mounted) return;
                                    // Always sync our shared room snapshot after closing shop!
                                    CatHouseSocialService.publishMyRoom(
                                      CatHouseSnapshot.fromSettings(
                                        widget.settings,
                                      ),
                                    );
                                    if (widget.settings.ownedRoomItems.length >
                                        beforeOwned) {
                                      setState(() {
                                        _showConfetti = true;
                                        for (final p in _pets) {
                                          p.wantsSleep = false;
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

  /// Positions a watercolor furniture PNG by its **bottom floor edge**
  /// with a soft warm cocoa contact shadow so nothing ever looks floating.
  /// Supports live Drag & Drop in **Дизайн** mode when [layoutKey] is set!
  Widget _groundedFurniture({
    required Rect imgRect,
    required String asset,
    required double leftN,
    required double bottomN,
    required double widthN,
    required double aspect,
    String? layoutKey,
    bool shadow = true,
    ColorFilter? tintFilter,
  }) {
    final savedLayout = widget.isVisiting
        ? (_visitSnapshot?.furnitureOffsets ?? const <String, Offset>{})
        : widget.settings.furnitureLayout;
    final override = layoutKey != null
        ? (_dragOverrides[layoutKey] ?? savedLayout[layoutKey])
        : null;
    final effLeftN = override?.dx ?? leftN;
    final effBottomN = override?.dy ?? bottomN;

    final fw = imgRect.width * widthN;
    final fh = fw / aspect;
    final left = imgRect.left + imgRect.width * effLeftN;
    final top = imgRect.top + imgRect.height * effBottomN - fh;
    final draggable = _designMode && !widget.isVisiting && layoutKey != null;

    final flipped = layoutKey != null &&
        (widget.isVisiting
            ? (_visitSnapshot?.furnitureFlips.contains(layoutKey) ?? false)
            : widget.settings.isFurnitureFlipped(layoutKey));

    final inner = Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: <Widget>[
        if (shadow)
          Positioned(
            bottom: -3,
            child: CustomPaint(
              size: Size(fw * 0.90, max(8.0, fw * 0.14)),
              painter: const _FloorShadowPainter(
                widthFactor: 0.96,
                opacity: 0.22,
              ),
            ),
          ),
        DecoratedBox(
          decoration: draggable
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFFFB703),
                    width: 2.0,
                  ),
                  color: const Color(0xFFFFF4C2).withValues(alpha: 0.20),
                )
              : const BoxDecoration(),
          child: Transform.flip(
            flipX: flipped,
            child: tintFilter != null
                ? ColorFiltered(
                    colorFilter: tintFilter,
                    child: Image.asset(
                      asset,
                      width: fw,
                      height: fh,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                  )
                : Image.asset(
                    asset,
                    width: fw,
                    height: fh,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),
          ),
        ),
        if (draggable)
          const Positioned(
            right: -6,
            top: -6,
            child: CircleAvatar(
              radius: 10,
              backgroundColor: Color(0xFFFFB703),
              child: Icon(Icons.flip_rounded, size: 12, color: Colors.white),
            ),
          ),
      ],
    );

    return Positioned(
      left: left,
      top: top,
      width: fw,
      height: fh,
      child: draggable
          ? GestureDetector(
              onTap: () {
                widget.feedback?.uiPop();
                widget.settings.toggleFurnitureFlip(layoutKey);
              },
              onPanUpdate: (d) {
                final cur = _dragOverrides[layoutKey] ??
                    Offset(effLeftN, effBottomN);
                final nx = (cur.dx + d.delta.dx / imgRect.width)
                    .clamp(0.0, 1.0 - widthN);
                final ny = (cur.dy + d.delta.dy / imgRect.height)
                    .clamp(0.64, 0.96);
                setState(() => _dragOverrides[layoutKey] = Offset(nx, ny));
              },
              onPanEnd: (_) {
                final pos = _dragOverrides[layoutKey];
                if (pos != null) {
                  widget.settings.saveFurnitureOffset(layoutKey, pos);
                }
              },
              child: inner,
            )
          : IgnorePointer(child: inner),
    );
  }

  Widget _buildRoomPet(
    _RoamingPet p,
    double w,
    double h, {
    ColorFilter? tintFilter,
  }) {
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

                  Widget withAcc = visual;
                  final catAccId = _curCatAccessory(p.skin.id);
                  if (spriteSet != null && catAccId != 'acc_none') {
                    final poseKey = p.sleeping
                        ? 'sleep'
                        : (p.hop > 0.025 || (chasingLaser && p.isMoving)
                              ? 'hop'
                              : (chasingLaser &&
                                        !p.isMoving &&
                                        spriteSet.crouch != null
                                    ? 'crouch'
                                    : (p.isMoving
                                          ? ((spriteSet.walkB != null &&
                                                    spriteSet.strut != null)
                                                ? switch ((p.walkPhase / 1.25)
                                                      .floor()
                                                      .abs() %
                                                    4) {
                                                    0 => 'walk_a',
                                                    1 => 'walk_b',
                                                    2 => 'strut',
                                                    _ =>
                                                      spriteSet.stroll != null
                                                          ? 'stroll'
                                                          : 'walk_b',
                                                  }
                                                : 'walk_a')
                                          : 'sit')));
                    final placement = catAccessoryPlacement(poseKey, catAccId);
                    if (placement != null) {
                      const box = 98.0;
                      final accW = box * placement.widthFrac;
                      final accH = accW / placement.aspect;
                      withAcc = SizedBox(
                        width: box,
                        height: box,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            visual,
                            Positioned(
                              left: box * placement.cx - accW / 2,
                              top: box * placement.cy - accH / 2,
                              width: accW,
                              height: accH,
                              child: IgnorePointer(
                                child: Image.asset(
                                  'assets/icons/$catAccId.png',
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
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
                          child: tintFilter != null
                              ? ColorFiltered(
                                  colorFilter: tintFilter,
                                  child: withAcc,
                                )
                              : withAcc,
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
