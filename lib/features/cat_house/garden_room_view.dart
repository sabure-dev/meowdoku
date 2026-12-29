import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/feedback/feedback_service.dart';
import 'cat_accessory_placement.dart';
import 'cat_house_snapshot.dart';
import 'room_ambient_overlay.dart';

/// Second room inside the **Кото-дом**: the sunlit **Оранжерея / Садик** with:
/// - **8 distinct hand-painted watercolor tree stages** (`tree_v2_1..8.png`)
///   calibrated so every single cream ceramic dish renders at the **exact same
///   pixel width, horizontal center, and floor baseline** across all 8 stages!
/// - Cats seated directly on the **real painted wooden perch platforms**
///   (Stages 6, 7, 8) and swaying naturally right along with the tree!
/// - Soft pulsing golden glow on the **hanging tree lanterns** (Stages 7–8)!
/// - Cozy **night-mode moonlight tint** affecting the tree, furniture, and cats!
/// - Full **seasonal weather atmosphere** synced with the Living Room window!
/// - Draggable & flippable **Садик** shop items (watering can, bench, lights)!
class GardenRoomView extends StatefulWidget {
  const GardenRoomView({
    super.key,
    required this.completedLevels,
    required this.ambient,
    this.windowId = 'win_sunny',
    this.showNight = false,
    this.gardenItems = const <String>{},
    this.catAccessories = const <String, String>{},
    this.designMode = false,
    this.furnitureLayout = const <String, Offset>{},
    this.furnitureFlips = const <String>{},
    this.onMoveItem,
    this.onFlipItem,
    this.onResetLayout,
    this.feedback,
    this.visitTreeStage,
    this.onTreeTap,
    this.canWaterTree = false,
    this.canHarvestBlossom = false,
    this.onWaterTree,
    this.onHarvestBlossom,
    this.canWaterFriendTree = false,
    this.onWaterFriendTree,
  });

  final int completedLevels;
  final Animation<double> ambient;
  final String windowId;
  final bool showNight;
  final Set<String> gardenItems;
  final Map<String, String> catAccessories;
  final bool designMode;
  final Map<String, Offset> furnitureLayout;
  final Set<String> furnitureFlips;
  final void Function(String key, Offset pos)? onMoveItem;
  final ValueChanged<String>? onFlipItem;
  final VoidCallback? onResetLayout;
  final FeedbackService? feedback;
  final int? visitTreeStage;
  final VoidCallback? onTreeTap;
  final bool canWaterTree;
  final bool canHarvestBlossom;
  final VoidCallback? onWaterTree;
  final VoidCallback? onHarvestBlossom;
  final bool canWaterFriendTree;
  final VoidCallback? onWaterFriendTree;

  @override
  State<GardenRoomView> createState() => _GardenRoomViewState();
}

