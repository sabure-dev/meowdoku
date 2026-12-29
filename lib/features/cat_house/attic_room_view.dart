import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/feedback/feedback_service.dart';
import '../profile/postcards_sheet.dart';
import '../settings/app_settings_controller.dart';
import 'cat_accessory_placement.dart';
import 'draggable_room_prop.dart';
import 'room_ambient_overlay.dart';

/// Third room inside the **Кото-дом**: the dreamy **Звёздный чердак**.
/// Features:
/// - **4 twinkling constellations** inside the arched skylight glass,
///   unlocked by flawless (no-mistake) puzzle wins!
/// - **Live cork pinboard** displaying up to 4 miniature unlocked postcards!
/// - Buyable, draggable & flippable (`⇄`) watercolor attic decor:
///   `attic_moon_lamp` (glows softly!), `attic_cushion`, `attic_globe`, `attic_books`!
/// - Cozy cats admiring the moonlit attic wearing their personal accessories!
class AtticRoomView extends StatefulWidget {
  const AtticRoomView({
    super.key,
    required this.settings,
    required this.ambient,
    this.windowId = 'win_sunny',
    this.showNight = false,
    this.atticItems = const <String>{},
    this.catAccessories = const <String, String>{},
    this.designMode = false,
    this.furnitureLayout = const <String, Offset>{},
    this.furnitureFlips = const <String>{},
    this.onMoveItem,
    this.onFlipItem,
    this.onResetLayout,
    this.feedback,
    this.onTapStatus,
    this.visitFlawlessWins,
    this.visitPostcards,
  });

  final AppSettingsController settings;
  final Animation<double> ambient;
  final String windowId;
  final bool showNight;
  final Set<String> atticItems;
  final Map<String, String> catAccessories;
  final bool designMode;
  final Map<String, Offset> furnitureLayout;
  final Set<String> furnitureFlips;
  final void Function(String key, Offset pos)? onMoveItem;
  final ValueChanged<String>? onFlipItem;
  final VoidCallback? onResetLayout;
  final FeedbackService? feedback;
  final ValueChanged<String>? onTapStatus;
  final int? visitFlawlessWins;
  final List<String>? visitPostcards;

  @override
  State<AtticRoomView> createState() => _AtticRoomViewState();
}

class _AtticRoomViewState extends State<AtticRoomView> {
  final Map<String, Offset> _localDrag = <String, Offset>{};

  static const Color _nightSpriteTint = Color(0xFFB4BBD8);

  static const List<({String name, int requiredFlawless})> _constellations =
      <({String name, int requiredFlawless})>[
        (name: 'Клубок', requiredFlawless: 1),
        (name: 'Лапка', requiredFlawless: 5),
        (name: 'Полумесяц', requiredFlawless: 15),
        (name: 'Корона', requiredFlawless: 30),
      ];

