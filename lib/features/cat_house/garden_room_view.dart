import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/feedback/feedback_service.dart';
import 'cat_house_snapshot.dart';
import 'room_ambient_overlay.dart';

/// Second room inside the **Кото-дом**: the sunlit **Оранжерея / Садик** with:
/// - ONE **fixed petite low ceramic planter** (`tree_pot_petite.png` + 3D front lip)
///   whose size NEVER shifts across all 8 stages!
/// - Pure pot-less tree crowns (`tree_crown_1..4.png`) growing **strictly
///   monotonically** from tiny sprout to huge grand cat-tree!
/// - Cozy hand-drawn **oak wooden branch perches** where cats comfortably rest
///   and sway naturally right along with the tree!
/// - Full **seasonal weather atmosphere** synced with the Living Room window!
/// - Real watercolor **Садик** shop items (birdhouse, watering can, bench, lights)
///   and our adorable **cuddling cat pair** (`house_cuddle_pair.png`)!
class GardenRoomView extends StatefulWidget {
  const GardenRoomView({
    super.key,
    required this.completedLevels,
    required this.ambient,
    this.windowId = 'win_sunny',
    this.showNight = false,
    this.gardenItems = const <String>{},
    this.designMode = false,
    this.furnitureLayout = const <String, Offset>{},
    this.furnitureFlips = const <String>{},
    this.onMoveItem,
    this.onFlipItem,
    this.onResetLayout,
    this.feedback,
    this.visitTreeStage,
    this.onTreeTap,
  });

  final int completedLevels;
  final Animation<double> ambient;
  final String windowId;
  final bool showNight;
  final Set<String> gardenItems;
  final bool designMode;
  final Map<String, Offset> furnitureLayout;
  final Set<String> furnitureFlips;
  final void Function(String key, Offset pos)? onMoveItem;
  final ValueChanged<String>? onFlipItem;
  final VoidCallback? onResetLayout;
  final FeedbackService? feedback;
  final int? visitTreeStage;
  final VoidCallback? onTreeTap;

  @override
  State<GardenRoomView> createState() => _GardenRoomViewState();
}

