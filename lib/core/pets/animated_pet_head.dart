import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'pet_media_widgets.dart';
import 'pet_skin.dart';

/// Brings any [PetSkin] (SVG or custom photo) to life with seamless breathing,
/// smooth head tilt (integer harmonics — zero loop jump!), looking around,
/// playful winking/blinking, and a joyful hop + floating heart when poked.
class AnimatedPetHead extends StatefulWidget {
  const AnimatedPetHead({
    super.key,
    required this.skin,
    this.size,
    this.seed = 0,
    this.enablePoke = false,
    this.ambientIdle = true,
  });

  final PetSkin skin;
  final double? size;

  /// Stagger seed so multiple pets on a board animate out of phase.
  final int seed;

  /// When true, tapping the pet triggers a happy hop and floating heart.
  final bool enablePoke;

  /// Enables gentle continuous idle animations.
  final bool ambientIdle;

  @override
  State<AnimatedPetHead> createState() => _AnimatedPetHeadState();
}

class _AnimatedPetHeadState extends State<AnimatedPetHead>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _pokeController;
  late final double _phase;
  late final int _personality; // 0 = breath+tilt, 1 = bouncy, 2 = cozy sway

  @override
  void initState() {
    super.initState();
    final rng = Random(widget.seed * 7919 + 13);
    _phase = rng.nextDouble() * pi * 2;
    _personality = widget.seed.abs() % 3;

    // One full smooth 6.4s cycle so looking around and winking feel unhurried.
    _idleController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 6000 + (_personality * 600)),
    );
    _pokeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.ambientIdle && !disable) {
      if (!_idleController.isAnimating) {
        _idleController.repeat();
      }
    } else {
      _idleController.stop();
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    _pokeController.dispose();
    super.dispose();
  }

  void _triggerPoke() {
    _pokeController.forward(from: 0);
  }

  /// Smooth bump curve peaking at 1.0 around [center] with half-width [width].
  static double _smoothBump(double u, double center, double width) {
    var d = (u - center).abs();
    if (d > 0.5) d = 1.0 - d; // wrap seamlessly across 1.0 -> 0.0
    if (d >= width) return 0.0;
    final x = d / width;
    return 0.5 * (1.0 + cos(x * pi));
  }

  @override
  Widget build(BuildContext context) {
    final isCatSvg =
        !widget.skin.hasCustomHead &&
        (widget.skin.id == 'cat' || widget.skin.id == 'ginger_cat');

    Widget body = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _idleController,
        _pokeController,
      ]),
      builder: (context, child) {
        // Normalized seamless phase u in [0, 1) and angle t = 2*pi*u.
        // ONLY integer multiples of t are used -> 100% seamless loop, zero snap!
        final u = (_idleController.value + _phase / (2 * pi)) % 1.0;
        final t = u * 2 * pi;

        final double breath = sin(2 * t) * 0.028;
        final double scaleX = 1.0 - breath * 0.65;
        final double scaleY = 1.0 + breath;

        double tilt = 0.0;
        double hopY = 0.0;
        if (_personality == 0) {
          tilt = sin(t) * 0.06;
        } else if (_personality == 1) {
          final hopWave = max(0.0, sin(2 * t));
          hopY = -hopWave * hopWave * 2.0;
          tilt = sin(t) * 0.04;
        } else {
          tilt = sin(t) * 0.05;
          hopY = -(0.5 - 0.5 * cos(2 * t)) * 1.4;
        }

        // Smoothly look left -> center -> right -> center during the cycle.
        final lookLeft = _smoothBump(u, 0.22, 0.14);
        final lookRight = _smoothBump(u, 0.56, 0.14);
        final lookX = (lookRight - lookLeft) * 1.0;
        final lookY = -_smoothBump(u, 0.56, 0.12) * 0.35;

        // Playful wink (one eye) around u=0.38 and gentle blink around u=0.84.
        final winkAmount = _personality == 2
            ? 0.0
            : _smoothBump(u, 0.38, 0.045);
        final blinkAmount = _smoothBump(u, 0.84, 0.04);
        final leftClose = max(blinkAmount, winkAmount);
        final rightClose = blinkAmount;

        // Interactive joyful wiggle + jump when poked.
        final p = _pokeController.value;
        double pokeScaleX = 1.0;
        double pokeScaleY = 1.0;
        double pokeTilt = 0.0;
        double pokeY = 0.0;
        final pokeWink = (p > 0 && p < 1) ? sin(p * pi) : 0.0;
        if (p > 0 && p < 1) {
          final jump = sin(p * pi);
          pokeY = -jump * 10.0;
          pokeScaleY = 1.0 + jump * 0.14;
          pokeScaleX = 1.0 - jump * 0.09;
          pokeTilt = sin(p * pi * 4) * (1 - p) * 0.18;
        }

        Widget visual = child!;
        if (isCatSvg) {
          visual = Stack(
            fit: StackFit.passthrough,
            alignment: Alignment.center,
            children: <Widget>[
              visual,
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _LiveCatEyesPainter(
                      isGinger: widget.skin.id == 'ginger_cat',
                      lookX: lookX,
                      lookY: lookY,
                      leftClose: max(leftClose, pokeWink),
                      rightClose: max(rightClose, pokeWink * 0.25),
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: <Widget>[
            Transform.translate(
              offset: Offset(0, hopY + pokeY),
              child: Transform.rotate(
                angle: tilt + pokeTilt,
                child: Transform.scale(
                  scaleX: scaleX * pokeScaleX,
                  scaleY: scaleY * pokeScaleY,
                  child: visual,
                ),
              ),
            ),
            if (p > 0 && p < 1)
              Positioned(
                top: -6 - p * 22,
                child: Opacity(
                  opacity: (1 - p).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 0.7 + sin(p * pi) * 0.5,
                    child: const Icon(
                      Icons.favorite_rounded,
                      size: 16,
                      color: Color(0xFFF06A82),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      child: PetHeadWidget(skin: widget.skin, size: widget.size),
    );

    if (widget.enablePoke) {
      body = GestureDetector(
        onTap: _triggerPoke,
        behavior: HitTestBehavior.translucent,
        child: body,
      );
    }

    return body;
  }
}

/// Paints living eyes over the 100x100 kawaii cat SVG coordinate space
/// (eye centers at `(33.5, 54)` and `(66.5, 54)`).
class _LiveCatEyesPainter extends CustomPainter {
  const _LiveCatEyesPainter({
    required this.isGinger,
    required this.lookX,
    required this.lookY,
    required this.leftClose,
    required this.rightClose,
  });

  final bool isGinger;
  final double lookX;
  final double lookY;
  final double leftClose;
  final double rightClose;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100.0;
    final ox = (size.width - 100.0 * s) / 2.0;
    final oy = (size.height - 100.0 * s) / 2.0;

    Offset p(double x, double y) => Offset(ox + x * s, oy + y * s);

    _drawEye(canvas, p(33.5, 54.0), s, leftClose);
    _drawEye(canvas, p(66.5, 54.0), s, rightClose);
  }

  void _drawEye(Canvas canvas, Offset center, double s, double closeAmt) {
    final paint = Paint()..isAntiAlias = true;

    // Cover static eye region cleanly using the exact face color.
    if (isGinger) {
      paint.color = const Color(0xFFF7AC4E);
      canvas.drawCircle(center, 9.2 * s, paint);
    } else {
      paint.color = const Color(0xFFFFFFFF);
      canvas.drawCircle(center, 10.1 * s, paint);
    }

    final lidStroke = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.0 * s
      ..color = isGinger ? const Color(0xFF4A2A16) : const Color(0xFF231D29);

    if (closeAmt >= 0.55) {
      // Cute happy closed/wink arc `^`.
      final w = 6.2 * s;
      final h = (3.6 * closeAmt) * s;
      final path = Path()
        ..moveTo(center.dx - w, center.dy + 1.5 * s)
        ..quadraticBezierTo(
          center.dx,
          center.dy - h * 1.4,
          center.dx + w,
          center.dy + 1.5 * s,
        );
      canvas.drawPath(path, lidStroke);
      return;
    }

    // Open glossy eye with smooth horizontal/vertical gaze + squash when blinking.
    final openScaleY = (1.0 - closeAmt * 1.45).clamp(0.15, 1.0);
    final pupilCenter = Offset(
      center.dx + (isGinger ? lookX * 2.1 : lookX * 2.8) * s,
      center.dy + (0.8 + lookY * 1.6) * s,
    );
    final pupilR = (isGinger ? 7.3 : 6.7) * s;

    canvas.save();
    canvas.translate(pupilCenter.dx, pupilCenter.dy);
    canvas.scale(1.0, openScaleY);

    paint.color = isGinger ? const Color(0xFF3B2112) : const Color(0xFF231D29);
    canvas.drawCircle(Offset.zero, pupilR, paint);

    // Soft warm lower iris glow.
    paint.color = (isGinger ? const Color(0xFF6E4125) : const Color(0xFF493954))
        .withValues(alpha: 0.7);
    canvas.drawCircle(Offset(0, 2.2 * s), pupilR * 0.6, paint);

    // Dual starlight sparkles.
    paint.color = Colors.white;
    canvas.drawCircle(Offset(2.4 * s, -2.8 * s), 2.5 * s, paint);
    canvas.drawCircle(Offset(-2.1 * s, 2.5 * s), 1.3 * s, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiveCatEyesPainter oldDelegate) {
    return oldDelegate.isGinger != isGinger ||
        oldDelegate.lookX != lookX ||
        oldDelegate.lookY != lookY ||
        oldDelegate.leftClose != leftClose ||
        oldDelegate.rightClose != rightClose;
  }
}
