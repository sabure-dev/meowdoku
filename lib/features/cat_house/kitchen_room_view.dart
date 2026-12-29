import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/feedback/feedback_service.dart';
import 'cat_accessory_placement.dart';
import 'room_ambient_overlay.dart';

/// Fourth room inside the **Кото-дом**: the sunlit **Кухня / Чайный уголок**.
/// Features:
/// - Hand-painted watercolor kitchen (`room_kitchen.jpg`) with warm pendant
///   lamp glow & smooth night/weather tinting!
/// - Delicate animated **steam curls** rising from the cream ceramic teapot!
/// - Daily **«Заварить чай»** ritual (`+15 🐾` & `+10` cat mood, tap teapot or button)!
/// - **Рыжик** & **Британец** relaxing on the pastel runner rug in their
///   personal accessories!
class KitchenRoomView extends StatefulWidget {
  const KitchenRoomView({
    super.key,
    required this.ambient,
    this.showNight = false,
    this.windowId = 'win_sunny',
    this.catAccessories = const <String, String>{},
    this.canBrewTea = false,
    this.isVisiting = false,
    this.onBrewTea,
    this.feedback,
    this.onTapStatus,
  });

  final Animation<double> ambient;
  final bool showNight;
  final String windowId;
  final Map<String, String> catAccessories;
  final bool canBrewTea;
  final bool isVisiting;
  final VoidCallback? onBrewTea;
  final FeedbackService? feedback;
  final ValueChanged<String>? onTapStatus;

  @override
  State<KitchenRoomView> createState() => _KitchenRoomViewState();
}