class _GardenRoomViewState extends State<GardenRoomView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sway = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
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
  static const List<int> _stageThresholds = <int>[0, 3, 7, 12, 18, 26, 36, 50];

  // Strictly monotonic width progression using pure pot-less crowns!
  static const List<int> _crownForStage = <int>[1, 1, 2, 2, 3, 3, 4, 4];
  static const List<double> _crownWidthN = <double>[
    0.13,
    0.20,
    0.30,
    0.39,
    0.50,
    0.61,
    0.74,
    0.88,
  ];
  static const List<double> _crownAspects = <double>[
    87 / 65,
    187 / 205,
    292 / 263,
    411 / 297,
  ];

  final Map<String, Offset> _localDrag = <String, Offset>{};

  Widget _gardenItem({
    required Rect imgRect,
    required String layoutKey,
    required String asset,
    required double defLeftN,
    required double defBottomN,
    required double widthN,
    required double aspect,
  }) {
    final pos = _localDrag[layoutKey] ??
        widget.furnitureLayout[layoutKey] ??
        Offset(defLeftN, defBottomN);
    final flipped = widget.furnitureFlips.contains(layoutKey);
    final fw = imgRect.width * widthN;
    final fh = fw / aspect;
    final left = imgRect.left + imgRect.width * pos.dx;
    final top = imgRect.top + imgRect.height * pos.dy - fh;
    final img = Transform.flip(
      flipX: flipped,
      child: Image.asset(asset, width: fw, height: fh, fit: BoxFit.contain),
    );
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
    super.dispose();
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
    final crownIdx = _crownForStage[stage];
    final (curMin, nextTarget) = catTreeProgressBounds(widget.completedLevels);
    final progress = nextTarget == null
        ? 1.0
        : ((widget.completedLevels - curMin) / max(1, nextTarget - curMin))
              .clamp(0.0, 1.0);
    final crownAsset = 'assets/icons/tree_crown_$crownIdx.png';

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final imgRect = RoomAmbientOverlayPainter.coverRect(size);

        // 100% FIXED petite ceramic bowl across ALL 8 stages!
        final potW = imgRect.width * 0.25;
        final potH = potW * (73 / 166);
        final potLeft = imgRect.left + (imgRect.width - potW) * 0.5;
        final potBottom = imgRect.top + imgRect.height * 0.845;
        final potTop = potBottom - potH;

        // Pure crown grows strictly larger every stage out of the soil center!
        final crownW = imgRect.width * _crownWidthN[stage];
        final crownH = crownW / _crownAspects[crownIdx - 1];
        final crownLeft = imgRect.left + (imgRect.width - crownW) * 0.5;
        // Bottom edge of trunk sits INSIDE the pot soil rim!
        final crownBottom = potTop + potH * 0.42;
        final crownTop = crownBottom - crownH;

        final hasBench = widget.gardenItems.contains('garden_bench');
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
            // 3. Soft oval shadow beneath the FIXED petite planter pot.
            Positioned(
              left: potLeft + potW * 0.08,
              top: potBottom - 9,
              width: potW * 0.84,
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
            // 4. Optional draggable & flippable garden bench!
            if (hasBench)
              _gardenItem(
                imgRect: imgRect,
                layoutKey: 'g_bench',
                asset: 'assets/icons/garden_bench.png',
                defLeftN: 0.04,
                defBottomN: 0.80,
                widthN: 0.34,
                aspect: 320 / 273,
              ),
            // 5. Back half of the FIXED petite pot (soil visible behind trunk).
            Positioned(
              left: potLeft,
              top: potTop,
              width: potW,
              height: potH,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/icons/tree_pot_petite.png',
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                ),
              ),
            ),
            // 6. Swaying tree crown + wooden perch shelves + seated cats!
            Positioned(
              left: crownLeft,
              top: crownTop,
              width: crownW,
              height: crownH,
              child: GestureDetector(
                onTap: _rustleTree,
                child: AnimatedBuilder(
                  animation: Listenable.merge(<Listenable>[
                    _sway,
                    widget.ambient,
                  ]),
                  builder: (_, _) {
                    final v = _sway.value;
                    final angle = sin(v * pi * 4) * 0.025 * (1 - v);
                    final bob = sin(widget.ambient.value * 2 * pi) * 1.2;
                    return Transform.rotate(
                      alignment: Alignment.bottomCenter,
                      angle: angle,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          Image.asset(
                            crownAsset,
                            width: crownW,
                            height: crownH,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                          ),
                          // Cozy wooden plank perch on left branch (Stage 6+)!
                          if (stage >= 5)
                            Positioned(
                              left: crownW * (crownIdx == 4 ? 0.08 : 0.06),
                              top: crownH * (crownIdx == 4 ? 0.56 : 0.52),
                              child: _BranchPerchWithCat(
                                width: crownW * 0.27,
                                catAsset: 'assets/icons/house_calico_sleep.png',
                                bob: bob,
                              ),
                            ),
                          // Cozy wooden plank perch on right branch (Stage 7+)!
                          if (stage >= 6)
                            Positioned(
                              left: crownW * 0.66,
                              top: crownH * 0.49,
                              child: _BranchPerchWithCat(
                                width: crownW * 0.26,
                                catAsset: 'assets/icons/house_tuxedo_sit.png',
                                bob: -bob * 0.6,
                              ),
                            ),
                          // Cozy upper crown perch (Stage 8 — Great Cat-Tree!)
                          if (stage >= 7)
                            Positioned(
                              left: crownW * 0.36,
                              top: crownH * 0.14,
                              child: _BranchPerchWithCat(
                                width: crownW * 0.28,
                                catAsset: 'assets/icons/house_apricot_sleep.png',
                                bob: bob * 0.4,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            // 7. Front curved lip of FIXED petite pot (true 3D depth over trunk base!).
            Positioned(
              left: potLeft,
              top: potTop,
              width: potW,
              height: potH,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/icons/tree_pot_front_lip.png',
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                ),
              ),
            ),
            // 8. Optional draggable & flippable mint watering can!
            if (hasCan)
              _gardenItem(
                imgRect: imgRect,
                layoutKey: 'g_can',
                asset: 'assets/icons/garden_watering_can.png',
                defLeftN: 0.64,
                defBottomN: 0.835,
                widthN: 0.15,
                aspect: 240 / 215,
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
            // 9. Ground floor cat admiring the garden on the right side.
            AnimatedBuilder(
              animation: widget.ambient,
              builder: (_, _) {
                final breath =
                    1.0 + sin(widget.ambient.value * 2 * pi * 1.4) * 0.022;
                return Positioned(
                  left: imgRect.left + imgRect.width * 0.72,
                  top: imgRect.top + imgRect.height * 0.76,
                  width: 68,
                  child: IgnorePointer(
                    child: Transform.scale(
                      alignment: Alignment.bottomCenter,
                      scaleY: breath,
                      child: Image.asset(
                        'assets/icons/house_british_sit.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                );
              },
            ),
            // 11. Compact growth stage pill at top with subtle stage preview toggle!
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
                              child: Icon(Icons.chevron_left_rounded, size: 20),
                            ),
                          ),
                          InkWell(
                            onTap: () => setState(
                              () => _previewStage = (stage + 1).clamp(0, 7),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(Icons.chevron_right_rounded, size: 20),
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
                        'Превью • открывается на ${_stageThresholds[stage]} ур.',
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
  }
}

/// Cozy hand-drawn oak wooden branch perch with a cat resting naturally on top!
class _BranchPerchWithCat extends StatelessWidget {
  const _BranchPerchWithCat({
    required this.width,
    required this.catAsset,
    required this.bob,
  });

  final double width;
  final String catAsset;
  final double bob;

  @override
  Widget build(BuildContext context) {
    final perchW = max(56.0, width);
    return IgnorePointer(
      child: SizedBox(
        width: perchW,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: <Widget>[
            // Cozy oak plank shelf tucked firmly on the branch!
            Container(
              width: perchW,
              height: 11,
              decoration: BoxDecoration(
                color: const Color(0xFFD8AF82),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFF5A4035), width: 1.8),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: const Color(0xFF4E362C).withValues(alpha: 0.24),
                    blurRadius: 3,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
            // Cat seated flush on the wooden perch!
            Padding(
              padding: EdgeInsets.only(bottom: 7 + bob * 0.35),
              child: Image.asset(
                catAsset,
                width: perchW * 0.86,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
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
