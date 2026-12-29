import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Interactive particle burst spawned when tapping furniture (bubbles, sparks, splashes).
enum RoomFxKind { bubble, spark, droplet }

class RoomFxParticle {
  RoomFxParticle({
    required this.kind,
    required this.origin,
    required this.vx,
    required this.vy,
    required this.radius,
  });

  final RoomFxKind kind;
  Offset origin;
  double vx;
  double vy;
  final double radius;
  double age = 0; // 0..1

  bool get done => age >= 1.0;
}
class RoomAmbientOverlayPainter extends CustomPainter {
  const RoomAmbientOverlayPainter({
    required this.t,
    required this.rugId,
    required this.activePlants,
    required this.activeToys,
    required this.yarnOffsetX,
    this.fireplaceAnchorN = const Offset(0.59, 0.695),
  });

  final double t;
  final String rugId;
  final Set<String> activePlants;
  final Set<String> activeToys;
  final double yarnOffsetX;
  final Offset fireplaceAnchorN;

  static const Color _ink = Color(0xFF5A4035);
  static const Size _imageSize = Size(768, 1024);

  /// Computes the exact destination rectangle used by `BoxFit.cover`.
  static Rect coverRect(Size view) {
    final imgAspect = _imageSize.width / _imageSize.height;
    final viewAspect = view.width / view.height;
    if (viewAspect > imgAspect) {
      final destH = view.width / imgAspect;
      return Rect.fromLTWH(0, (view.height - destH) * 0.5, view.width, destH);
    }
    final destW = view.height * imgAspect;
    return Rect.fromLTWH((view.width - destW) * 0.5, 0, destW, view.height);
  }

  static Offset _pt(Rect r, double nx, double ny) =>
      Offset(r.left + nx * r.width, r.top + ny * r.height);

  Paint _strokeInk([double width = 1.4]) => Paint()
    ..color = _ink.withValues(alpha: 0.65)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final imgRect = coverRect(size);
    final w = size.width;
    final h = size.height;
    final floorY = imgRect.top + 0.63 * imgRect.height;

