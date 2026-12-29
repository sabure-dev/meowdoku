import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/feedback/feedback_service.dart';
import 'cat_house_snapshot.dart';
import 'room_ambient_overlay.dart';

/// Second room inside the **Кото-дом**: the sunlit **Оранжерея / Садик** with
/// a magical cat-tree that grows with completed Meowdoku levels — and lets our
/// cats literally perch & nap on its wide branches once grown!
class GardenRoomView extends StatefulWidget {
  const GardenRoomView({
    super.key,
    required this.completedLevels,
    required this.ambient,
    this.feedback,
    this.visitTreeStage,
    this.onTreeTap,
  });

  final int completedLevels;
  final Animation<double> ambient;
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
    duration: const Duration(milliseconds: 500),
  );

  static const List<String> _stageNames = <String>[
    'Росточек',
    'Саженец',
    'Цветущее деревце',
    'Большое кото-дерево',
  ];

  static const List<double> _stageWidths = <double>[0.24, 0.34, 0.56, 0.78];
  static const List<double> _stageAspects = <double>[
    166 / 200,
    193 / 337,
    298 / 394,
    417 / 429,
  ];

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
    final stage = widget.visitTreeStage ??
        catTreeStageForLevels(widget.completedLevels);
    final (curMin, nextTarget) = catTreeProgressBounds(widget.completedLevels);
    final progress = nextTarget == null
        ? 1.0
        : ((widget.completedLevels - curMin) / max(1, nextTarget - curMin))
              .clamp(0.0, 1.0);
    final treeAsset = 'assets/icons/tree_stage_${stage + 1}.png';

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final imgRect = RoomAmbientOverlayPainter.coverRect(size);
        final treeW = imgRect.width * _stageWidths[stage];
        final treeH = treeW / _stageAspects[stage];
        final treeLeft = imgRect.left + (imgRect.width - treeW) * 0.5;
        final treeBottom = imgRect.top + imgRect.height * 0.805;
        final treeTop = treeBottom - treeH;

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.asset(
              'assets/icons/room_garden.jpg',
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
            // Soft contact shadow directly on the woven mat.
            Positioned(
              left: treeLeft + treeW * 0.22,
              top: treeBottom - 12,
              width: treeW * 0.56,
              height: 18,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF4E362C).withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            // The growing magical cat-tree!
            Positioned(
              left: treeLeft,
              top: treeTop,
              width: treeW,
              height: treeH,
              child: GestureDetector(
                onTap: _rustleTree,
                child: AnimatedBuilder(
                  animation: _sway,
                  builder: (_, child) {
                    final v = _sway.value;
                    final angle = sin(v * pi * 4) * 0.032 * (1 - v);
                    return Transform.rotate(
                      alignment: Alignment.bottomCenter,
                      angle: angle,
                      child: child,
                    );
                  },
                  child: Image.asset(
                    treeAsset,
                    width: treeW,
                    height: treeH,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
            // Perched cats sitting/napping right on the branches at stage 3–4!
            if (stage >= 2)
              AnimatedBuilder(
                animation: widget.ambient,
                builder: (_, _) {
                  final bob = sin(widget.ambient.value * 2 * pi) * 2.2;
                  return Stack(
                    children: <Widget>[
                      // Left cozy branch perch (Calico sleeping!)
                      Positioned(
                        left: treeLeft + treeW * 0.10,
                        top: treeTop + treeH * (stage == 3 ? 0.30 : 0.22) + bob,
                        width: 68,
                        child: IgnorePointer(
                          child: Image.asset(
                            'assets/icons/house_calico_sleep.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      // Right branch perch (Tuxedo sitting proudly!)
                      Positioned(
                        left: treeLeft + treeW * 0.69,
                        top: treeTop + treeH * (stage == 3 ? 0.22 : 0.18) - bob * 0.8,
                        width: 66,
                        child: IgnorePointer(
                          child: Image.asset(
                            'assets/icons/house_tuxedo_sit.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      if (stage == 3)
                        // Top crown throne (Apricot napping in the blossoms!)
                        Positioned(
                          left: treeLeft + treeW * 0.39,
                          top: treeTop + treeH * 0.01 + bob * 0.6,
                          width: 72,
                          child: IgnorePointer(
                            child: Image.asset(
                              'assets/icons/house_apricot_sleep.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            // Ground floor cat admiring the garden!
            AnimatedBuilder(
              animation: widget.ambient,
              builder: (_, _) {
                final breath = 1.0 + sin(widget.ambient.value * 2 * pi * 1.4) * 0.025;
                return Positioned(
                  left: imgRect.left + imgRect.width * 0.12,
                  top: imgRect.top + imgRect.height * 0.72,
                  width: 78,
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
            // Cozy growth stage pill at top.
            Positioned(
              left: 14,
              right: 14,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.88),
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
                          size: 17,
                          color: Color(0xFF40916C),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${_stageNames[stage]}  (${stage + 1}/4)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF4E362C),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          widget.visitTreeStage != null
                              ? 'Садик друга'
                              : (nextTarget == null
                                    ? 'Макс! Котики на ветках'
                                    : '${widget.completedLevels}/$nextTarget ур.'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF6B5347),
                          ),
                        ),
                      ],
                    ),
                    if (widget.visitTreeStage == null) ...<Widget>[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: const Color(0xFFE7DFD3),
                          color: const Color(0xFF63A675),
                        ),
                      ),
                    ],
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
