import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Lightweight live accents painted behind the furniture PNGs and cats —
/// rugs, ceiling fairy lights, fireplace glow, rolling yarn ball & wind-up mouse.
class RoomAmbientOverlayPainter extends CustomPainter {
  const RoomAmbientOverlayPainter({
    required this.t,
    required this.rugId,
    required this.activePlants,
    required this.activeToys,
    required this.yarnOffsetX,
  });

  final double t;
  final String rugId;
  final Set<String> activePlants;
  final Set<String> activeToys;
  final double yarnOffsetX;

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

  /// Exact pixel-aligned oval tint sitting flush on the woven cream rug!
  void _paintRugOverlay(Canvas canvas, Rect imgRect) {
    if (rugId == 'rug_cream') return;
    final rugRect = Rect.fromCenter(
      center: _pt(imgRect, 0.499, 0.820),
      width: imgRect.width * 0.908,
      height: imgRect.height * 0.172,
    );
    final tint = switch (rugId) {
      'rug_pink' => const Color(0xFFF2A9BE),
      'rug_meadow' => const Color(0xFF9AC988),
      'rug_cloud' => const Color(0xFFF2F7FF),
      'rug_patchwork' => const Color(0xFFE7A96D),
      'rug_tartan' => const Color(0xFFC97B63),
      _ => null,
    };
    if (tint == null) return;

    canvas.save();
    canvas.clipPath(Path()..addOval(rugRect));
    canvas.drawOval(
      rugRect,
      Paint()
        ..color = tint.withValues(alpha: rugId == 'rug_cloud' ? 0.82 : 0.62),
    );
    if (rugId == 'rug_meadow') {
      for (var i = 0; i < 6; i++) {
        final dx = (i - 2.5) * (rugRect.width * 0.12);
        final dy = i.isEven ? -rugRect.height * 0.16 : rugRect.height * 0.15;
        final c = rugRect.center.translate(dx, dy);
        canvas.drawCircle(
          c,
          4.2,
          Paint()..color = Colors.white.withValues(alpha: 0.94),
        );
        canvas.drawCircle(c, 2.0, Paint()..color = const Color(0xFFF2CA5B));
      }
    } else if (rugId == 'rug_patchwork') {
      const patches = <Color>[
        Color(0xFF7CB8C4),
        Color(0xFFF0A9B8),
        Color(0xFF9EC98B),
        Color(0xFFF2D27C),
      ];
      for (var i = 0; i < 4; i++) {
        canvas.drawCircle(
          rugRect.center.translate(
            (i - 1.5) * rugRect.width * 0.19,
            i.isEven ? -rugRect.height * 0.10 : rugRect.height * 0.10,
          ),
          rugRect.width * 0.085,
          Paint()..color = patches[i].withValues(alpha: 0.48),
        );
      }
    } else if (rugId == 'rug_tartan') {
      final sA = Paint()
        ..color = const Color(0xFF6B3E2E).withValues(alpha: 0.24)
        ..strokeWidth = 7.5;
      final sB = Paint()
        ..color = const Color(0xFFFFEBC2).withValues(alpha: 0.36)
        ..strokeWidth = 3.2;
      for (double dx = -rugRect.width * 0.5;
          dx <= rugRect.width * 0.5;
          dx += 32) {
        canvas.drawLine(
          Offset(rugRect.center.dx + dx, rugRect.top),
          Offset(rugRect.center.dx + dx, rugRect.bottom),
          sA,
        );
        canvas.drawLine(
          Offset(rugRect.center.dx + dx + 12, rugRect.top),
          Offset(rugRect.center.dx + dx + 12, rugRect.bottom),
          sB,
        );
      }
      for (double dy = -rugRect.height * 0.45;
          dy <= rugRect.height * 0.45;
          dy += 24) {
        canvas.drawLine(
          Offset(rugRect.left, rugRect.center.dy + dy),
          Offset(rugRect.right, rugRect.center.dy + dy),
          sA,
        );
      }
    }
    canvas.restore();
    canvas.drawOval(rugRect.deflate(1.0), _strokeInk(1.3));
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
      final center = _pt(imgRect, 0.59, 0.695);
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
      old.yarnOffsetX != yarnOffsetX;
}

/// Foreground flying accents rendered ABOVE furniture PNGs and cats so they
/// never get occluded behind the aquarium, fireplace, or beds.
class RoomForegroundOverlayPainter extends CustomPainter {
  const RoomForegroundOverlayPainter({
    required this.t,
    required this.activeToys,
  });

  final double t;
  final Set<String> activeToys;

  static const Color _ink = Color(0xFF5A4035);

  @override
  void paint(Canvas canvas, Size size) {
    if (!activeToys.contains('toy_butterfly')) return;
    final imgRect = RoomAmbientOverlayPainter.coverRect(size);
    final bx = size.width * (0.50 + sin(t * 2 * pi) * 0.30);
    final by = imgRect.top +
        imgRect.height * 0.50 +
        sin(t * 2 * pi * 2) * (imgRect.height * 0.045);
    final flap = 0.50 + 0.50 * sin(t * 2 * pi * 9).abs();

    canvas.save();
    canvas.translate(bx, by);
    // Tiny soft flutter shadow dot beneath the wings.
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

  @override
  bool shouldRepaint(covariant RoomForegroundOverlayPainter old) =>
      old.t != t || old.activeToys != activeToys;
}
