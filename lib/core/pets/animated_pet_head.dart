import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'pet_media_widgets.dart';
import 'pet_skin.dart';

/// Eye geometry spec in each pet SVG's 100x100 viewBox.
class _PetEyeSpec {
  const _PetEyeSpec({
    required this.leftCenter,
    required this.rightCenter,
    required this.coverRadius,
    required this.coverColor,
    required this.pupilRadius,
    required this.pupilColor,
    required this.irisColor,
    required this.gazeX,
    required this.gazeY,
    required this.lidWidth,
  });

  final Offset leftCenter;
  final Offset rightCenter;
  final double coverRadius;
  final Color coverColor;
  final double pupilRadius;
  final Color pupilColor;
  final Color irisColor;
  final double gazeX;
  final double gazeY;
  final double lidWidth;

  static _PetEyeSpec? forSkinId(String id) => switch (id) {
    'cat' => const _PetEyeSpec(
      leftCenter: Offset(33.5, 54.0),
      rightCenter: Offset(66.5, 54.0),
      coverRadius: 10.1,
      coverColor: Color(0xFFFFFFFF),
      pupilRadius: 6.7,
      pupilColor: Color(0xFF231D29),
      irisColor: Color(0xFF493954),
      gazeX: 2.8,
      gazeY: 1.6,
      lidWidth: 6.2,
    ),
    'ginger_cat' => const _PetEyeSpec(
      leftCenter: Offset(33.5, 54.0),
      rightCenter: Offset(66.5, 54.0),
      coverRadius: 9.2,
      coverColor: Color(0xFFF7AC4E),
      pupilRadius: 7.3,
      pupilColor: Color(0xFF3B2112),
      irisColor: Color(0xFF6E4125),
      gazeX: 2.1,
      gazeY: 1.5,
      lidWidth: 6.2,
    ),
    'corgi' => const _PetEyeSpec(
      leftCenter: Offset(35.0, 51.0),
      rightCenter: Offset(65.0, 51.0),
      coverRadius: 8.6,
      coverColor: Color(0xFFFFFDF8),
      pupilRadius: 6.0,
      pupilColor: Color(0xFF2F211B),
      irisColor: Color(0xFF5E4133),
      gazeX: 2.2,
      gazeY: 1.4,
      lidWidth: 5.8,
    ),
    'bunny' => const _PetEyeSpec(
      leftCenter: Offset(37.0, 58.0),
      rightCenter: Offset(63.0, 58.0),
      coverRadius: 7.8,
      coverColor: Color(0xFFFFFDFB),
      pupilRadius: 5.5,
      pupilColor: Color(0xFF3B2A29),
      irisColor: Color(0xFF6B4E4B),
      gazeX: 2.0,
      gazeY: 1.2,
      lidWidth: 5.2,
    ),
    'capybara' => const _PetEyeSpec(
      leftCenter: Offset(33.0, 52.0),
      rightCenter: Offset(67.0, 52.0),
      coverRadius: 7.0,
      coverColor: Color(0xFFB57C4C),
      pupilRadius: 5.2,
      pupilColor: Color(0xFF2F1E14),
      irisColor: Color(0xFF5A3B27),
      gazeX: 1.8,
      gazeY: 1.1,
      lidWidth: 5.0,
    ),
    'fox' => const _PetEyeSpec(
      leftCenter: Offset(34.0, 54.0),
      rightCenter: Offset(66.0, 54.0),
      coverRadius: 7.6,
      coverColor: Color(0xFFED823A),
      pupilRadius: 5.6,
      pupilColor: Color(0xFF2A1B16),
      irisColor: Color(0xFF5E3828),
      gazeX: 1.9,
      gazeY: 1.2,
      lidWidth: 5.2,
    ),
    'panda' => const _PetEyeSpec(
      leftCenter: Offset(34.0, 53.0),
      rightCenter: Offset(66.0, 53.0),
      coverRadius: 7.2,
      coverColor: Color(0xFF2F2932),
      pupilRadius: 5.2,
      pupilColor: Color(0xFF18131A),
      irisColor: Color(0xFF42364A),
      gazeX: 1.7,
      gazeY: 1.1,
      lidWidth: 5.0,
    ),
    'owl' => const _PetEyeSpec(
      leftCenter: Offset(34.0, 52.0),
      rightCenter: Offset(66.0, 52.0),
      coverRadius: 9.2,
      coverColor: Color(0xFFFFF7EC),
      pupilRadius: 6.8,
      pupilColor: Color(0xFF2D201B),
      irisColor: Color(0xFF5E4335),
      gazeX: 2.3,
      gazeY: 1.4,
      lidWidth: 5.8,
    ),
    _ => null,
  };
}