  Widget _prop({
    required Rect imgRect,
    required String keyId,
    required String asset,
    required Offset defPos,
    required double widthN,
    required double aspect,
    required ColorFilter tintFilter,
    Color? glowColor,
    VoidCallback? onTap,
  }) {
    final pos =
        _localDrag[keyId] ?? widget.furnitureLayout[keyId] ?? defPos;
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
      glowColor: glowColor,
      minY: 0.56,
      maxY: 0.96,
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
    final isVisiting = widget.visitFlawlessWins != null;
    final flawless = widget.visitFlawlessWins ?? widget.settings.flawlessWins;
    final unlocked = _constellations
        .where((c) => flawless >= c.requiredFlawless)
        .length;
    final nextGoal = unlocked < _constellations.length
        ? _constellations[unlocked].requiredFlawless
        : null;
    final unlockedPostcards =
        widget.visitPostcards ?? PostcardsSheet.unlockedAssets(widget.settings);

    final hasLamp = widget.atticItems.contains('attic_moon_lamp');
    final hasCushion = widget.atticItems.contains('attic_cushion');
    final hasGlobe = widget.atticItems.contains('attic_globe');
    final hasBooks = widget.atticItems.contains('attic_books');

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
                // 1. Hand-painted starry attic background.
                Image.asset(
                  'assets/icons/room_attic.jpg',
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
                if (roomWeatherTint(widget.windowId, widget.showNight) !=
                    Colors.transparent)
                  IgnorePointer(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 480),
                      color: roomWeatherTint(widget.windowId, widget.showNight),
                    ),
                  ),
                // 2. Window-synced weather, constellations & lantern glow!
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: widget.ambient,
                    builder: (_, _) => CustomPaint(
                      size: size,
                      painter: _AtticAtmospherePainter(
                        t: widget.ambient.value,
                        imgRect: imgRect,
                        windowId: widget.windowId,
                        unlockedCount: unlocked,
                        showNight: widget.showNight,
                      ),
                    ),
                  ),
                ),
                // 3. Cork pinboard displaying up to 4 unlocked mini-postcards!
                Positioned(
                  left: imgRect.left + imgRect.width * 0.125,
                  top: imgRect.top + imgRect.height * 0.422,
                  width: imgRect.width * 0.125,
                  height: imgRect.height * 0.118,
                  child: GestureDetector(
                    onTap: isVisiting
                        ? () => widget.onTapStatus?.call(
                            'Открыток у друга: ${unlockedPostcards.length}/8',
                          )
                        : () {
                            widget.feedback?.uiPop();
                            PostcardsSheet.show(context, widget.settings);
                          },
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        for (
                          var i = 0;
                          i < min(4, unlockedPostcards.length);
                          i++
                        )
                          Positioned(
                            left: (i.isEven ? 1.0 : null),
                            right: (i.isOdd ? 1.0 : null),
                            top: (i < 2 ? 3.0 : null),
                            bottom: (i >= 2 ? 3.0 : null),
                            width: imgRect.width * 0.056,
                            height: imgRect.height * 0.048,
                            child: Transform.rotate(
                              angle: (i.isEven ? -0.08 : 0.09) *
                                  (i < 2 ? 1.0 : -0.7),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.3,
                                  ),
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.18,
                                      ),
                                      blurRadius: 3,
                                    ),
                                  ],
                                ),
                                child: Image.asset(
                                  unlockedPostcards[i],
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                // 4. Buyable, draggable & flippable Attic decor!
                if (hasCushion)
                  _prop(
                    imgRect: imgRect,
                    keyId: 'a_cushion',
                    asset: 'assets/icons/attic_cushion.png',
                    defPos: const Offset(0.14, 0.87),
                    widthN: 0.24,
                    aspect: 1.3429,
                    tintFilter: tintFilter,
                  ),
                if (hasBooks)
                  _prop(
                    imgRect: imgRect,
                    keyId: 'a_books',
                    asset: 'assets/icons/attic_books.png',
                    defPos: const Offset(0.76, 0.83),
                    widthN: 0.18,
                    aspect: 0.8725,
                    tintFilter: tintFilter,
                  ),
                if (hasGlobe)
                  _prop(
                    imgRect: imgRect,
                    keyId: 'a_globe',
                    asset: 'assets/icons/attic_globe.png',
                    defPos: const Offset(0.68, 0.74),
                    widthN: 0.15,
                    aspect: 0.6888,
                    tintFilter: tintFilter,
                    onTap: () {
                      widget.feedback?.uiPop();
                      widget.onTapStatus?.call(
                        'Созвездия открываются за победы без ошибок ✨',
                      );
                    },
                  ),
                if (hasLamp)
                  _prop(
                    imgRect: imgRect,
                    keyId: 'a_lamp',
                    asset: 'assets/icons/attic_moon_lamp.png',
                    defPos: const Offset(0.10, 0.72),
                    widthN: 0.15,
                    aspect: 0.7091,
                    tintFilter: tintFilter,
                    glowColor: widget.showNight
                        ? const Color(0xFFFFE58A)
                        : const Color(0xFFFFE58A).withValues(alpha: 0.45),
                  ),
                // 5. Two cozy attic cats enjoying the stars (with personal accessories!).
                AnimatedBuilder(
                  animation: widget.ambient,
                  builder: (_, _) {
                    final breath =
                        1.0 + sin(widget.ambient.value * 2 * pi * 1.2) * 0.022;
                    return Positioned(
                      left: imgRect.left + imgRect.width * 0.34,
                      top:
                          imgRect.top + imgRect.height * 0.865 - 0.953 * catSize,
                      width: catSize,
                      height: catSize,
                      child: GestureDetector(
                        onTap: () {
                          widget.feedback?.uiPop();
                          widget.onTapStatus?.call(
                            'Трёхцветная считает звёздочки ✨',
                          );
                        },
                        child: ColorFiltered(
                          colorFilter: tintFilter,
                          child: Transform.scale(
                            alignment: Alignment.bottomCenter,
                            scaleY: breath,
                            child: buildCatWithAccessory(
                              asset: 'assets/icons/house_calico_sleep.png',
                              pose: 'sleep',
                              accessoryId:
                                  widget.catAccessories['calico'] ?? 'acc_none',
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
                        1.0 +
                        sin(widget.ambient.value * 2 * pi * 1.4 + 1.2) * 0.02;
                    return Positioned(
                      left: imgRect.left + imgRect.width * 0.56,
                      top:
                          imgRect.top + imgRect.height * 0.855 - 0.953 * catSize,
                      width: catSize,
                      height: catSize,
                      child: GestureDetector(
                        onTap: () {
                          widget.feedback?.uiPop();
                          widget.onTapStatus?.call(
                            'Котик смотрит в телескоп на луну 🌙',
                          );
                        },
                        child: ColorFiltered(
                          colorFilter: tintFilter,
                          child: Transform.scale(
                            alignment: Alignment.bottomCenter,
                            scaleY: breath,
                            child: buildCatWithAccessory(
                              asset: 'assets/icons/house_tuxedo_sit.png',
                              pose: 'sit',
                              accessoryId:
                                  widget.catAccessories['cat'] ?? 'acc_none',
                              boxSize: catSize,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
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
                // 6. Compact top pill showing constellation mastery & postcards shortcut.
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
                          Icons.nights_stay_rounded,
                          size: 16,
                          color: Color(0xFF5D66A8),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            nextGoal == null
                                ? 'Все 4 созвездия открыты! ✨'
                                : 'Созвездия: $unlocked/4  •  чисто $flawless/$nextGoal',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF4E362C),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: isVisiting
                              ? null
                              : () {
                                  widget.feedback?.uiPop();
                                  PostcardsSheet.show(
                                    context,
                                    widget.settings,
                                  );
                                },
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3ECFF),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Открытки ${unlockedPostcards.length}/8',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF5D3F90),
                              ),
                            ),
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

class _AtticAtmospherePainter extends CustomPainter {
  const _AtticAtmospherePainter({
    required this.t,
    required this.imgRect,
    required this.windowId,
    required this.unlockedCount,
    required this.showNight,
  });

  final double t;
  final Rect imgRect;
  final String windowId;
  final int unlockedCount;
  final bool showNight;

  @override
  void paint(Canvas canvas, Size size) {
    // Synced outside weather strictly inside the pixel-verified arched attic glass!
    // Uses soft dusk gradient for `win_sunset` so no fake sun covers the crescent moon!
    paintWindowWeather(
      canvas,
      glassRect: Rect.fromLTWH(
        imgRect.left + imgRect.width * 0.343,
        imgRect.top + imgRect.height * 0.257,
        imgRect.width * 0.314,
        imgRect.height * 0.355,
      ),
      t: t,
      windowId: windowId,
      showNight: showNight,
      archedTop: true,
      isTwilightWindow: true,
      count: 14,
    );

    final win = Rect.fromLTWH(
      imgRect.left + imgRect.width * 0.34,
      imgRect.top + imgRect.height * 0.26,
      imgRect.width * 0.32,
      imgRect.height * 0.24,
    );
    final linePaint = Paint()
      ..color = const Color(0xFFFFE599).withValues(alpha: showNight ? 0.65 : 0.40)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    const constellations = <List<Offset>>[
      <Offset>[
        Offset(0.18, 0.22),
        Offset(0.32, 0.14),
        Offset(0.38, 0.28),
        Offset(0.24, 0.35),
        Offset(0.18, 0.22),
      ],
      <Offset>[
        Offset(0.55, 0.25),
        Offset(0.62, 0.13),
        Offset(0.71, 0.18),
        Offset(0.66, 0.31),
        Offset(0.55, 0.25),
      ],
      <Offset>[
        Offset(0.16, 0.56),
        Offset(0.22, 0.68),
        Offset(0.34, 0.72),
        Offset(0.29, 0.59),
      ],
      <Offset>[
        Offset(0.54, 0.52),
        Offset(0.60, 0.43),
        Offset(0.68, 0.50),
        Offset(0.76, 0.42),
        Offset(0.82, 0.53),
      ],
    ];

    for (var i = 0; i < unlockedCount && i < constellations.length; i++) {
      final pts = constellations[i]
          .map(
            (p) => Offset(win.left + win.width * p.dx, win.top + win.height * p.dy),
          )
          .toList();
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var k = 1; k < pts.length; k++) {
        path.lineTo(pts[k].dx, pts[k].dy);
      }
      canvas.drawPath(path, linePaint);
      for (var k = 0; k < pts.length; k++) {
        final pulse = 0.72 + 0.28 * sin(t * 2 * pi * 2 + i * 1.4 + k);
        canvas.drawCircle(
          pts[k],
          4.4 * pulse,
          Paint()
            ..color = const Color(0xFFFFE599).withValues(alpha: 0.38 * pulse),
        );
        canvas.drawCircle(
          pts[k],
          1.9,
          Paint()..color = const Color(0xFFFFFBE6),
        );
      }
    }

    final lantern = Offset(
      imgRect.left + imgRect.width * 0.808,
      imgRect.top + imgRect.height * 0.456,
    );
    final lPulse = 0.88 + 0.12 * sin(t * 2 * pi * 1.6);
    final lRad = (showNight ? 42.0 : 26.0) * lPulse;
    canvas.drawCircle(
      lantern,
      lRad,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0xFFFFE082).withValues(alpha: showNight ? 0.52 : 0.28),
            const Color(0xFFFFC14D).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: lantern, radius: lRad)),
    );
  }

  @override
  bool shouldRepaint(covariant _AtticAtmospherePainter old) =>
      old.t != t ||
      old.windowId != windowId ||
      old.unlockedCount != unlockedCount ||
      old.showNight != showNight;
}