class _GardenRoomViewState extends State<GardenRoomView>
    with TickerProviderStateMixin {
  late final AnimationController _sway = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  late final AnimationController _waterFx = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  late final AnimationController _blossomFx = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  int? _previewStage;

  static const List<String> _stageNames = <String>[
    'Зёрнышко',
    'Росточек',
    'Молодой побег',
    'Саженец с бутонами',
    'Пышный кустик',
    'Цветущее деревце',
    'Раскидистое дерево',
    'Великое кото-дерево',
  ];
  static const Color _nightSpriteTint = Color(0xFFB4BBD8);

  // Pixel-measured calibration for assets/icons/tree_v2_1..8.png so EVERY
  // cream ceramic dish renders at the EXACT same width, center & baseline!
  static const List<
    ({
      double aspect,
      double dishWFrac,
      double dishCxFrac,
      double dishBottomFrac,
    })
  >
  _treeMeta = <
    ({
      double aspect,
      double dishWFrac,
      double dishCxFrac,
      double dishBottomFrac,
    })
  >[
    (aspect: 2.1729, dishWFrac: 0.9550, dishCxFrac: 0.4983, dishBottomFrac: 0.9624),
    (aspect: 1.3196, dishWFrac: 0.9550, dishCxFrac: 0.4983, dishBottomFrac: 0.9772),
    (aspect: 0.8838, dishWFrac: 0.9550, dishCxFrac: 0.4983, dishBottomFrac: 0.9847),
    (aspect: 0.7066, dishWFrac: 0.9550, dishCxFrac: 0.4983, dishBottomFrac: 0.9853),
    (aspect: 1.2278, dishWFrac: 0.5975, dishCxFrac: 0.5189, dishBottomFrac: 0.9961),
    (aspect: 1.0201, dishWFrac: 0.4581, dishCxFrac: 0.4803, dishBottomFrac: 0.9975),
    (aspect: 0.9813, dishWFrac: 0.4576, dishCxFrac: 0.5064, dishBottomFrac: 0.9896),
    (aspect: 0.9413, dishWFrac: 0.4216, dishCxFrac: 0.5189, dishBottomFrac: 0.9911),
  ];

  // Pixel-measured wooden oak perch top surfaces (normalized to tree_v2_N.png).
  // ALL 4 cats share ONE unified sprite size (0.185 * imgRect.width) so
  // sitting & sleeping cats match in true visual body mass across ALL stages!
  static const double _unifiedCatSizeFrac = 0.185;
  static const Map<
    int,
    List<({double cx, double topY, String asset, String skinId, String pose})>
  >
  _perchCats = <
    int,
    List<({double cx, double topY, String asset, String skinId, String pose})>
  >{
    5: <({double cx, double topY, String asset, String skinId, String pose})>[
      (cx: 0.2315, topY: 0.4749, asset: 'assets/icons/house_calico_sleep.png', skinId: 'calico', pose: 'sleep'),
    ],
    6: <({double cx, double topY, String asset, String skinId, String pose})>[
      (cx: 0.2617, topY: 0.3784, asset: 'assets/icons/house_calico_sleep.png', skinId: 'calico', pose: 'sleep'),
      (cx: 0.7532, topY: 0.4802, asset: 'assets/icons/house_tuxedo_sit.png', skinId: 'cat', pose: 'sit'),
    ],
    7: <({double cx, double topY, String asset, String skinId, String pose})>[
      (cx: 0.2788, topY: 0.4947, asset: 'assets/icons/house_calico_sleep.png', skinId: 'calico', pose: 'sleep'),
      (cx: 0.7798, topY: 0.5872, asset: 'assets/icons/house_tuxedo_sit.png', skinId: 'cat', pose: 'sit'),
      (cx: 0.5463, topY: 0.2135, asset: 'assets/icons/house_apricot_sleep.png', skinId: 'ginger_cat', pose: 'sleep'),
    ],
  };

  // Pixel-measured hanging lantern glass centers (normalized to tree_v2_N.png).
  static const Map<int, List<Offset>> _lanternAnchors = <int, List<Offset>>{
    6: <Offset>[Offset(0.2365, 0.5522)],
    7: <Offset>[
      Offset(0.2298, 0.6479),
      Offset(0.6069, 0.3783),
      Offset(0.8458, 0.4816),
      Offset(0.8136, 0.7517),
    ],
  };

  final Map<String, Offset> _localDrag = <String, Offset>{};

  Widget _gardenItem({
    required Rect imgRect,
    required String layoutKey,
    required String asset,
    required double defLeftN,
    required double defBottomN,
    required double widthN,
    required double aspect,
    ColorFilter? tintFilter,
  }) {
    final pos = _localDrag[layoutKey] ??
        widget.furnitureLayout[layoutKey] ??
        Offset(defLeftN, defBottomN);
    final flipped = widget.furnitureFlips.contains(layoutKey);
    final fw = imgRect.width * widthN;
    final fh = fw / aspect;
    final left = imgRect.left + imgRect.width * pos.dx;
    final top = imgRect.top + imgRect.height * pos.dy - fh;
    Widget img = Transform.flip(
      flipX: flipped,
      child: Image.asset(asset, width: fw, height: fh, fit: BoxFit.contain),
    );
    if (tintFilter != null) {
      img = ColorFiltered(colorFilter: tintFilter, child: img);
    }
    if (!widget.designMode) {
      return Positioned(
        left: left,
        top: top,
        width: fw,
        height: fh,
        child: IgnorePointer(child: img),
      );
    }
    return Positioned(
      left: left,
      top: top,
      width: fw,
      height: fh,
      child: GestureDetector(
        onTap: () => widget.onFlipItem?.call(layoutKey),
        onPanUpdate: (d) {
          final cur = _localDrag[layoutKey] ?? pos;
          final nx = (cur.dx + d.delta.dx / imgRect.width)
              .clamp(0.0, 1.0 - widthN);
          final ny = (cur.dy + d.delta.dy / imgRect.height).clamp(0.55, 0.96);
          setState(() => _localDrag[layoutKey] = Offset(nx, ny));
        },
        onPanEnd: (_) {
          final p = _localDrag.remove(layoutKey);
          if (p != null) widget.onMoveItem?.call(layoutKey, p);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFB703), width: 2),
                color: const Color(0xFFFFF4C2).withValues(alpha: 0.22),
              ),
              child: img,
            ),
            const Positioned(
              right: -6,
              top: -6,
              child: CircleAvatar(
                radius: 11,
                backgroundColor: Color(0xFFFFB703),
                child: Icon(Icons.flip_rounded, size: 13, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sway.dispose();
    _waterFx.dispose();
    _blossomFx.dispose();
    super.dispose();
  }

  void _triggerWater() {
    widget.feedback?.levelWon();
    _sway.forward(from: 0);
    _waterFx.forward(from: 0);
    if (widget.visitTreeStage != null) {
      widget.onWaterFriendTree?.call();
    } else {
      widget.onWaterTree?.call();
    }
  }

  void _triggerHarvest() {
    widget.feedback?.levelWon();
    _sway.forward(from: 0);
    _blossomFx.forward(from: 0);
    widget.onHarvestBlossom?.call();
  }

  void _rustleTree() {
    widget.feedback?.uiPop();
    _sway.forward(from: 0);
    widget.onTreeTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final realStage = (widget.visitTreeStage ??
            catTreeStageForLevels(widget.completedLevels))
        .clamp(0, 7);
    final stage = _previewStage ?? realStage;
    final isPreviewing = _previewStage != null;
    final meta = _treeMeta[stage];
    final (curMin, nextTarget) = catTreeProgressBounds(widget.completedLevels);
    final progress = nextTarget == null
        ? 1.0
        : ((widget.completedLevels - curMin) / max(1, nextTarget - curMin))
              .clamp(0.0, 1.0);
    final treeAsset = 'assets/icons/tree_v2_${stage + 1}.png';

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final imgRect = RoomAmbientOverlayPainter.coverRect(size);

        // 100% IDENTICAL ceramic dish width, center & baseline across ALL 8 stages!
        final potTargetW = imgRect.width * 0.275;
        final potBaselineY = imgRect.top + imgRect.height * 0.865;
        final potCenterX = imgRect.left + imgRect.width * 0.50;
        final catSize = imgRect.width * _unifiedCatSizeFrac;
        final treeW = potTargetW / meta.dishWFrac;
        final treeH = treeW / meta.aspect;
        final treeLeft = potCenterX - meta.dishCxFrac * treeW;
        final treeTop = potBaselineY - meta.dishBottomFrac * treeH;
        final potLeft = potCenterX - potTargetW * 0.5;
        final perches = _perchCats[stage] ?? const [];
        final lanterns = _lanternAnchors[stage] ?? const [];

        final hasBench = widget.gardenItems.contains('garden_bench');
        final benchPos = _localDrag['g_bench'] ??
            widget.furnitureLayout['g_bench'] ??
            const Offset(0.04, 0.80);
        final benchW = imgRect.width * 0.34;
        final benchH = benchW / (320 / 273);
        final benchLeft = imgRect.left + imgRect.width * benchPos.dx;
        final benchTop = imgRect.top + imgRect.height * benchPos.dy - benchH;
        final benchFlipped = widget.furnitureFlips.contains('g_bench');
        final hasCan = widget.gardenItems.contains('garden_watering_can');
        final hasLights = widget.gardenItems.contains('garden_lights');

        final weatherTint = widget.showNight
            ? const Color(0xFF1D2448).withValues(alpha: 0.44)
            : switch (widget.windowId) {
                'win_sunset' => const Color(0xFFFF964D).withValues(alpha: 0.22),
                'win_snow' => const Color(0xFF9AC5E8).withValues(alpha: 0.18),
                'win_rain' => const Color(0xFF5D768E).withValues(alpha: 0.24),
                'win_sakura' => const Color(0xFFF6B4CA).withValues(alpha: 0.16),
                _ => Colors.transparent,
              };

        return TweenAnimationBuilder<Color?>(
          tween: ColorTween(
            end: widget.showNight ? _nightSpriteTint : Colors.white,
          ),
          duration: const Duration(milliseconds: 420),
          builder: (context, spriteTint, _) {
            final tintFilter = ColorFilter.mode(
              spriteTint ?? Colors.white,
              BlendMode.modulate,
            );
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // 1. Conservatory background with smooth weather/night grading.
                Image.asset(
                  'assets/icons/room_garden.jpg',
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
                if (weatherTint != Colors.transparent)
                  IgnorePointer(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 480),
                      color: weatherTint,
                    ),
                  ),
                // 2. Subtle weather particles strictly inside the upper arched glass!
                if (widget.windowId == 'win_snow' ||
                    widget.windowId == 'win_rain' ||
                    widget.windowId == 'win_sakura' ||
                    hasLights ||
                    widget.showNight)
                  IgnorePointer(
                    child: AnimatedBuilder(
                      animation: widget.ambient,
                      builder: (_, _) => CustomPaint(
                        size: size,
                        painter: _GardenAtmospherePainter(
                          t: widget.ambient.value,
                          imgRect: imgRect,
                          windowId: widget.windowId,
                          showNight: widget.showNight,
                          showLights: hasLights,
                        ),
                      ),
                    ),
                  ),
                // 3. Soft oval shadow beneath the ceramic dish (identical width!).
                Positioned(
                  left: potLeft + potTargetW * 0.08,
                  top: potBaselineY - 9,
                  width: potTargetW * 0.84,
                  height: 15,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF4E362C).withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
                // 4. Optional draggable & flippable garden bench (night-tinted!).
                if (hasBench)
                  _gardenItem(
                    imgRect: imgRect,
                    layoutKey: 'g_bench',
                    asset: 'assets/icons/garden_bench.png',
                    defLeftN: 0.04,
                    defBottomN: 0.80,
                    widthN: 0.34,
                    aspect: 320 / 273,
                    tintFilter: tintFilter,
                  ),
                // 5. Swaying storybook cat-tree + cats seated on real wooden perches!
                Positioned(
                  left: treeLeft,
                  top: treeTop,
                  width: treeW,
                  height: treeH,
                  child: GestureDetector(
                    onTap: _rustleTree,
                    child: AnimatedBuilder(
                      animation: Listenable.merge(<Listenable>[
                        _sway,
                        widget.ambient,
                      ]),
                      builder: (_, _) {
                        final v = _sway.value;
                        final angle = sin(v * pi * 4) * 0.022 * (1 - v);
                        final bob = sin(widget.ambient.value * 2 * pi) * 0.9;
                        return Transform.rotate(
                          alignment: Alignment(
                            meta.dishCxFrac * 2 - 1,
                            meta.dishBottomFrac * 2 - 1,
                          ),
                          angle: angle,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: <Widget>[
                              // Night-tinted tree + seated cats.
                              ColorFiltered(
                                colorFilter: tintFilter,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: <Widget>[
                                    Image.asset(
                                      treeAsset,
                                      width: treeW,
                                      height: treeH,
                                      fit: BoxFit.fill,
                                      gaplessPlayback: true,
                                    ),
                                    for (var i = 0; i < perches.length; i++)
                                      Builder(
                                        builder: (_) {
                                          final p = perches[i];
                                          final catLeft =
                                              p.cx * treeW - catSize * 0.5;
                                          // 0.9531 = exact painted bottom of cat sprites.
                                          final catTop =
                                              p.topY * treeH +
                                              2.0 -
                                              0.9531 * catSize +
                                              catSize * 0.03 +
                                              bob * (i.isEven ? 0.3 : -0.25);
                                          return Positioned(
                                            left: catLeft,
                                            top: catTop,
                                            width: catSize,
                                            height: catSize,
                                            child: IgnorePointer(
                                              child: buildCatWithAccessory(
                                                asset: p.asset,
                                                pose: p.pose,
                                                accessoryId:
                                                    widget.catAccessories[p
                                                        .skinId] ??
                                                    'acc_none',
                                                boxSize: catSize,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                  ],
                                ),
                              ),
                              // Warm glowing haloes over hanging lanterns (un-tinted!).
                              if (lanterns.isNotEmpty)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      painter: _LanternGlowPainter(
                                        t: widget.ambient.value,
                                        anchors: lanterns,
                                        showNight: widget.showNight,
                                      ),
                                    ),
                                  ),
                                ),
                              // Collectible glowing blossom on mature canopy (Stage 5+)!
                              if (stage >= 4 &&
                                  widget.visitTreeStage == null &&
                                  !isPreviewing &&
                                  widget.canHarvestBlossom)
                                Positioned(
                                  left: treeW * 0.44,
                                  top: treeH * 0.14 + bob * 0.8,
                                  child: GestureDetector(
                                    onTap: _triggerHarvest,
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFE0EC),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: const Color(0xFFE07A9B),
                                          width: 1.6,
                                        ),
                                        boxShadow: <BoxShadow>[
                                          BoxShadow(
                                            color: const Color(0xFFFF8DB8)
                                                .withValues(alpha: 0.7),
                                            blurRadius: 12,
                                          ),
                                        ],
                                      ),
                                      child: const Center(
                                        child: Text(
                                          '🌸',
                                          style: TextStyle(fontSize: 16),
                                        ),
                                      ),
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
                // Sparkling water droplets / blossom burst FX over the tree!
                Positioned(
                  left: treeLeft,
                  top: treeTop,
                  width: treeW,
                  height: treeH,
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: Listenable.merge(<Listenable>[
                        _waterFx,
                        _blossomFx,
                      ]),
                      builder: (_, _) => CustomPaint(
                        painter: _GardenFxPainter(
                          waterT: _waterFx.value,
                          blossomT: _blossomFx.value,
                        ),
                      ),
                    ),
                  ),
                ),
                // 6. Optional draggable & flippable mint watering can (night-tinted!).
                if (hasCan)
                  _gardenItem(
                    imgRect: imgRect,
                    layoutKey: 'g_can',
                    asset: 'assets/icons/garden_watering_can.png',
                    defLeftN: 0.64,
                    defBottomN: 0.835,
                    widthN: 0.15,
                    aspect: 240 / 215,
                    tintFilter: tintFilter,
                  ),
                if (widget.designMode && widget.onResetLayout != null)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: FilledButton.tonalIcon(
                      onPressed: widget.onResetLayout,
                      icon: const Icon(Icons.restart_alt_rounded, size: 16),
                      label: const Text('Сброс'),
                    ),
                  ),
                // 7. British cat: sits on the tufted bench cushion if owned
                // (following drag & flip!), otherwise admires from the floor.
                // Uses the EXACT same `catSize` as all tree cats!
                AnimatedBuilder(
                  animation: widget.ambient,
                  builder: (_, _) {
                    final breath =
                        1.0 + sin(widget.ambient.value * 2 * pi * 1.4) * 0.022;
                    final seatCx = benchFlipped ? (1.0 - 0.59) : 0.59;
                    final britishLeft = hasBench
                        ? benchLeft + benchW * seatCx - catSize * 0.5
                        : imgRect.left + imgRect.width * 0.72;
                    final britishTop = hasBench
                        ? benchTop + benchH * 0.56 - 0.950 * catSize
                        : imgRect.top +
                              imgRect.height * 0.875 -
                              0.950 * catSize;
                    return Positioned(
                      left: britishLeft,
                      top: britishTop,
                      width: catSize,
                      height: catSize,
                      child: IgnorePointer(
                        child: ColorFiltered(
                          colorFilter: tintFilter,
                          child: Transform.flip(
                            flipX: hasBench && benchFlipped,
                            child: Transform.scale(
                              alignment: Alignment.bottomCenter,
                              scaleY: breath,
                              child: buildCatWithAccessory(
                                asset: 'assets/icons/house_british_sit.png',
                                pose: 'sit',
                                accessoryId:
                                    widget.catAccessories['british'] ??
                                    'acc_none',
                                boxSize: catSize,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                // 8. Action pills right under top stage card (Water tree / Friend water!).
                if (!widget.designMode &&
                    ((widget.visitTreeStage == null &&
                            hasCan &&
                            widget.canWaterTree) ||
                        (widget.visitTreeStage != null &&
                            widget.canWaterFriendTree)))
                  Positioned(
                    right: 16,
                    bottom: 14,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF4A90C2),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: _triggerWater,
                      icon: const Icon(Icons.water_drop_rounded, size: 17),
                      label: Text(
                        widget.visitTreeStage != null
                            ? 'Полить +5 🐾'
                            : 'Полить +10 🐾',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                // 9. Compact growth stage pill at top with subtle stage preview toggle!
                Positioned(
                  left: 14,
                  right: 14,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.07),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.park_rounded,
                              size: 16,
                              color: Color(0xFF40916C),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${_stageNames[stage]} (${stage + 1}/8)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF4E362C),
                                ),
                              ),
                            ),
                            if (isPreviewing) ...<Widget>[
                              InkWell(
                                onTap: () => setState(
                                  () => _previewStage = (stage - 1).clamp(0, 7),
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 4),
                                  child: Icon(
                                    Icons.chevron_left_rounded,
                                    size: 20,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => setState(
                                  () => _previewStage = (stage + 1).clamp(0, 7),
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 4),
                                  child: Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ] else
                              Text(
                                widget.visitTreeStage != null
                                    ? 'Садик друга'
                                    : (nextTarget == null
                                          ? 'Макс! 3 котика'
                                          : '${widget.completedLevels}/$nextTarget ур.'),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF6B5347),
                                ),
                              ),
                            if (widget.visitTreeStage == null) ...<Widget>[
                              const SizedBox(width: 4),
                              InkWell(
                                onTap: () => setState(
                                  () => _previewStage = isPreviewing
                                      ? null
                                      : realStage,
                                ),
                                child: Icon(
                                  isPreviewing
                                      ? Icons.close_rounded
                                      : Icons.visibility_rounded,
                                  size: 17,
                                  color: isPreviewing
                                      ? const Color(0xFFD85B7B)
                                      : const Color(0xFF6B5347),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 5),
                        if (isPreviewing)
                          Text(
                            'Превью • открывается на ${kCatTreeThresholds[stage]} ур.',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFB36E18),
                            ),
                          )
                        else if (widget.visitTreeStage == null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 5.5,
                              backgroundColor: const Color(0xFFE7DFD3),
                              color: const Color(0xFF63A675),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Soft pulsing golden glow over the hanging watercolor lanterns (Stages 7–8).
class _LanternGlowPainter extends CustomPainter {
  const _LanternGlowPainter({
    required this.t,
    required this.anchors,
    required this.showNight,
  });

  final double t;
  final List<Offset> anchors;
  final bool showNight;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < anchors.length; i++) {
      final pt = Offset(
        anchors[i].dx * size.width,
        anchors[i].dy * size.height,
      );
      final pulse = 0.88 + 0.12 * sin(t * 2 * pi * 1.5 + i * 1.7);
      final radius = (showNight ? 28.0 : 15.0) * pulse;
      final peakAlpha = showNight ? 0.50 : 0.22;
      canvas.drawCircle(
        pt,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFE58A).withValues(alpha: peakAlpha),
              const Color(0xFFFFD166).withValues(alpha: peakAlpha * 0.35),
              const Color(0xFFFFD166).withValues(alpha: 0.0),
            ],
            stops: const <double>[0.0, 0.45, 1.0],
          ).createShader(Rect.fromCircle(center: pt, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LanternGlowPainter old) =>
      old.t != t || old.showNight != showNight || old.anchors != anchors;
}

/// Sparkling water-drop arc & cherry-blossom harvest burst over the cat-tree.
class _GardenFxPainter extends CustomPainter {
  const _GardenFxPainter({required this.waterT, required this.blossomT});

  final double waterT;
  final double blossomT;

  @override
  void paint(Canvas canvas, Size size) {
    if (waterT > 0.01 && waterT < 0.99) {
      final alpha = (1.0 - waterT).clamp(0.0, 1.0);
      for (var i = 0; i < 12; i++) {
        final spread = (i - 5.5) / 5.5;
        final x = size.width * (0.50 + spread * 0.30);
        final y = size.height * (0.14 + waterT * 0.68 + (i % 3) * 0.05);
        canvas.drawCircle(
          Offset(x, y),
          3.4 + (i % 2) * 1.4,
          Paint()
            ..color = const Color(0xFF72C5F2).withValues(alpha: alpha * 0.90),
        );
      }
    }
    if (blossomT > 0.01 && blossomT < 0.99) {
      final alpha = (1.0 - blossomT).clamp(0.0, 1.0);
      final origin = Offset(size.width * 0.50, size.height * 0.18);
      for (var i = 0; i < 10; i++) {
        final a = (i / 10) * 2 * pi;
        final r = 12 + blossomT * 62;
        canvas.drawOval(
          Rect.fromCenter(
            center: origin + Offset(cos(a) * r, sin(a) * r),
            width: 8.5,
            height: 5.5,
          ),
          Paint()
            ..color = const Color(0xFFFFB7CE).withValues(alpha: alpha * 0.92),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GardenFxPainter old) =>
      old.waterT != waterT || old.blossomT != blossomT;
}

/// Subtle seasonal atmosphere & arched-glass weather particles for **Садик**.
class _GardenAtmospherePainter extends CustomPainter {
  const _GardenAtmospherePainter({
    required this.t,
    required this.imgRect,
    required this.windowId,
    required this.showNight,
    required this.showLights,
  });

  final double t;
  final Rect imgRect;
  final String windowId;
  final bool showNight;
  final bool showLights;

  @override
  void paint(Canvas canvas, Size size) {
    // Glass window region sits neatly in upper 62% of the conservatory.
    final glassClip = Rect.fromLTWH(
      imgRect.left + imgRect.width * 0.06,
      imgRect.top + imgRect.height * 0.08,
      imgRect.width * 0.88,
      imgRect.height * 0.56,
    );

    if (windowId == 'win_snow' || windowId == 'win_rain' || windowId == 'win_sakura') {
      canvas.save();
      canvas.clipRect(glassClip);
      for (var i = 0; i < 20; i++) {
        final seed = i * 37.3;
        final u = (seed % 100) / 100.0;
        final speed = windowId == 'win_rain' ? 2.4 : 0.7;
        final y = glassClip.top + ((t * speed + (seed * 0.13)) % 1.0) * glassClip.height;
        final x = glassClip.left +
            ((u + sin(t * 2 * pi + i) * 0.03) % 1.0) * glassClip.width;
        if (windowId == 'win_snow') {
          canvas.drawCircle(
            Offset(x, y),
            2.4 + (i % 3) * 1.1,
            Paint()..color = Colors.white.withValues(alpha: 0.78),
          );
        } else if (windowId == 'win_rain') {
          canvas.drawLine(
            Offset(x, y),
            Offset(x - 4, y + 14),
            Paint()
              ..color = const Color(0xFFD6EAF8).withValues(alpha: 0.55)
              ..strokeWidth = 1.4
              ..strokeCap = StrokeCap.round,
          );
        } else {
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(t * 2 * pi + i);
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: 7.5, height: 4.5),
            Paint()..color = const Color(0xFFF6B7C9).withValues(alpha: 0.86),
          );
          canvas.restore();
        }
      }
      canvas.restore();
    }

    if (showLights) {
      final y0 = imgRect.top + imgRect.height * 0.19;
      final yMid = imgRect.top + imgRect.height * 0.25;
      final path = Path()
        ..moveTo(imgRect.left, y0)
        ..quadraticBezierTo(imgRect.center.dx, yMid + 14, imgRect.right, y0);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF5A4035).withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      for (var i = 1; i <= 7; i++) {
        final u = i / 8.0;
        final inv = 1.0 - u;
        final x = imgRect.left + imgRect.width * u;
        final y = inv * inv * y0 + 2 * inv * u * (yMid + 14) + u * u * y0;
        final glow = 0.75 + 0.25 * sin(t * 2 * pi * 2 + i * 1.3);
        canvas.drawCircle(
          Offset(x, y + 4),
          (showNight ? 14 : 10) * glow,
          Paint()
            ..color = const Color(0xFFFFD86B).withValues(
              alpha: showNight ? 0.55 : 0.36,
            ),
        );
        canvas.drawCircle(
          Offset(x, y + 4),
          4.0,
          Paint()..color = const Color(0xFFFFF5C2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GardenAtmospherePainter old) =>
      old.t != t ||
      old.windowId != windowId ||
      old.showNight != showNight ||
      old.showLights != showLights;
}
