import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/feedback/feedback_service.dart';
import 'cat_house_snapshot.dart';
import 'room_ambient_overlay.dart';

/// Second room inside the **Кото-дом**: the sunlit **Оранжерея / Садик** with
/// an **8-stage** magical cat-tree powered by completed Meowdoku levels!
/// Perched cats are nested INSIDE the swaying tree layer so they move cleanly
/// with the branches when you tap it.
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
    duration: const Duration(milliseconds: 620),
  );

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

  // Maps 8 stages (0..7) smoothly to our 4 watercolor tree sprites & growing sizes!
  static const List<int> _spriteForStage = <int>[1, 1, 2, 2, 3, 3, 4, 4];
  static const List<double> _stageWidths = <double>[
    0.19,
    0.25,
    0.31,
    0.38,
    0.48,
    0.58,
    0.69,
    0.80,
  ];
  static const List<double> _spriteAspects = <double>[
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
    final stage = (widget.visitTreeStage ??
            catTreeStageForLevels(widget.completedLevels))
        .clamp(0, 7);
    final spriteIdx = _spriteForStage[stage];
    final (curMin, nextTarget) = catTreeProgressBounds(widget.completedLevels);
    final progress = nextTarget == null
        ? 1.0
        : ((widget.completedLevels - curMin) / max(1, nextTarget - curMin))
              .clamp(0.0, 1.0);
    final treeAsset = 'assets/icons/tree_stage_$spriteIdx.png';

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final imgRect = RoomAmbientOverlayPainter.coverRect(size);
        final treeW = imgRect.width * _stageWidths[stage];
        final treeH = treeW / _spriteAspects[spriteIdx - 1];
        final treeLeft = imgRect.left + (imgRect.width - treeW) * 0.5;
        final treeBottom = imgRect.top + imgRect.height * 0.805;
        final treeTop = treeBottom - treeH;

        final mossW = max(treeW * 0.82, imgRect.width * 0.44);
        final mossH = mossW * (117 / 380);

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
              left: imgRect.left + (imgRect.width - mossW) * 0.5 + 8,
              top: treeBottom - 10,
              width: mossW - 16,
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
            // Tree + perched cats grouped inside the SAME rotating Stack so
            // cats sway naturally right along with the branches!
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
                    final angle = sin(v * pi * 4) * 0.028 * (1 - v);
                    final bob = sin(widget.ambient.value * 2 * pi) * 1.4;
                    return Transform.rotate(
                      alignment: Alignment.bottomCenter,
                      angle: angle,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          Image.asset(
                            treeAsset,
                            width: treeW,
                            height: treeH,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                          ),
                          // Stage 5+ (1 cat on left branch)
                          if (stage >= 4)
                            Positioned(
                              left: treeW * (spriteIdx == 4 ? 0.11 : 0.14),
                              top: treeH * (spriteIdx == 4 ? 0.30 : 0.22) + bob,
                              width: treeW * 0.23,
                              child: IgnorePointer(
                                child: Image.asset(
                                  'assets/icons/house_calico_sleep.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          // Stage 6+ (2nd cat on right branch!)
                          if (stage >= 5)
                            Positioned(
                              left: treeW * (spriteIdx == 4 ? 0.67 : 0.63),
                              top: treeH * (spriteIdx == 4 ? 0.22 : 0.18) -
                                  bob * 0.7,
                              width: treeW * 0.22,
                              child: IgnorePointer(
                                child: Image.asset(
                                  'assets/icons/house_tuxedo_sit.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          // Stage 8 (3rd cat napping in the glowing crown!)
                          if (stage >= 7)
                            Positioned(
                              left: treeW * 0.39,
                              top: treeH * 0.005 + bob * 0.5,
                              width: treeW * 0.24,
                              child: IgnorePointer(
                                child: Image.asset(
                                  'assets/icons/house_apricot_sleep.png',
                                  fit: BoxFit.contain,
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
            // Lush watercolor mossy daisy border tucked softly across the lower
            // edge of the pot so the pot feels petite & nestled in the garden!
            Positioned(
              left: imgRect.left + (imgRect.width - mossW) * 0.5,
              top: treeBottom - mossH * 0.90,
              width: mossW,
              height: mossH,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/icons/furn_moss_base.png',
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
            ),
            // Ground floor cat admiring the garden!
            AnimatedBuilder(
              animation: widget.ambient,
              builder: (_, _) {
                final breath =
                    1.0 + sin(widget.ambient.value * 2 * pi * 1.4) * 0.025;
                return Positioned(
                  left: imgRect.left + imgRect.width * 0.08,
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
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
                        Expanded(
                          child: Text(
                            '${_stageNames[stage]} (${stage + 1}/8)',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF4E362C),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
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
