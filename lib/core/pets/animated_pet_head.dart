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

/// Pixel-aligned hand-drawn eye overlay specs for watercolor PNG cat portraits.
class _HandDrawnCatFrames {
  const _HandDrawnCatFrames({
    required this.lidsAsset,
    required this.happyAsset,
    required this.leftEye,
    required this.rightEye,
    this.winkLeft = true,
  });

  final String lidsAsset;
  final String happyAsset;
  final Offset leftEye;
  final Offset rightEye;
  final bool winkLeft;

  static _HandDrawnCatFrames? forSkinId(String id, {bool boardHead = false}) {
    if (boardHead) {
      return switch (id) {
        'cat' => const _HandDrawnCatFrames(
          lidsAsset: 'assets/icons/cat_tuxedo_head_lids.png',
          happyAsset: 'assets/icons/cat_tuxedo_head_happy.png',
          leftEye: Offset(0.363, 0.539),
          rightEye: Offset(0.633, 0.536),
        ),
        'ginger_cat' => const _HandDrawnCatFrames(
          lidsAsset: 'assets/icons/cat_apricot_head_lids.png',
          happyAsset: 'assets/icons/cat_apricot_head_happy.png',
          leftEye: Offset(0.363, 0.542),
          rightEye: Offset(0.634, 0.540),
          winkLeft: false,
        ),
        'calico' => const _HandDrawnCatFrames(
          lidsAsset: 'assets/icons/cat_calico_head_lids.png',
          happyAsset: 'assets/icons/cat_calico_head_happy.png',
          leftEye: Offset(0.361, 0.541),
          rightEye: Offset(0.634, 0.539),
        ),
        'british' => const _HandDrawnCatFrames(
          lidsAsset: 'assets/icons/cat_british_head_lids.png',
          happyAsset: 'assets/icons/cat_british_head_happy.png',
          leftEye: Offset(0.368, 0.532),
          rightEye: Offset(0.630, 0.530),
          winkLeft: false,
        ),
        _ => null,
      };
    }
    return switch (id) {
      'cat' => const _HandDrawnCatFrames(
        lidsAsset: 'assets/icons/cat_tuxedo_lids.png',
        happyAsset: 'assets/icons/cat_tuxedo_happy.png',
        leftEye: Offset(0.368, 0.415),
        rightEye: Offset(0.628, 0.413),
      ),
      'ginger_cat' => const _HandDrawnCatFrames(
        lidsAsset: 'assets/icons/cat_apricot_lids.png',
        happyAsset: 'assets/icons/cat_apricot_happy.png',
        leftEye: Offset(0.367, 0.416),
        rightEye: Offset(0.625, 0.414),
        winkLeft: false,
      ),
      'calico' => const _HandDrawnCatFrames(
        lidsAsset: 'assets/icons/cat_calico_lids.png',
        happyAsset: 'assets/icons/cat_calico_happy.png',
        leftEye: Offset(0.372, 0.418),
        rightEye: Offset(0.631, 0.416),
      ),
      'british' => const _HandDrawnCatFrames(
        lidsAsset: 'assets/icons/cat_british_lids.png',
        happyAsset: 'assets/icons/cat_british_happy.png',
        leftEye: Offset(0.374, 0.409),
        rightEye: Offset(0.624, 0.407),
        winkLeft: false,
      ),
      _ => null,
    };
  }
}

/// Brings any [PetSkin] to life with bottom-anchored breathing & sway (strict
/// integer harmonics — zero loop jump!), pixel-matched blinking/winking/smiling
/// for hand-drawn PNG cats, look-around eyes for SVG pets, subtle twinkling
/// eye catchlights, occasional ambient mood doodles (♥ / ✦ / z), and a joyful
/// hop + blush smile burst when poked or newly placed.
class AnimatedPetHead extends StatefulWidget {
  const AnimatedPetHead({
    super.key,
    required this.skin,
    this.size,
    this.seed = 0,
    this.enablePoke = false,
    this.ambientIdle = true,
    this.happyOnMount = false,
    this.useBoardHead = false,
  });

