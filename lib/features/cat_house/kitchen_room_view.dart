import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/feedback/feedback_service.dart';
import 'alive_room_cat.dart';
import 'draggable_room_prop.dart';
import 'room_ambient_overlay.dart';

/// Fourth room inside the **Кото-дом**: the sunlit **Кухня / Чайный уголок**.
/// Features:
/// - Hand-painted watercolor kitchen (`room_kitchen.jpg`) with warm pendant
///   lamp glow & smooth night/weather tinting!
/// - Delicate animated **steam curls** rising from the cream teapot!
/// - Daily **«Заварить чай»** ritual (`+15 🐾` & `+10` cat mood)!
/// - Buyable, draggable & flippable (`⇄`) straight-on watercolor kitchen decor:
///   `kitchen_cake`, `kitchen_breadbox` (croissant plate), `kitchen_toaster`, `kitchen_stool`!
class KitchenRoomView extends StatefulWidget {
  const KitchenRoomView({
    super.key,
    required this.ambient,
    this.showNight = false,
    this.windowId = 'win_sunny',
    this.kitchenItems = const <String>{},
    this.catAccessories = const <String, String>{},
    this.designMode = false,
    this.furnitureLayout = const <String, Offset>{},
    this.furnitureFlips = const <String>{},
    this.onMoveItem,
    this.onFlipItem,
    this.onResetLayout,
    this.canBrewTea = false,
    this.isVisiting = false,
    this.onBrewTea,
    this.feedback,
    this.onTapStatus,
  });

  final Animation<double> ambient;
  final bool showNight;
  final String windowId;
  final Set<String> kitchenItems;
  final Map<String, String> catAccessories;
  final bool designMode;
  final Map<String, Offset> furnitureLayout;
  final Set<String> furnitureFlips;
  final void Function(String key, Offset pos)? onMoveItem;
  final ValueChanged<String>? onFlipItem;
  final VoidCallback? onResetLayout;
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
  final Map<String, Offset> _localDrag = <String, Offset>{};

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