/// Brings any [PetSkin] to life with seamless breathing, tilt (strict integer
/// harmonics — zero loop jump!), look-around gaze, winking/blinking for ALL
/// built-in pets, and a joyful hop + floating heart when poked.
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
  final int seed;
  final bool enablePoke;
  final bool ambientIdle;

  @override
  State<AnimatedPetHead> createState() => _AnimatedPetHeadState();
}

class _AnimatedPetHeadState extends State<AnimatedPetHead>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _pokeController;
  late final double _phase;
  late final int _personality;

  @override
  void initState() {
    super.initState();
    final rng = Random(widget.seed * 7919 + 13);
    _phase = rng.nextDouble() * pi * 2;
    _personality = widget.seed.abs() % 3;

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

  static double _smoothBump(double u, double center, double width) {
    var d = (u - center).abs();
    if (d > 0.5) d = 1.0 - d;
    if (d >= width) return 0.0;
    final x = d / width;
    return 0.5 * (1.0 + cos(x * pi));
  }

  @override
  Widget build(BuildContext context) {
    final eyeSpec = widget.skin.hasCustomHead
        ? null
        : _PetEyeSpec.forSkinId(widget.skin.id);

    Widget body = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _idleController,
        _pokeController,
      ]),
      builder: (context, child) {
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

        final lookLeft = _smoothBump(u, 0.22, 0.14);
        final lookRight = _smoothBump(u, 0.56, 0.14);
        final lookX = lookRight - lookLeft;
        final lookY = -_smoothBump(u, 0.56, 0.12) * 0.35;

        final winkAmount = _personality == 2
            ? 0.0
            : _smoothBump(u, 0.38, 0.045);
        final blinkAmount = _smoothBump(u, 0.84, 0.04);
        final leftClose = max(blinkAmount, winkAmount);
        final rightClose = blinkAmount;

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
        if (eyeSpec != null) {
          visual = Stack(
            fit: StackFit.passthrough,
            alignment: Alignment.center,
            children: <Widget>[
              visual,
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _LivePetEyesPainter(
                      spec: eyeSpec,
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

class _LivePetEyesPainter extends CustomPainter {
  const _LivePetEyesPainter({
    required this.spec,
    required this.lookX,
    required this.lookY,
    required this.leftClose,
    required this.rightClose,
  });

  final _PetEyeSpec spec;
  final double lookX;
  final double lookY;
  final double leftClose;
  final double rightClose;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100.0;
    final ox = (size.width - 100.0 * s) / 2.0;
    final oy = (size.height - 100.0 * s) / 2.0;

    Offset p(Offset c) => Offset(ox + c.dx * s, oy + c.dy * s);

    _drawEye(canvas, p(spec.leftCenter), s, leftClose);
    _drawEye(canvas, p(spec.rightCenter), s, rightClose);
  }

  void _drawEye(Canvas canvas, Offset center, double s, double closeAmt) {
    final paint = Paint()..isAntiAlias = true;

    paint.color = spec.coverColor;
    canvas.drawCircle(center, spec.coverRadius * s, paint);

    if (closeAmt >= 0.55) {
      final lidStroke = Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.0 * s
        ..color = spec.pupilColor;
      final w = spec.lidWidth * s;
      final h = (3.5 * closeAmt) * s;
      final path = Path()
        ..moveTo(center.dx - w, center.dy + 1.4 * s)
        ..quadraticBezierTo(
          center.dx,
          center.dy - h * 1.4,
          center.dx + w,
          center.dy + 1.4 * s,
        );
      canvas.drawPath(path, lidStroke);
      return;
    }

    final openScaleY = (1.0 - closeAmt * 1.45).clamp(0.15, 1.0);
    final pupilCenter = Offset(
      center.dx + lookX * spec.gazeX * s,
      center.dy + (0.6 + lookY * spec.gazeY) * s,
    );
    final pupilR = spec.pupilRadius * s;

    canvas.save();
    canvas.translate(pupilCenter.dx, pupilCenter.dy);
    canvas.scale(1.0, openScaleY);

    paint.color = spec.pupilColor;
    canvas.drawCircle(Offset.zero, pupilR, paint);

    paint.color = spec.irisColor.withValues(alpha: 0.7);
    canvas.drawCircle(Offset(0, pupilR * 0.32), pupilR * 0.58, paint);

    paint.color = Colors.white;
    canvas.drawCircle(
      Offset(pupilR * 0.35, -pupilR * 0.4),
      pupilR * 0.36,
      paint,
    );
    canvas.drawCircle(
      Offset(-pupilR * 0.32, pupilR * 0.36),
      pupilR * 0.19,
      paint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LivePetEyesPainter oldDelegate) {
    return oldDelegate.spec.leftCenter != spec.leftCenter ||
        oldDelegate.spec.coverColor != spec.coverColor ||
        oldDelegate.lookX != lookX ||
        oldDelegate.lookY != lookY ||
        oldDelegate.leftClose != leftClose ||
        oldDelegate.rightClose != rightClose;
  }
}