  final PetSkin skin;
  final double? size;
  final int seed;
  final bool enablePoke;
  final bool ambientIdle;
  final bool happyOnMount;
  final bool useBoardHead;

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
      duration: Duration(milliseconds: 5600 + (_personality * 750)),
    );
    _pokeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
    if (widget.happyOnMount) {
      _pokeController.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precacheOverlays();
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
  void didUpdateWidget(covariant AnimatedPetHead oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.skin.id != widget.skin.id ||
        oldWidget.useBoardHead != widget.useBoardHead) {
      _precacheOverlays();
    }
  }

  void _precacheOverlays() {
    if (widget.skin.hasCustomHead) return;
    final frames = _HandDrawnCatFrames.forSkinId(
      widget.skin.id,
      boardHead: widget.useBoardHead,
    );
    if (frames == null) return;
    precacheImage(AssetImage(frames.lidsAsset), context);
    precacheImage(AssetImage(frames.happyAsset), context);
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

  /// Flat-top smooth hold plateau for adorable resting blinks/smiles.
  static double _smoothHold(double u, double center, double inner, double outer) {
    var d = (u - center).abs();
    if (d > 0.5) d = 1.0 - d;
    if (d <= inner) return 1.0;
    if (d >= outer) return 0.0;
    final x = (d - inner) / (outer - inner);
    return 0.5 * (1.0 + cos(x * pi));
  }

  @override
  Widget build(BuildContext context) {
    final eyeSpec = widget.skin.hasCustomHead
        ? null
        : _PetEyeSpec.forSkinId(widget.skin.id);
    final handFrames = widget.skin.hasCustomHead
        ? null
        : _HandDrawnCatFrames.forSkinId(
            widget.skin.id,
            boardHead: widget.useBoardHead,
          );

    Widget body = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _idleController,
        _pokeController,
      ]),
      builder: (context, child) {
        final u = (_idleController.value + _phase / (2 * pi)) % 1.0;
        final t = u * 2 * pi;

        // Breathing + gentle organic sway anchored at shoulders/base!
        final double breath = sin(2 * t) * 0.042;
        final double scaleX = 1.0 - breath * 0.68;
        final double scaleY = 1.0 + breath;

        double tilt = 0.0;
        double hopY = 0.0;
        double winkAmount = 0.0;
        double blinkAmount = 0.0;
        double happyAmount = 0.0;
        double ambientMood = 0.0;
        String? ambientGlyph;

        if (_personality == 0) {
          // Dreamy: gentle sway, double-blink, sweet ^ ^ blush sigh + tiny heart
          tilt = sin(t) * 0.082;
          hopY = -(0.5 - 0.5 * cos(2 * t)) * 1.4;
          blinkAmount = max(
            _smoothBump(u, 0.14, 0.030),
            _smoothBump(u, 0.21, 0.028),
          );
          happyAmount = _smoothHold(u, 0.62, 0.06, 0.11);
          ambientMood = _smoothBump(u, 0.64, 0.09);
          ambientGlyph = 'heart';
        } else if (_personality == 1) {
          // Playful: lively bob, charming wink + ear-perk hop + golden sparkle
          final hopWave = max(0.0, sin(2 * t));
          hopY = -hopWave * hopWave * 2.8;
          tilt = sin(t) * 0.068;
          winkAmount = _smoothHold(u, 0.36, 0.035, 0.070);
          if (winkAmount > 0) {
            final dir = (widget.seed.isEven) ? 1.0 : -1.0;
            tilt += dir * winkAmount * 0.065;
          }
          blinkAmount = _smoothBump(u, 0.80, 0.030);
          happyAmount = _smoothBump(u, 0.60, 0.055) * 0.9;
          ambientMood = _smoothBump(u, 0.38, 0.085);
          ambientGlyph = 'sparkle';
        } else {
          // Sleepy purr: calm deep breathing, cozy closed-eye purr + drifting z
          tilt = sin(t) * 0.065;
          hopY = -(0.5 - 0.5 * cos(2 * t)) * 1.0;
          blinkAmount = max(
            _smoothHold(u, 0.50, 0.085, 0.135),
            _smoothBump(u, 0.88, 0.030),
          );
          ambientMood = _smoothBump(u, 0.53, 0.10);
          ambientGlyph = 'zzz';
        }

        final lookLeft = _smoothBump(u, 0.24, 0.13);
        final lookRight = _smoothBump(u, 0.72, 0.13);
        final lookX = lookRight - lookLeft;
        final lookY = -_smoothBump(u, 0.72, 0.11) * 0.35;

        final p = _pokeController.value;
        final bool isPoking = p > 0 && p < 1;
        double pokeScaleX = 1.0;
        double pokeScaleY = 1.0;
        double pokeTilt = 0.0;
        double pokeY = 0.0;
        double pokeHappy = 0.0;
        if (isPoking) {
          final jump = sin(p * pi);
          pokeY = -jump * (widget.size != null && widget.size! >= 60 ? 11.0 : 5.5);
          pokeScaleY = 1.0 + jump * 0.15;
          pokeScaleX = 1.0 - jump * 0.10;
          pokeTilt = sin(p * pi * 3) * (1 - p) * 0.16;
          // Hold joyful ^ ^ smile for most of the poke!
          pokeHappy = _smoothHold(p, 0.38, 0.24, 0.48);
        }

        final double effectiveHappy = max(happyAmount, pokeHappy).clamp(0.0, 1.0);
        final double effectiveBlink =
            (effectiveHappy > 0.45 ? 0.0 : blinkAmount).clamp(0.0, 1.0);
        final double effectiveWink =
            (effectiveHappy > 0.35 ? 0.0 : winkAmount).clamp(0.0, 1.0);

        Widget visual = child!;
        if (handFrames != null) {
          final double openFactor =
              (1.0 - max(effectiveHappy, max(effectiveBlink, effectiveWink)))
                  .clamp(0.0, 1.0);
          final bool winkLeft = widget.seed.isEven
              ? handFrames.winkLeft
              : !handFrames.winkLeft;
          visual = Stack(
            fit: StackFit.passthrough,
            alignment: Alignment.center,
            children: <Widget>[
              visual,
              // Subtle moving eye catchlights when eyes are open
              if (openFactor > 0.08)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _WatercolorGlintPainter(
                        leftEye: handFrames.leftEye,
                        rightEye: handFrames.rightEye,
                        lookX: lookX,
                        lookY: lookY,
                        opacity: openFactor * 0.85,
                      ),
                    ),
                  ),
                ),
              // Seamless full blink (`︶ ︶`)
              if (effectiveBlink > 0.02)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: effectiveBlink,
                      child: Image.asset(
                        handFrames.lidsAsset,
                        width: widget.size,
                        height: widget.size,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                ),
              // Seamless single-eye wink (clipped cleanly left or right half)
              if (effectiveWink > 0.02 && effectiveBlink < 0.5)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRect(
                      clipper: _HalfClipper(leftHalf: winkLeft),
                      child: Opacity(
                        opacity: effectiveWink,
                        child: Image.asset(
                          handFrames.lidsAsset,
                          width: widget.size,
                          height: widget.size,
                          fit: BoxFit.contain,
                          gaplessPlayback: true,
                        ),
                      ),
                    ),
                  ),
                ),
              // Adorable smiling eyes (`^ ^`) + rosy watercolor cheek blush!
              if (effectiveHappy > 0.02)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: effectiveHappy,
                      child: Image.asset(
                        handFrames.happyAsset,
                        width: widget.size,
                        height: widget.size,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                ),
            ],
          );
        } else if (eyeSpec != null) {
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
                      leftClose: max(effectiveBlink, max(effectiveWink, pokeHappy)),
                      rightClose: max(effectiveBlink, pokeHappy * 0.85),
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        final double glyphSize = widget.size != null
            ? (widget.size! * 0.22).clamp(11.0, 20.0)
            : 12.0;

        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: <Widget>[
            Transform.translate(
              offset: Offset(0, hopY + pokeY),
              child: Transform.rotate(
                alignment: Alignment.bottomCenter,
                angle: tilt + pokeTilt,
                child: Transform.scale(
                  alignment: Alignment.bottomCenter,
                  scaleX: scaleX * pokeScaleX,
                  scaleY: scaleY * pokeScaleY,
                  child: visual,
                ),
              ),
            ),
            // Gentle ambient mood doodle (staggered per pet seed!)
            if (widget.ambientIdle && !isPoking && ambientMood > 0.08)
              Positioned(
                top: -glyphSize * 0.35 - sin(ambientMood * pi * 0.5) * 8,
                right: ambientGlyph == 'zzz' ? -1 : 0,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: (ambientMood * 0.92).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 0.72 + ambientMood * 0.34,
                      child: _MoodGlyph(kind: ambientGlyph, size: glyphSize),
                    ),
                  ),
                ),
              ),
            // Joyful poke/placement heart + sparkles burst!
            if (isPoking) ...<Widget>[
              Positioned(
                top: -4 - p * 18,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: (1 - p).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 0.65 + sin(p * pi) * 0.55,
                      child: Icon(
                        Icons.favorite_rounded,
                        size: glyphSize + 3,
                        color: const Color(0xFFF06A82),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -1 - p * 12,
                left: -2 - p * 8,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: (1 - p).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 0.6 + sin(p * pi) * 0.5,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: glyphSize * 0.78,
                        color: const Color(0xFFF5B84B),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -1 - p * 14,
                right: -2 - p * 8,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: (1 - p).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 0.6 + sin(p * pi) * 0.45,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: glyphSize * 0.7,
                        color: const Color(0xFFF9A8B8),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
      child: PetHeadWidget(
        skin: widget.skin,
        size: widget.size,
        useBoardHead: widget.useBoardHead,
      ),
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

class _HalfClipper extends CustomClipper<Rect> {
  const _HalfClipper({required this.leftHalf});

  final bool leftHalf;

  @override
  Rect getClip(Size size) {
    final mid = size.width * 0.5;
    return leftHalf
        ? Rect.fromLTWH(0, 0, mid, size.height)
        : Rect.fromLTWH(mid, 0, size.width - mid, size.height);
  }

  @override
  bool shouldReclip(covariant _HalfClipper oldClipper) =>
      oldClipper.leftHalf != leftHalf;
}

class _MoodGlyph extends StatelessWidget {
  const _MoodGlyph({required this.kind, required this.size});

  final String kind;
  final double size;

  @override
  Widget build(BuildContext context) => switch (kind) {
    'heart' => Icon(
      Icons.favorite_rounded,
      size: size,
      color: const Color(0xFFF07A8E),
    ),
    'sparkle' => Icon(
      Icons.auto_awesome_rounded,
      size: size,
      color: const Color(0xFFF6BE4E),
    ),
    _ => Text(
      'z',
      style: TextStyle(
        fontSize: size * 0.95,
        height: 1.0,
        fontWeight: FontWeight.w800,
        color: const Color(0xFF7A688A),
      ),
    ),
  };
}

class _WatercolorGlintPainter extends CustomPainter {
  const _WatercolorGlintPainter({
    required this.leftEye,
    required this.rightEye,
    required this.lookX,
    required this.lookY,
    required this.opacity,
  });

  final Offset leftEye;
  final Offset rightEye;
  final double lookX;
  final double lookY;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final ox = (size.width - s) / 2.0;
    final oy = (size.height - s) / 2.0;
    final r = max(1.0, s * 0.0135);
    final paint = Paint()
      ..isAntiAlias = true
      ..color = Colors.white.withValues(alpha: opacity);

    for (final eye in <Offset>[leftEye, rightEye]) {
      final gx = ox + (eye.dx + 0.008 + lookX * 0.008) * s;
      final gy = oy + (eye.dy - 0.005 + lookY * 0.005) * s;
      canvas.drawCircle(Offset(gx, gy), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WatercolorGlintPainter oldDelegate) =>
      oldDelegate.lookX != lookX ||
      oldDelegate.lookY != lookY ||
      oldDelegate.opacity != opacity ||
      oldDelegate.leftEye != leftEye;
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