  Widget _prop({
    required Rect imgRect,
    required String keyId,
    required String asset,
    required Offset defPos,
    required double widthN,
    required double aspect,
    required ColorFilter tintFilter,
    double minY = 0.50,
    double maxY = 0.96,
    VoidCallback? onTap,
  }) {
    final pos = _localDrag[keyId] ?? widget.furnitureLayout[keyId] ?? defPos;
    return DraggableRoomProp(
      imgRect: imgRect,
      layoutKey: keyId,
      asset: asset,
      pos: pos,
      widthN: widthN,
      aspect: aspect,
      flipped: widget.furnitureFlips.contains(keyId),
      designMode: widget.designMode,
      tintFilter: tintFilter,
      minY: minY,
      maxY: maxY,
      onDragDelta: (p) => setState(() => _localDrag[keyId] = p),
      onDragEnd: () {
        final p = _localDrag.remove(keyId);
        if (p != null) widget.onMoveItem?.call(keyId, p);
      },
      onFlip: () => widget.onFlipItem?.call(keyId),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final weatherTint = roomWeatherTint(widget.windowId, widget.showNight);

    final hasCake = widget.kitchenItems.contains('kitchen_cake');
    final hasCroissants = widget.kitchenItems.contains('kitchen_breadbox');
    final hasToaster = widget.kitchenItems.contains('kitchen_toaster');
    final hasStool = widget.kitchenItems.contains('kitchen_stool');
    final stoolPos =
        _localDrag['k_stool'] ??
        widget.furnitureLayout['k_stool'] ??
        const Offset(0.06, 0.85);
    final stoolFlipped = widget.furnitureFlips.contains('k_stool');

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
                        windowId: widget.windowId,
                        showNight: widget.showNight,
                      ),
                    ),
                  ),
                ),
                // 3. Tappable ceramic teapot on the left counter!
                if (!widget.designMode)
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
                // 4. Buyable, draggable & flippable Kitchen decor!
                if (hasCake)
                  _prop(
                    imgRect: imgRect,
                    keyId: 'k_cake',
                    asset: 'assets/icons/kitchen_cake.png',
                    defPos: const Offset(0.45, 0.56),
                    widthN: 0.16,
                    aspect: 1.0206,
                    tintFilter: tintFilter,
                    onTap: () {
                      widget.feedback?.uiPop();
                      widget.onTapStatus?.call(
                        'Свежий клубничный тортик 🍰',
                      );
                    },
                  ),
                if (hasCroissants)
                  _prop(
                    imgRect: imgRect,
                    keyId: 'k_bread',
                    asset: 'assets/icons/kitchen_breadbox.png',
                    defPos: const Offset(0.41, 0.556),
                    widthN: 0.175,
                    aspect: 1.7888,
                    tintFilter: tintFilter,
                    onTap: () {
                      widget.feedback?.uiPop();
                      widget.onTapStatus?.call(
                        'Хрустящие круассаны к утреннему чаю 🥐',
                      );
                    },
                  ),
                if (hasToaster)
                  _prop(
                    imgRect: imgRect,
                    keyId: 'k_toaster',
                    asset: 'assets/icons/kitchen_toaster.png',
                    defPos: const Offset(0.26, 0.556),
                    widthN: 0.135,
                    aspect: 0.9827,
                    tintFilter: tintFilter,
                    onTap: () {
                      widget.feedback?.uiPop();
                      widget.onTapStatus?.call(
                        'Щёлк! Тосты с маслом готовы 🍞',
                      );
                    },
                  ),
                if (hasStool)
                  _prop(
                    imgRect: imgRect,
                    keyId: 'k_stool',
                    asset: 'assets/icons/kitchen_stool.png',
                    defPos: const Offset(0.06, 0.85),
                    widthN: 0.18,
                    aspect: 0.8017,
                    tintFilter: tintFilter,
                    minY: 0.65,
                  ),
                // 5. Two living kitchen cats: Apricot sits happily on the gingham
                // stool when placed (following drag & flip live!) and reacts to treats!
                Builder(
                  builder: (_) {
                    final sw = imgRect.width * 0.18;
                    final sh = sw / 0.8017;
                    final sLeft = imgRect.left + imgRect.width * stoolPos.dx;
                    final sTop =
                        imgRect.top + imgRect.height * stoolPos.dy - sh;
                    final left = hasStool
                        ? sLeft + sw * 0.50 - catSize * 0.5
                        : imgRect.left + imgRect.width * 0.27;
                    final top = hasStool
                        ? sTop + sh * 0.22 - 0.953 * catSize
                        : imgRect.top + imgRect.height * 0.855 - 0.953 * catSize;
                    final apricotBubbles = <String>[
                      if (hasCake) '🍰',
                      if (hasCroissants) '🥐',
                      if (hasToaster) '🍞',
                      'Мрр…',
                      '♥',
                    ];
                    return Positioned(
                      left: left,
                      top: top,
                      width: catSize,
                      height: catSize,
                      child: AliveRoomCat(
                        asset: 'assets/icons/house_apricot_sit.png',
                        pose: 'sit',
                        accessoryId:
                            widget.catAccessories['ginger_cat'] ?? 'acc_none',
                        boxSize: catSize,
                        ambient: widget.ambient,
                        tintFilter: tintFilter,
                        flipX: hasStool && stoolFlipped,
                        bubbles: apricotBubbles,
                        onTap: () {
                          widget.feedback?.uiPop();
                          widget.onTapStatus?.call(
                            hasCake
                                ? 'Рыжик присматривает кусочек торта 🍰'
                                : (hasCroissants
                                      ? 'Рыжик ждёт свежий круассан 🥐'
                                      : 'Рыжик греется у чайника ☕'),
                          );
                        },
                      ),
                    );
                  },
                ),
                Positioned(
                  left: imgRect.left + imgRect.width * 0.56,
                  top: imgRect.top + imgRect.height * 0.865 - 0.953 * catSize,
                  width: catSize,
                  height: catSize,
                  child: AliveRoomCat(
                    asset: 'assets/icons/house_british_sleep.png',
                    pose: 'sleep',
                    accessoryId:
                        widget.catAccessories['british'] ?? 'acc_none',
                    boxSize: catSize,
                    ambient: widget.ambient,
                    tintFilter: tintFilter,
                    phaseOffset: 1.0,
                    bubbles: const <String>['zZz', '☕', 'Мрр…', '♥'],
                    onTap: () {
                      widget.feedback?.uiPop();
                      widget.onTapStatus?.call(
                        'Британец греется у тёплой кружки ☕',
                      );
                    },
                  ),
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
                // 6. Compact top pill with daily tea ritual button!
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
    required this.windowId,
    required this.showNight,
  });

  final double t;
  final double burst;
  final Rect imgRect;
  final String windowId;
  final bool showNight;

  void _paintSteam(Canvas canvas, Offset spout) {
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
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Synced outside weather strictly inside the 4 individual glass panes of the kitchen window!
    final kGlass = Rect.fromLTWH(
      imgRect.left + imgRect.width * 0.362,
      imgRect.top + imgRect.height * 0.233,
      imgRect.width * 0.276,
      imgRect.height * 0.233,
    );
    final midX = kGlass.left + kGlass.width * 0.50;
    final midY = kGlass.top + kGlass.height * 0.50;
    final barX = imgRect.width * 0.011;
    final barY = imgRect.height * 0.008;
    paintWindowWeather(
      canvas,
      glassRect: kGlass,
      t: t,
      windowId: windowId,
      showNight: showNight,
      paneClips: <Rect>[
        Rect.fromLTRB(kGlass.left, kGlass.top, midX - barX, midY - barY),
        Rect.fromLTRB(midX + barX, kGlass.top, kGlass.right, midY - barY),
        Rect.fromLTRB(kGlass.left, midY + barY, midX - barX, kGlass.bottom),
        Rect.fromLTRB(midX + barX, midY + barY, kGlass.right, kGlass.bottom),
      ],
      count: 14,
    );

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

    final spout = Offset(
      imgRect.left + imgRect.width * 0.145,
      imgRect.top + imgRect.height * 0.478,
    );
    _paintSteam(canvas, spout);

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
      old.t != t ||
      old.burst != burst ||
      old.windowId != windowId ||
      old.showNight != showNight;
}
