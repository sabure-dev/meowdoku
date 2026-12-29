import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/feedback/feedback_service.dart';
import 'cat_house_snapshot.dart';
import 'room_ambient_overlay.dart';

/// Second room inside the **Кото-дом**: the sunlit **Оранжерея / Садик** with
/// an **8-stage** magical cat-tree powered by completed Meowdoku levels!
/// Includes a subtle preview toggle (`Icons.visibility_rounded`) so you can
/// inspect all 8 stages at any time right in the app.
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

  // Maps 8 stages (0..7) smoothly to our 4 watercolor tree sprites & growing sizes!
  static const List<int> _spriteForStage = <int>[1, 1, 2, 2, 3, 3, 4, 4];
  static const List<double> _stageWidths = <double>[
    0.20,
    0.26,
    0.32,
    0.39,
    0.49,
    0.58,
    0.68,
    0.78,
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
    final realStage = (widget.visitTreeStage ??
            catTreeStageForLevels(widget.completedLevels))
        .clamp(0, 7);
    final stage = _previewStage ?? realStage;
    final isPreviewing = _previewStage != null;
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
        // Seated cleanly lower right in the middle of the round woven mat!
        final treeBottom = imgRect.top + imgRect.height * 0.865;
        final treeTop = treeBottom - treeH;

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.asset(
              'assets/icons/room_garden.jpg',
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
            // Soft grounded oval shadow right beneath the terracotta pot.
            Positioned(
              left: treeLeft + treeW * 0.25,
              top: treeBottom - 11,
              width: treeW * 0.50,
              height: 16,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF4E362C).withValues(alpha: 0.22),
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
                    final angle = sin(v * pi * 4) * 0.026 * (1 - v);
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
                          // Stage 5+ (1 cat sleeping on left branch)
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
                          // Stage 6+ (2nd cat sitting on right branch)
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
                          // Stage 8 (3rd cat napping on crown!)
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
            // Ground floor cat admiring the garden (pulled safely inside frame).
            AnimatedBuilder(
              animation: widget.ambient,
              builder: (_, _) {
                final breath =
                    1.0 + sin(widget.ambient.value * 2 * pi * 1.4) * 0.025;
                return Positioned(
                  left: imgRect.left + imgRect.width * 0.12,
                  top: imgRect.top + imgRect.height * 0.75,
                  width: 72,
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
            // Cozy growth stage pill at top with subtle stage preview toggle!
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