    _paintRugOverlay(canvas, imgRect);
    _paintLightEffects(canvas, imgRect, w, h, floorY);
    _paintMovingToys(canvas, imgRect, w, floorY);
  }

  /// Subtle fluffy cloud rug tint (the other 4 rugs are full hand-painted watercolor PNGs!).
  void _paintRugOverlay(Canvas canvas, Rect imgRect) {
    if (rugId != 'rug_cloud') return;
    final rugRect = Rect.fromCenter(
      center: _pt(imgRect, 0.499, 0.820),
      width: imgRect.width * 0.908,
      height: imgRect.height * 0.172,
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(rugRect));
    canvas.drawOval(
      rugRect,
      Paint()..color = const Color(0xFFF6FAFF).withValues(alpha: 0.88),
    );
    canvas.restore();
    canvas.drawOval(rugRect.deflate(1.0), _strokeInk(1.1));
  }

  void _paintLightEffects(
    Canvas canvas,
    Rect imgRect,
    double w,
    double h,
    double floorY,
  ) {
    // Cozy fairy lights tucked neatly along the very top ceiling curve (never crosses curtain rod!).
    if (activePlants.contains('plant_lights')) {
      final y0 = imgRect.top + imgRect.height * 0.014;
      final yMid = imgRect.top + imgRect.height * 0.036;
      final path = Path()
        ..moveTo(0, y0)
        ..quadraticBezierTo(w * 0.5, yMid + 14, w, y0);
      canvas.drawPath(
        path,
        Paint()
          ..color = _ink.withValues(alpha: 0.45)
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke,
      );
      for (var i = 1; i <= 8; i++) {
        final u = i / 9.0;
        final inv = 1.0 - u;
        final x = w * u;
        final y = inv * inv * y0 + 2 * inv * u * (yMid + 14) + u * u * y0;
        final glow = 0.72 + 0.28 * sin(t * 2 * pi * 2 + i * 1.4);
        canvas.drawCircle(
          Offset(x, y + 4),
          10 * glow,
          Paint()..color = const Color(0xFFFFD86B).withValues(alpha: 0.34),
        );
        canvas.drawCircle(
          Offset(x, y + 4),
          4.0,
          Paint()..color = const Color(0xFFFFF0A8),
        );
      }
    }

    // Subtle warm fireplace glow on the floor directly beneath `furn_fireplace.png`.
    if (activePlants.contains('plant_fireplace')) {
      final center = _pt(imgRect, fireplaceAnchorN.dx, fireplaceAnchorN.dy);
      final flicker = 0.88 + 0.12 * sin(t * 2 * pi * 5);
      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(0, imgRect.height * 0.025),
          width: imgRect.width * 0.34 * flicker,
          height: imgRect.height * 0.11 * flicker,
        ),
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFA854).withValues(alpha: 0.26),
              const Color(0xFFFFA854).withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: center,
              radius: imgRect.width * 0.18 * flicker,
            ),
          ),
      );
    }
  }

  void _paintMovingToys(
    Canvas canvas,
    Rect imgRect,
    double w,
    double floorY,
  ) {
    if (activeToys.contains('toy_mouse')) {
      final mx =
          imgRect.left + imgRect.width * (0.50 + sin(t * 2 * pi) * 0.24);
      final my =
          imgRect.top + imgRect.height * 0.81 + cos(t * 2 * pi * 2) * 9;
      final dir = cos(t * 2 * pi) >= 0 ? 1.0 : -1.0;
      canvas.save();
      canvas.translate(mx, my);
      canvas.scale(dir, 1.0);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 6), width: 22, height: 6),
        Paint()..color = _ink.withValues(alpha: 0.16),
      );
      canvas.drawLine(
        const Offset(-10, 1),
        const Offset(-19, -3),
        Paint()
          ..color = const Color(0xFFE89EB2)
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
      final body =
          Rect.fromCenter(center: Offset.zero, width: 21, height: 12.5);
      canvas.drawOval(body, Paint()..color = const Color(0xFFB9AFA9));
      canvas.drawOval(body, _strokeInk(1.2));
      canvas.drawCircle(
        const Offset(6, -5.5),
        3.8,
        Paint()..color = const Color(0xFFE2C3C7),
      );
      canvas.drawCircle(
        const Offset(10.5, -1),
        2.0,
        Paint()..color = const Color(0xFFE87E9C),
      );
      canvas.restore();
    }

    if (activeToys.contains('toy_yarn')) {
      final yCenter = Offset(
        (w * 0.26 + yarnOffsetX).clamp(28.0, w - 28.0),
        imgRect.top + imgRect.height * 0.805,
      );
      canvas.drawOval(
        Rect.fromCenter(center: yCenter.translate(0, 13), width: 28, height: 9),
        Paint()..color = _ink.withValues(alpha: 0.18),
      );
      canvas.drawCircle(yCenter, 14, Paint()..color = const Color(0xFFE47B96));
      canvas.drawArc(
        Rect.fromCircle(center: yCenter, radius: 11.5),
        0.3,
        2.1,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      canvas.drawArc(
        Rect.fromCircle(center: yCenter, radius: 8),
        -1.2,
        2.4,
        false,
        Paint()
          ..color = const Color(0xFFBA4B6E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      canvas.drawCircle(yCenter, 14, _strokeInk(1.3));
    }
  }

  @override
  bool shouldRepaint(covariant RoomAmbientOverlayPainter old) =>
      old.t != t ||
      old.rugId != rugId ||
      old.activePlants != activePlants ||
      old.activeToys != activeToys ||
      old.yarnOffsetX != yarnOffsetX ||
      old.fireplaceAnchorN != fireplaceAnchorN;
}

/// Foreground flying accents & interactive furniture bursts rendered ABOVE
/// furniture PNGs and cats (butterfly, bubbles, fireplace sparks, droplets).
class RoomForegroundOverlayPainter extends CustomPainter {
  const RoomForegroundOverlayPainter({
    required this.t,
    required this.activeToys,
    this.particles = const <RoomFxParticle>[],
  });

  final double t;
  final Set<String> activeToys;
  final List<RoomFxParticle> particles;

  static const Color _ink = Color(0xFF5A4035);

  @override
  void paint(Canvas canvas, Size size) {
    if (activeToys.contains('toy_butterfly')) {
      final imgRect = RoomAmbientOverlayPainter.coverRect(size);
      final bx = size.width * (0.50 + sin(t * 2 * pi) * 0.30);
      final by = imgRect.top +
          imgRect.height * 0.50 +
          sin(t * 2 * pi * 2) * (imgRect.height * 0.045);
      final flap = 0.50 + 0.50 * sin(t * 2 * pi * 9).abs();

      canvas.save();
      canvas.translate(bx, by);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 12), width: 10, height: 3),
        Paint()..color = _ink.withValues(alpha: 0.12),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-6.5 * flap, -3),
          width: 13 * flap,
          height: 9.5,
        ),
        Paint()..color = const Color(0xFFB5A4EB).withValues(alpha: 0.94),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(6.5 * flap, -3),
          width: 13 * flap,
          height: 9.5,
        ),
        Paint()..color = const Color(0xFFF6B7C9).withValues(alpha: 0.94),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 3.2, height: 10),
        Paint()..color = _ink,
      );
      canvas.restore();
    }

    for (final pt in particles) {
      final alpha = (1.0 - pt.age).clamp(0.0, 1.0);
      if (pt.kind == RoomFxKind.bubble) {
        canvas.drawCircle(
          pt.origin,
          pt.radius,
          Paint()..color = const Color(0xFFD6F4FF).withValues(alpha: alpha * 0.72),
        );
        canvas.drawCircle(
          pt.origin,
          pt.radius,
          Paint()
            ..color = const Color(0xFF66B8D9).withValues(alpha: alpha * 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        canvas.drawCircle(
          pt.origin.translate(-pt.radius * 0.3, -pt.radius * 0.3),
          pt.radius * 0.25,
          Paint()..color = Colors.white.withValues(alpha: alpha),
        );
      } else if (pt.kind == RoomFxKind.spark) {
        canvas.drawCircle(
          pt.origin,
          pt.radius * (1.0 - pt.age * 0.4),
          Paint()..color = const Color(0xFFFFB23F).withValues(alpha: alpha),
        );
        canvas.drawCircle(
          pt.origin,
          pt.radius * 0.45,
          Paint()..color = const Color(0xFFFFF5B8).withValues(alpha: alpha),
        );
      } else {
        canvas.drawCircle(
          pt.origin,
          pt.radius,
          Paint()..color = const Color(0xFF83D3EC).withValues(alpha: alpha * 0.9),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant RoomForegroundOverlayPainter old) =>
      old.t != t ||
      old.activeToys != activeToys ||
      old.particles.isNotEmpty ||
      particles.isNotEmpty;
}

/// Unified color grading overlay synced across ALL rooms (`Садик`, `Чердак`, `Кухня`).
Color roomWeatherTint(String windowId, bool showNight) => showNight
    ? const Color(0xFF1D2448).withValues(alpha: 0.42)
    : switch (windowId) {
        'win_sunset' => const Color(0xFFFF964D).withValues(alpha: 0.20),
        'win_snow' => const Color(0xFF9AC5E8).withValues(alpha: 0.17),
        'win_rain' => const Color(0xFF5D768E).withValues(alpha: 0.22),
        'win_sakura' => const Color(0xFFF6B4CA).withValues(alpha: 0.14),
        _ => Colors.transparent,
      };

/// Draws window-clipped seasonal weather particles (`win_snow`, `win_rain`,
/// `win_sakura`, subtle `win_sunset` glow) identically across `Садик`, `Чердак`
/// and `Кухня` so switching rooms always keeps the exact same outside weather!
void paintWindowWeather(
  Canvas canvas, {
  required Rect glassRect,
  required double t,
  required String windowId,
  required bool showNight,
  bool archedTop = false,
  bool isTwilightWindow = false,
  List<Rect>? paneClips,
  int count = 18,
}) {
  if (windowId != 'win_snow' &&
      windowId != 'win_rain' &&
      windowId != 'win_sakura' &&
      (windowId != 'win_sunset' || showNight)) {
    return;
  }
  canvas.save();
  if (paneClips != null && paneClips.isNotEmpty) {
    final p = Path();
    for (final r in paneClips) {
      p.addRect(r);
    }
    canvas.clipPath(p);
  } else if (archedTop) {
    canvas.clipRRect(
      RRect.fromRectAndCorners(
        glassRect,
        topLeft: Radius.circular(glassRect.width * 0.5),
        topRight: Radius.circular(glassRect.width * 0.5),
      ),
    );
  } else {
    canvas.clipRect(glassRect);
  }

  if (windowId == 'win_sunset' && !showNight) {
    if (isTwilightWindow) {
      // Soft dusk horizon gradient for the moonlit Attic skylight (no fake sun over the moon!).
      canvas.drawRect(
        glassRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              const Color(0xFF7B5EA7).withValues(alpha: 0.14),
              const Color(0xFFF29E7E).withValues(alpha: 0.28),
              const Color(0xFFFFC58A).withValues(alpha: 0.36),
            ],
            stops: const <double>[0.0, 0.58, 1.0],
          ).createShader(glassRect),
      );
    } else {
      // Warm golden sunset horizon glaze (no jarring floating sun circle!).
      canvas.drawRect(
        glassRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              const Color(0xFFFFB48A).withValues(alpha: 0.18),
              const Color(0xFFFFD085).withValues(alpha: 0.34),
            ],
          ).createShader(glassRect),
      );
    }
  } else {
    for (var i = 0; i < count; i++) {
      final seed = i * 37.3;
      final u = (seed % 100) / 100.0;
      final speed = windowId == 'win_rain' ? 2.4 : 0.7;
      final y =
          glassRect.top + ((t * speed + (seed * 0.13)) % 1.0) * glassRect.height;
      final x =
          glassRect.left +
          ((u + sin(t * 2 * pi + i) * 0.03) % 1.0) * glassRect.width;
      if (windowId == 'win_snow') {
        canvas.drawCircle(
          Offset(x, y),
          1.9 + (i % 3) * 0.8,
          Paint()..color = Colors.white.withValues(alpha: 0.78),
        );
      } else if (windowId == 'win_rain') {
        canvas.drawLine(
          Offset(x, y),
          Offset(x - 3.0, y + 10.5),
          Paint()
            ..color = const Color(0xFFD6EAF8).withValues(alpha: 0.58)
            ..strokeWidth = 1.25
            ..strokeCap = StrokeCap.round,
        );
      } else if (windowId == 'win_sakura') {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(t * 2 * pi + i);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 6.0, height: 3.6),
          Paint()..color = const Color(0xFFF6B7C9).withValues(alpha: 0.86),
        );
        canvas.restore();
      }
    }
  }
  canvas.restore();
}
