import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Hand-tuned warm watercolor-style overlays & animated items layered on top
/// of the illustrated room (`room_day.jpg` / `room_night.jpg`) so **every single**
/// item in [CatHouseCatalog] visibly works and matches the cozy cocoa ink style.
class RoomAmbientOverlayPainter extends CustomPainter {
  const RoomAmbientOverlayPainter({
    required this.t,
    required this.windowId,
    required this.rugId,
    required this.bedId,
    required this.plantId,
    required this.bowlId,
    required this.activeToys,
    required this.yarnOffsetX,
  });

  final double t;
  final String windowId;
  final String rugId;
  final String bedId;
  final String plantId;
  final String bowlId;
  final Set<String> activeToys;
  final double yarnOffsetX;

  static const Color _ink = Color(0xFF5A4035);

  Paint _strokeInk([double width = 1.6]) => Paint()
    ..color = _ink.withValues(alpha: 0.72)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final floorY = h * 0.63;

    _paintWindowWeather(canvas, w, h);
    _paintRugOverlay(canvas, w, h);
    _paintPlantsAndWall(canvas, w, h, floorY);
    _paintAquariumAndStars(canvas, w, h, floorY);
    _paintFallbackBed(canvas, w, h);
    _paintSpecialBowl(canvas, w, h);
    _paintMovingToys(canvas, w, h, floorY);
  }

  void _paintWindowWeather(Canvas canvas, double w, double h) {
    final winRect = Rect.fromLTRB(w * 0.30, h * 0.08, w * 0.70, h * 0.41);
    if (windowId != 'win_snow' &&
        windowId != 'win_rain' &&
        windowId != 'win_sakura') {
      return;
    }
    canvas.save();
    canvas.clipRect(winRect);
    if (windowId == 'win_snow') {
      for (var i = 0; i < 20; i++) {
        final fx = winRect.left +
            ((i * 29 + sin(t * 2 * pi + i) * 10) % winRect.width);
        final fy =
            winRect.top + ((t * winRect.height + i * 21) % winRect.height);
        canvas.drawCircle(
          Offset(fx, fy),
          (i % 3 == 0) ? 2.8 : 1.8,
          Paint()..color = Colors.white.withValues(alpha: 0.90),
        );
      }
      canvas.drawRect(
        Rect.fromLTWH(winRect.left, winRect.bottom - 10, winRect.width, 10),
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    } else if (windowId == 'win_rain') {
      final drop = Paint()
        ..color = Colors.white.withValues(alpha: 0.60)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 22; i++) {
        final rx = winRect.left + ((i * 19 - t * 40) % winRect.width);
        final ry =
            winRect.top + ((t * winRect.height * 2.2 + i * 17) % winRect.height);
        canvas.drawLine(Offset(rx, ry), Offset(rx - 4, ry + 11), drop);
      }
    } else if (windowId == 'win_sakura') {
      // Soft sakura branch peeking into top-left window pane.
      canvas.drawLine(
        Offset(winRect.left - 2, winRect.top + 28),
        Offset(winRect.left + winRect.width * 0.56, winRect.top + 10),
        Paint()
          ..color = const Color(0xFF6B4E42)
          ..strokeWidth = 4.2
          ..strokeCap = StrokeCap.round,
      );
      for (var i = 0; i < 6; i++) {
        final bx = winRect.left + 10 + i * 13.0;
        final by = winRect.top + 26 - i * 2.6 + (i.isEven ? -3 : 4);
        canvas.drawCircle(
          Offset(bx, by),
          9.5,
          Paint()
            ..color = i.isEven
                ? const Color(0xFFFFC1D4)
                : const Color(0xFFFFE0EA),
        );
      }
      for (var i = 0; i < 14; i++) {
        final px = winRect.left +
            ((i * 23 + t * 55 + sin(t * 2 * pi + i) * 12) % winRect.width);
        final py =
            winRect.top + ((t * winRect.height * 1.1 + i * 19) % winRect.height);
        canvas.save();
        canvas.translate(px, py);
        canvas.rotate(t * 2 * pi + i);
        canvas.drawOval(
          const Rect.fromLTWH(-4.5, -2.5, 9, 5),
          Paint()..color = const Color(0xFFFFA8C2).withValues(alpha: 0.92),
        );
        canvas.restore();
      }
    }
    canvas.restore();
  }

  /// Soft translucent rug tint/pattern keeping the hand-drawn woven rug visible.
  void _paintRugOverlay(Canvas canvas, double w, double h) {
    if (rugId == 'rug_cream') return;
    final rugRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.82),
      width: w * 0.88,
      height: h * 0.19,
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
      Paint()..color = tint.withValues(alpha: rugId == 'rug_cloud' ? 0.82 : 0.62),
    );
    if (rugId == 'rug_meadow') {
      for (var i = 0; i < 6; i++) {
        final dx = (i - 2.5) * (w * 0.11);
        final dy = i.isEven ? -h * 0.032 : h * 0.028;
        final c = rugRect.center.translate(dx, dy);
        canvas.drawCircle(c, 4.2, Paint()..color = Colors.white.withValues(alpha: 0.92));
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
          rugRect.center.translate((i - 1.5) * w * 0.16, i.isEven ? -10 : 10),
          w * 0.075,
          Paint()..color = patches[i].withValues(alpha: 0.45),
        );
      }
    } else if (rugId == 'rug_tartan') {
      final sA = Paint()
        ..color = const Color(0xFF6B3E2E).withValues(alpha: 0.22)
        ..strokeWidth = 8;
      final sB = Paint()
        ..color = const Color(0xFFFFEBC2).withValues(alpha: 0.34)
        ..strokeWidth = 3.5;
      for (double dx = -w * 0.45; dx <= w * 0.45; dx += 34) {
        canvas.drawLine(
          Offset(rugRect.center.dx + dx, rugRect.top),
          Offset(rugRect.center.dx + dx, rugRect.bottom),
          sA,
        );
        canvas.drawLine(
          Offset(rugRect.center.dx + dx + 13, rugRect.top),
          Offset(rugRect.center.dx + dx + 13, rugRect.bottom),
          sB,
        );
      }
      for (double dy = -h * 0.09; dy <= h * 0.09; dy += 26) {
        canvas.drawLine(
          Offset(rugRect.left, rugRect.center.dy + dy),
          Offset(rugRect.right, rugRect.center.dy + dy),
          sA,
        );
      }
    }
    canvas.restore();
    canvas.drawOval(rugRect.deflate(2), _strokeInk(1.4));
  }

  void _paintPlantsAndWall(Canvas canvas, double w, double h, double floorY) {
    if (plantId == 'plant_lights') {
      final path = Path()
        ..moveTo(0, h * 0.055)
        ..quadraticBezierTo(w * 0.25, h * 0.125, w * 0.5, h * 0.038)
        ..quadraticBezierTo(w * 0.75, h * 0.125, w, h * 0.055);
      canvas.drawPath(
        path,
        Paint()
          ..color = _ink.withValues(alpha: 0.65)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
      for (var i = 1; i <= 9; i++) {
        final u = i / 10.0;
        final x = w * u;
        final y = h * (0.055 + 0.045 * sin(u * pi * 2).abs());
        final glow = 0.72 + 0.28 * sin(t * 2 * pi * 2 + i * 1.4);
        canvas.drawCircle(
          Offset(x, y + 4),
          10 * glow,
          Paint()..color = const Color(0xFFFFD86B).withValues(alpha: 0.30),
        );
        canvas.drawCircle(
          Offset(x, y + 4),
          4.2,
          Paint()..color = const Color(0xFFFFECA2),
        );
      }
    } else if (plantId == 'plant_cactus') {
      final base = Offset(w * 0.50, floorY + 2);
      canvas.drawOval(
        Rect.fromCenter(center: base.translate(0, 2), width: 32, height: 8),
        Paint()..color = _ink.withValues(alpha: 0.16),
      );
      final pot = RRect.fromRectAndRadius(
        Rect.fromCenter(center: base.translate(0, -13), width: 28, height: 24),
        const Radius.circular(6),
      );
      canvas.drawRRect(pot, Paint()..color = const Color(0xFFD6896A));
      canvas.drawRRect(pot, _strokeInk());
      final body = RRect.fromRectAndRadius(
        Rect.fromCenter(center: base.translate(0, -37), width: 16, height: 28),
        const Radius.circular(8),
      );
      canvas.drawRRect(body, Paint()..color = const Color(0xFF7CB277));
      canvas.drawRRect(body, _strokeInk());
      canvas.drawCircle(
        base.translate(0, -52),
        5.0,
        Paint()..color = const Color(0xFFF4A9BE),
      );
    } else if (plantId == 'plant_monstera') {
      final base = Offset(w * 0.50, floorY + 2);
      canvas.drawOval(
        Rect.fromCenter(center: base.translate(0, 2), width: 42, height: 10),
        Paint()..color = _ink.withValues(alpha: 0.16),
      );
      final pot = RRect.fromRectAndRadius(
        Rect.fromCenter(center: base.translate(0, -16), width: 36, height: 30),
        const Radius.circular(9),
      );
      canvas.drawRRect(pot, Paint()..color = const Color(0xFFEADBC8));
      canvas.drawRRect(pot, _strokeInk());
      for (final angle in <double>[-0.68, -0.22, 0.24, 0.68]) {
        canvas.save();
        canvas.translate(base.dx, base.dy - 30);
        canvas.rotate(angle + sin(t * 2 * pi) * 0.03);
        const leaf = Rect.fromLTWH(-10, -38, 20, 28);
        canvas.drawOval(leaf, Paint()..color = const Color(0xFF629F6F));
        canvas.drawOval(leaf, _strokeInk(1.3));
        canvas.restore();
      }
    } else if (plantId == 'plant_arch') {
      // Cute flower garland & ceramic vase perched on the windowsill!
      final sill = Offset(w * 0.50, h * 0.415);
      final vase = RRect.fromRectAndRadius(
        Rect.fromCenter(center: sill.translate(0, -11), width: 22, height: 22),
        const Radius.circular(8),
      );
      canvas.drawRRect(vase, Paint()..color = const Color(0xFFF2D4CA));
      canvas.drawRRect(vase, _strokeInk(1.3));
      for (final dx in <double>[-7, 0, 7]) {
        canvas.drawLine(
          sill.translate(dx * 0.3, -22),
          sill.translate(dx, -36),
          Paint()
            ..color = const Color(0xFF6A9F6C)
            ..strokeWidth = 1.8,
        );
        canvas.drawCircle(
          sill.translate(dx, -38),
          5.0,
          Paint()
            ..color = dx == 0
                ? const Color(0xFFFFD87A)
                : const Color(0xFFF4A9BE),
        );
      }
    } else if (plantId == 'plant_fireplace') {
      final base = Offset(w * 0.50, floorY + 2);
      final flicker = 0.86 + 0.14 * sin(t * 2 * pi * 5);
      canvas.drawCircle(
        base.translate(0, -16),
        68 * flicker,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFA854).withValues(alpha: 0.34),
              const Color(0xFFFFA854).withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: base.translate(0, -16),
              radius: 68 * flicker,
            ),
          ),
      );
      final mantle = RRect.fromRectAndRadius(
        Rect.fromCenter(center: base.translate(0, -28), width: 70, height: 56),
        const Radius.circular(8),
      );
      canvas.drawRRect(mantle, Paint()..color = const Color(0xFFC8876D));
      canvas.drawRRect(mantle, _strokeInk());
      final shelf = RRect.fromRectAndRadius(
        Rect.fromCenter(center: base.translate(0, -58), width: 82, height: 10),
        const Radius.circular(5),
      );
      canvas.drawRRect(shelf, Paint()..color = const Color(0xFFF3E4D4));
      canvas.drawRRect(shelf, _strokeInk());
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base.translate(0, -19), width: 42, height: 34),
          const Radius.circular(16),
        ),
        Paint()..color = const Color(0xFF3E2C28),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: base.translate(0, -13 - sin(t * 2 * pi * 4) * 2),
          width: 24 * flicker,
          height: 26 * flicker,
        ),
        Paint()..color = const Color(0xFFFF9148),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: base.translate(0, -10),
          width: 13 * flicker,
          height: 15 * flicker,
        ),
        Paint()..color = const Color(0xFFFFE073),
      );
    }
  }

  void _paintAquariumAndStars(
    Canvas canvas,
    double w,
    double h,
    double floorY,
  ) {
    if (activeToys.contains('toy_stars')) {
      for (var i = 0; i < 3; i++) {
        final x = w * (0.28 + i * 0.085);
        final swing = sin(t * 2 * pi + i) * 5;
        final len = h * (0.09 + (i % 2) * 0.045);
        canvas.drawLine(
          Offset(x, 0),
          Offset(x + swing, len),
          Paint()
            ..color = const Color(0xFF9D7E62)
            ..strokeWidth = 1.4,
        );
        final center = Offset(x + swing, len + 7);
        canvas.drawCircle(center, 7.5, Paint()..color = const Color(0xFFF7D57A));
        canvas.drawCircle(center, 7.5, _strokeInk(1.2));
      }
    }

    if (activeToys.contains('toy_aquarium')) {
      final left = activeToys.contains('toy_tower') ? w * 0.68 : w * 0.05;
      final cab = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, floorY - 46, 68, 46),
        const Radius.circular(6),
      );
      canvas.drawRRect(cab, Paint()..color = const Color(0xFFB38B67));
      canvas.drawRRect(cab, _strokeInk());
      final tank = RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 3, floorY - 82, 62, 36),
        const Radius.circular(7),
      );
      canvas.drawRRect(
        tank,
        Paint()..color = const Color(0xFF83CCE0).withValues(alpha: 0.88),
      );
      final f1x = left + 14 + (0.5 + 0.5 * sin(t * 2 * pi)) * 34;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(f1x, floorY - 68), width: 12, height: 7),
        Paint()..color = const Color(0xFFF29154),
      );
      final f2x = left + 14 + (0.5 + 0.5 * cos(t * 2 * pi)) * 34;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(f2x, floorY - 56), width: 10, height: 6),
        Paint()..color = const Color(0xFFFFD86B),
      );
      for (var i = 0; i < 3; i++) {
        final by = floorY - 49 - ((t * 36 + i * 13) % 30);
        canvas.drawCircle(
          Offset(left + 14 + i * 18, by),
          2.0,
          Paint()..color = Colors.white.withValues(alpha: 0.78),
        );
      }
      canvas.drawRRect(tank, _strokeInk(1.8));
    }
  }

  /// Hand-styled fallback beds (`box`, `pillow`, `royal`) when `basket` or
  /// `tent` PNGs aren't selected — every single bed option looks distinct!
  void _paintFallbackBed(Canvas canvas, double w, double h) {
    if (bedId == 'bed_tent' || bedId == 'bed_basket') return;
    final center = Offset(w * 0.83, h * 0.65);
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(0, 14), width: 84, height: 18),
      Paint()..color = _ink.withValues(alpha: 0.16),
    );

    if (bedId == 'bed_pillow') {
      final outer = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 84, height: 32),
        const Radius.circular(16),
      );
      canvas.drawRRect(outer, Paint()..color = const Color(0xFFC4A8DE));
      canvas.drawRRect(outer, _strokeInk());
      final inner = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center.translate(0, -3), width: 66, height: 18),
        const Radius.circular(10),
      );
      canvas.drawRRect(inner, Paint()..color = const Color(0xFFE7D8F6));
      canvas.drawRRect(inner, _strokeInk(1.2));
    } else if (bedId == 'bed_royal') {
      final outer = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 86, height: 36),
        const Radius.circular(18),
      );
      canvas.drawRRect(outer, Paint()..color = const Color(0xFFD67391));
      canvas.drawRRect(outer, _strokeInk());
      final inner = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center.translate(0, -5), width: 68, height: 18),
        const Radius.circular(10),
      );
      canvas.drawRRect(inner, Paint()..color = const Color(0xFFF6C2D1));
      canvas.drawRRect(inner, _strokeInk(1.2));
      canvas.drawCircle(
        center.translate(-40, 6),
        5.5,
        Paint()..color = const Color(0xFFF2CC5A),
      );
      canvas.drawCircle(center.translate(-40, 6), 5.5, _strokeInk(1.2));
    } else {
      // Classic cozy cardboard box!
      final box = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 78, height: 34),
        const Radius.circular(4),
      );
      canvas.drawRRect(box, Paint()..color = const Color(0xFFD8AE82));
      canvas.drawRRect(box, _strokeInk());
      final flap = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center.translate(0, -14), width: 86, height: 10),
        const Radius.circular(3),
      );
      canvas.drawRRect(flap, Paint()..color = const Color(0xFFE7C59E));
      canvas.drawRRect(flap, _strokeInk(1.4));
    }
  }

  /// Special bowls (`fountain` and `sakura`) rendered in warm cocoa-ink style;
  /// `bowl_basic` & `bowl_fish` use the hand-drawn `furn_bowls.png`.
  void _paintSpecialBowl(Canvas canvas, double w, double h) {
    if (bowlId != 'bowl_fountain' && bowlId != 'bowl_sakura') return;
    final center = Offset(w * 0.255, h * 0.675);
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(0, 10), width: 52, height: 14),
      Paint()..color = _ink.withValues(alpha: 0.16),
    );
    if (bowlId == 'bowl_fountain') {
      final base = Rect.fromCenter(center: center.translate(0, 4), width: 48, height: 19);
      canvas.drawOval(base, Paint()..color = const Color(0xFF77C8D2));
      canvas.drawOval(base, _strokeInk());
      final spout = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center.translate(0, -9), width: 11, height: 22),
        const Radius.circular(5),
      );
      canvas.drawRRect(spout, Paint()..color = const Color(0xFFB7ECF0));
      canvas.drawRRect(spout, _strokeInk(1.4));
      final splash = 4 + 4 * sin(t * 2 * pi * 3);
      canvas.drawCircle(
        center.translate(0, -21 - splash * 0.5),
        4.2,
        Paint()..color = Colors.white.withValues(alpha: 0.90),
      );
    } else if (bowlId == 'bowl_sakura') {
      final outer = Rect.fromCenter(center: center.translate(0, 3), width: 46, height: 20);
      canvas.drawOval(outer, Paint()..color = const Color(0xFFF3B3C8));
      canvas.drawOval(outer, _strokeInk());
      final rim = Rect.fromCenter(center: center.translate(0, -2), width: 38, height: 12);
      canvas.drawOval(rim, Paint()..color = const Color(0xFFFFFBF4));
      canvas.drawOval(
        rim,
        Paint()
          ..color = const Color(0xFFE3B954)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }
  }

  void _paintMovingToys(Canvas canvas, double w, double h, double floorY) {
    if (activeToys.contains('toy_butterfly')) {
      final bx = w * (0.50 + sin(t * 2 * pi) * 0.28);
      final by = floorY - 34 + sin(t * 2 * pi * 2) * 22;
      final flap = 0.55 + 0.45 * sin(t * 2 * pi * 9).abs();
      canvas.save();
      canvas.translate(bx, by);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(-6 * flap, -3), width: 12 * flap, height: 9),
        Paint()..color = const Color(0xFFB5A4EB).withValues(alpha: 0.92),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(6 * flap, -3), width: 12 * flap, height: 9),
        Paint()..color = const Color(0xFFF6B7C9).withValues(alpha: 0.92),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 3.2, height: 9.5),
        Paint()..color = _ink,
      );
      canvas.restore();
    }

    if (activeToys.contains('toy_mouse')) {
      final mx = w * (0.50 + sin(t * 2 * pi) * 0.24);
      final my = h * 0.80 + cos(t * 2 * pi * 2) * 9;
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
      final body = Rect.fromCenter(center: Offset.zero, width: 21, height: 12.5);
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
        (w * 0.22 + yarnOffsetX).clamp(28.0, w - 28.0),
        h * 0.72,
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
      old.windowId != windowId ||
      old.rugId != rugId ||
      old.bedId != bedId ||
      old.plantId != plantId ||
      old.bowlId != bowlId ||
      old.activeToys != activeToys ||
      old.yarnOffsetX != yarnOffsetX;
}