class _KitchenRoomViewState extends State<KitchenRoomView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _steamBurst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  static const Color _nightSpriteTint = Color(0xFFB4BBD8);

  @override
  void dispose() {
    _steamBurst.dispose();
    super.dispose();
  }

  void _tapTeapot() {
    if (widget.isVisiting) {
      widget.feedback?.uiPop();
      _steamBurst.forward(from: 0);
      widget.onTapStatus?.call('На кухне друга пахнет мятным чаем 🍵');
      return;
    }
    if (widget.canBrewTea && widget.onBrewTea != null) {
      widget.feedback?.levelWon();
      _steamBurst.forward(from: 0);
      widget.onBrewTea!();
    } else {
      widget.feedback?.uiPop();
      _steamBurst.forward(from: 0);
      widget.onTapStatus?.call('Чай уже заварен на сегодня — загляните завтра 🍵');
    }
  }

  @override
  Widget build(BuildContext context) {
    final weatherTint = widget.showNight
        ? const Color(0xFF1D2448).withValues(alpha: 0.42)
        : switch (widget.windowId) {
            'win_sunset' => const Color(0xFFFF964D).withValues(alpha: 0.18),
            'win_snow' => const Color(0xFF9AC5E8).withValues(alpha: 0.14),
            'win_rain' => const Color(0xFF5D768E).withValues(alpha: 0.20),
            'win_sakura' => const Color(0xFFF6B4CA).withValues(alpha: 0.12),
            _ => Colors.transparent,
          };

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final imgRect = RoomAmbientOverlayPainter.coverRect(size);
        final catSize = imgRect.width * 0.19;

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
                // 1. Hand-painted sunlit kitchen background.
                Image.asset(
                  'assets/icons/room_kitchen.jpg',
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
                // 2. Soft pendant lamp glow & rising teapot steam curls!
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: Listenable.merge(<Listenable>[
                      widget.ambient,
                      _steamBurst,
                    ]),
                    builder: (_, _) => CustomPaint(
                      size: size,
                      painter: _KitchenAtmospherePainter(
                        t: widget.ambient.value,
                        burst: _steamBurst.value,
                        imgRect: imgRect,
                        showNight: widget.showNight,
                      ),
                    ),
                  ),
                ),
                // 3. Tappable ceramic teapot on the left counter!
                Positioned(
                  left: imgRect.left + imgRect.width * 0.08,
                  top: imgRect.top + imgRect.height * 0.43,
                  width: imgRect.width * 0.19,
                  height: imgRect.height * 0.13,
                  child: GestureDetector(
                    onTap: _tapTeapot,
                    behavior: HitTestBehavior.translucent,
                    child: const SizedBox.expand(),
                  ),
                ),
                // 4. Two cozy kitchen cats (wearing personal accessories!).
                AnimatedBuilder(
                  animation: widget.ambient,
                  builder: (_, _) {
                    final breath =
                        1.0 + sin(widget.ambient.value * 2 * pi * 1.3) * 0.022;
                    return Positioned(
                      left: imgRect.left + imgRect.width * 0.25,
                      top:
                          imgRect.top + imgRect.height * 0.855 - 0.953 * catSize,
                      width: catSize,
                      height: catSize,
                      child: GestureDetector(
                        onTap: () {
                          widget.feedback?.uiPop();
                          widget.onTapStatus?.call(
                            'Рыжик ждёт свежий круассан 🥐',
                          );
                        },
                        child: ColorFiltered(
                          colorFilter: tintFilter,
                          child: Transform.scale(
                            alignment: Alignment.bottomCenter,
                            scaleY: breath,
                            child: buildCatWithAccessory(
                              asset: 'assets/icons/house_apricot_sit.png',
                              pose: 'sit',
                              accessoryId:
                                  widget.catAccessories['ginger_cat'] ??
                                  'acc_none',
                              boxSize: catSize,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                AnimatedBuilder(
                  animation: widget.ambient,
                  builder: (_, _) {
                    final breath =
                        1.0 + sin(widget.ambient.value * 2 * pi * 1.1 + 1) * 0.022;
                    return Positioned(
                      left: imgRect.left + imgRect.width * 0.54,
                      top:
                          imgRect.top + imgRect.height * 0.865 - 0.953 * catSize,
                      width: catSize,
                      height: catSize,
                      child: GestureDetector(
                        onTap: () {
                          widget.feedback?.uiPop();
                          widget.onTapStatus?.call(
                            'Британец греется у тёплой кружки ☕',
                          );
                        },
                        child: ColorFiltered(
                          colorFilter: tintFilter,
                          child: Transform.scale(
                            alignment: Alignment.bottomCenter,
                            scaleY: breath,
                            child: buildCatWithAccessory(
                              asset: 'assets/icons/house_british_sleep.png',
                              pose: 'sleep',
                              accessoryId:
                                  widget.catAccessories['british'] ??
                                  'acc_none',
                              boxSize: catSize,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                // 5. Compact top pill with daily tea ritual button!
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
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.local_cafe_rounded,
                          size: 16,
                          color: Color(0xFFB36E18),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            widget.isVisiting
                                ? 'Чайный уголок друга'
                                : (widget.canBrewTea
                                      ? 'Чайник согрелся — пора заварить!'
                                      : 'Сегодня чай уже заварен'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF4E362C),
                            ),
                          ),
                        ),
                        if (!widget.isVisiting && widget.canBrewTea) ...<Widget>[
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: _tapTeapot,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFE5B8),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Заварить +15 🐾',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF8C5312),
                                ),
                              ),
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
      },
    );
  }
}

class _KitchenAtmospherePainter extends CustomPainter {
  const _KitchenAtmospherePainter({
    required this.t,
    required this.burst,
    required this.imgRect,
    required this.showNight,
  });

  final double t;
  final double burst;
  final Rect imgRect;
  final bool showNight;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Warm hanging pendant lamp glow!
    final bulb = Offset(
      imgRect.left + imgRect.width * 0.50,
      imgRect.top + imgRect.height * 0.175,
    );
    final pulse = 0.90 + 0.10 * sin(t * 2 * pi * 1.3);
    final rad = (showNight ? 72.0 : 40.0) * pulse;
    canvas.drawCircle(
      bulb,
      rad,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0xFFFFE38A).withValues(alpha: showNight ? 0.45 : 0.22),
            const Color(0xFFFFD166).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: bulb, radius: rad)),
    );

    // 2. Soft curling steam wisps above the ceramic teapot spout!
    final spout = Offset(
      imgRect.left + imgRect.width * 0.145,
      imgRect.top + imgRect.height * 0.478,
    );
    for (var i = 0; i < 3; i++) {
      final p = ((t * 1.4 + i * 0.33) % 1.0);
      final alpha = sin(p * pi) * (0.48 + (burst > 0 ? 0.28 : 0.0));
      final dx = sin(p * pi * 2.5 + i) * 7.0;
      final dy = -p * 38.0;
      canvas.drawCircle(
        spout + Offset(dx, dy),
        4.5 + p * 6.5,
        Paint()..color = Colors.white.withValues(alpha: alpha.clamp(0.0, 0.72)),
      );
    }

    // 3. Extra warm heart/sparkle burst when brewing tea!
    if (burst > 0.01) {
      final bAlpha = (1.0 - burst).clamp(0.0, 1.0);
      for (var i = 0; i < 7; i++) {
        final angle = -pi * 0.85 + i * (pi * 0.70 / 6);
        final dist = 12 + burst * 48;
        final pt = spout + Offset(cos(angle) * dist, sin(angle) * dist);
        canvas.drawCircle(
          pt,
          3.6 * bAlpha + 1.2,
          Paint()
            ..color = const Color(0xFFFFC971).withValues(alpha: bAlpha * 0.85),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KitchenAtmospherePainter old) =>
      old.t != t || old.burst != burst || old.showNight != showNight;
}
