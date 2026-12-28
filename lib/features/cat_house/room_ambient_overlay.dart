import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Exact pixel-aligned overlays mapped through the `BoxFit.cover` rectangle of
/// the 768x1024 watercolor room (`room_day.jpg` / `room_night.jpg`).
///
/// Window glass panes, curtains, wooden mullions, and the oval woven rug all
/// align to the exact millimeter on every phone and browser aspect ratio!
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
    this.isNight = false,
  });

  final double t;
  final String windowId;
  final String rugId;
  final String bedId;
  final String plantId;
  final String bowlId;
  final Set<String> activeToys;
  final double yarnOffsetX;
  final bool isNight;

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

  Paint _strokeInk([double width = 1.6]) => Paint()
    ..color = _ink.withValues(alpha: 0.72)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  /// Exact 4-pane window glass path hugging the curved curtains and excluding
  /// the wooden frame, cross-mullions, and windowsill.
  static Path _windowGlassPath(Rect r) {
    Path quad(List<(double, double)> pts) {
      final p = Path()..moveTo(r.left + pts[0].$1 * r.width, r.top + pts[0].$2 * r.height);
      for (var i = 1; i < pts.length; i++) {
        p.lineTo(r.left + pts[i].$1 * r.width, r.top + pts[i].$2 * r.height);
      }
      return p..close();
    }

    return Path()
      ..addPath(
        quad(const <(double, double)>[
          (0.415, 0.084),
          (0.506, 0.084),
          (0.506, 0.218),
          (0.376, 0.218),
        ]),
        Offset.zero,
      )
      ..addPath(
        quad(const <(double, double)>[
          (0.526, 0.084),
          (0.630, 0.084),
          (0.674, 0.218),
          (0.526, 0.218),
        ]),
        Offset.zero,
      )
      ..addPath(
        quad(const <(double, double)>[
          (0.370, 0.233),
          (0.506, 0.233),
          (0.506, 0.378),
          (0.362, 0.378),
          (0.354, 0.312),
        ]),
        Offset.zero,
      )
      ..addPath(
        quad(const <(double, double)>[
          (0.526, 0.233),
          (0.679, 0.233),
          (0.698, 0.312),
          (0.690, 0.378),
          (0.526, 0.378),
        ]),
        Offset.zero,
      );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final imgRect = coverRect(size);
    final w = size.width;
    final h = size.height;
    final floorY = imgRect.top + 0.63 * imgRect.height;

    _paintWindowEffects(canvas, imgRect);
    _paintRugOverlay(canvas, imgRect);
    _paintPlantsAndWall(canvas, imgRect, w, h, floorY);
    _paintAquariumAndStars(canvas, imgRect, w, h, floorY);
    _paintFallbackBed(canvas, imgRect);
    _paintSpecialBowl(canvas, imgRect);
    _paintMovingToys(canvas, imgRect, w, h, floorY);
  }

  void _paintWindowEffects(Canvas canvas, Rect imgRect) {
    if (windowId != 'win_sunset' &&
        windowId != 'win_snow' &&
        windowId != 'win_rain' &&
        windowId != 'win_sakura') {
      return;
    }

    final glassBounds = Rect.fromPoints(
      _pt(imgRect, 0.35, 0.084),
      _pt(imgRect, 0.70, 0.38),
    );
    canvas.save();
    canvas.clipPath(_windowGlassPath(imgRect));

    if (windowId == 'win_sunset' && !isNight) {
      // Warm peach-golden sunset wash + glowing sun peeking behind the mullion!
      canvas.drawRect(
        glassBounds,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              const Color(0xFFFF8F6B).withValues(alpha: 0.45),
              const Color(0xFFFFD38E).withValues(alpha: 0.55),
            ],
          ).createShader(glassBounds),
      );
      final sunCenter = _pt(imgRect, 0.56, 0.255);
      final sunR = imgRect.width * 0.095;
      canvas.drawCircle(
        sunCenter,
        sunR * 1.9,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFE594).withValues(alpha: 0.75),
              const Color(0xFFFFB26B).withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: sunCenter, radius: sunR * 1.9)),
      );
      canvas.drawCircle(
        sunCenter,
        sunR,
        Paint()..color = const Color(0xFFFFF1B8),
      );
    } else if (windowId == 'win_snow') {
      // Soft cool winter sky tint strictly behind the window glass.
      canvas.drawRect(
        glassBounds,
        Paint()..color = const Color(0xFFCDE6F5).withValues(alpha: isNight ? 0.14 : 0.32),
      );
      for (var i = 0; i < 24; i++) {
        final fx = glassBounds.left +
            ((i * 29 + sin(t * 2 * pi + i) * 10) % glassBounds.width);
        final fy = glassBounds.top +
            ((t * glassBounds.height + i * 21) % glassBounds.height);
        canvas.drawCircle(
          Offset(fx, fy),
          (i % 3 == 0) ? 2.6 : 1.7,
          Paint()..color = Colors.white.withValues(alpha: 0.92),
        );
      }
    } else if (windowId == 'win_rain') {
      canvas.drawRect(
        glassBounds,
        Paint()..color = const Color(0xFF5D7690).withValues(alpha: 0.34),
      );
      final drop = Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 24; i++) {
        final rx = glassBounds.left +
            ((i * 19 - t * 44) % glassBounds.width);
        final ry = glassBounds.top +
            ((t * glassBounds.height * 2.2 + i * 17) % glassBounds.height);
        canvas.drawLine(Offset(rx, ry), Offset(rx - 4, ry + 11), drop);
      }
    } else if (windowId == 'win_sakura') {
      // Soft spring blush wash + fluttering sakura petals STRICTLY behind glass!
      canvas.drawRect(
        glassBounds,
        Paint()..color = const Color(0xFFFFDCE8).withValues(alpha: isNight ? 0.12 : 0.28),
      );
      for (var i = 0; i < 16; i++) {
        final px = glassBounds.left +
            ((i * 23 + t * 52 + sin(t * 2 * pi + i) * 12) % glassBounds.width);
        final py = glassBounds.top +
            ((t * glassBounds.height * 1.15 + i * 19) % glassBounds.height);
        canvas.save();
        canvas.translate(px, py);
        canvas.rotate(t * 2 * pi + i);
        canvas.drawOval(
          const Rect.fromLTWH(-4.2, -2.3, 8.4, 4.6),
          Paint()..color = const Color(0xFFFFA5C0).withValues(alpha: 0.92),
        );
        canvas.restore();
      }
    }

    canvas.restore();
  }

  /// Exact pixel-aligned oval overlay sitting flush on the woven cream rug!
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
      for (double dx = -rugRect.width * 0.5; dx <= rugRect.width * 0.5; dx += 32) {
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
      for (double dy = -rugRect.height * 0.45; dy <= rugRect.height * 0.45; dy += 24) {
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

  void _paintPlantsAndWall(
    Canvas canvas,
    Rect imgRect,
    double w,
    double h,
    double floorY,
  ) {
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
      final base = Offset(imgRect.left + imgRect.width * 0.50, floorY + 2);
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
      final base = Offset(imgRect.left + imgRect.width * 0.50, floorY + 2);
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
      final sill = _pt(imgRect, 0.516, 0.398);
      final vase = RRect.fromRectAndRadius(
        Rect.fromCenter(center: sill.translate(0, -10), width: 22, height: 20),
        const Radius.circular(8),
      );
      canvas.drawRRect(vase, Paint()..color = const Color(0xFFF2D4CA));
      canvas.drawRRect(vase, _strokeInk(1.3));
      for (final dx in <double>[-7, 0, 7]) {
        canvas.drawLine(
          sill.translate(dx * 0.3, -20),
          sill.translate(dx, -34),
          Paint()
            ..color = const Color(0xFF6A9F6C)
            ..strokeWidth = 1.8,
        );
        canvas.drawCircle(
          sill.translate(dx, -36),
          4.8,
          Paint()
            ..color = dx == 0
                ? const Color(0xFFFFD87A)
                : const Color(0xFFF4A9BE),
        );
      }
    } else if (plantId == 'plant_fireplace') {
      final base = Offset(imgRect.left + imgRect.width * 0.50, floorY + 2);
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
    Rect imgRect,
    double w,
    double h,
    double floorY,
  ) {
    if (activeToys.contains('toy_stars')) {
      for (var i = 0; i < 3; i++) {
        final x = w * (0.28 + i * 0.085);
        final swing = sin(t * 2 * pi + i) * 5;
        final len = h * (0.085 + (i % 2) * 0.042);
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

  void _paintFallbackBed(Canvas canvas, Rect imgRect) {
    if (bedId == 'bed_tent' || bedId == 'bed_basket') return;
    final center = _pt(imgRect, 0.83, 0.655);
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

  /// Special bowls (`fountain` and `sakura`) positioned flush on the floor;
  /// `bowl_basic` renders the hand-drawn `furn_bowls.png`.
  void _paintSpecialBowl(Canvas canvas, Rect imgRect) {
    if (bowlId != 'bowl_fountain' && bowlId != 'bowl_sakura') return;
    final center = _pt(imgRect, 0.255, 0.675);
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(0, 11), width: 56, height: 15),
      Paint()..color = _ink.withValues(alpha: 0.16),
    );
    if (bowlId == 'bowl_fountain') {
      final base =
          Rect.fromCenter(center: center.translate(0, 4), width: 52, height: 21);
      canvas.drawOval(base, Paint()..color = const Color(0xFF77C8D2));
      canvas.drawOval(base, _strokeInk());
      final spout = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center.translate(0, -10), width: 12, height: 24),
        const Radius.circular(5),
      );
      canvas.drawRRect(spout, Paint()..color = const Color(0xFFB7ECF0));
      canvas.drawRRect(spout, _strokeInk(1.4));
      final splash = 4 + 4 * sin(t * 2 * pi * 3);
      canvas.drawCircle(
        center.translate(0, -23 - splash * 0.5),
        4.4,
        Paint()..color = Colors.white.withValues(alpha: 0.92),
      );
    } else if (bowlId == 'bowl_sakura') {
      final outer =
          Rect.fromCenter(center: center.translate(0, 3), width: 50, height: 21);
      canvas.drawOval(outer, Paint()..color = const Color(0xFFF3B3C8));
      canvas.drawOval(outer, _strokeInk());
      final rim =
          Rect.fromCenter(center: center.translate(0, -2), width: 42, height: 13);
      canvas.drawOval(rim, Paint()..color = const Color(0xFFFFFBF4));
      canvas.drawOval(
        rim,
        Paint()
          ..color = const Color(0xFFE3B954)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
  }

  void _paintMovingToys(
    Canvas canvas,
    Rect imgRect,
    double w,
    double h,
    double floorY,
  ) {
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
      final mx = imgRect.left + imgRect.width * (0.50 + sin(t * 2 * pi) * 0.24);
      final my = imgRect.top + imgRect.height * 0.81 + cos(t * 2 * pi * 2) * 9;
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
        imgRect.top + imgRect.height * 0.73,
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
      old.yarnOffsetX != yarnOffsetX ||
      old.isNight != isNight;
}
