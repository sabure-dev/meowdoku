import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Rich, cozy layered `CustomPainter` for the interactive **Кото-дом**.
class CatRoomPainter extends CustomPainter {
  CatRoomPainter({
    required this.t,
    required this.windowId,
    required this.rugId,
    required this.bedId,
    required this.activeToys,
    required this.plantId,
    required this.bowlId,
    required this.yarnOffsetX,
    required this.nightLampOn,
    required this.fountainBoost,
    this.sleepMode = false,
  });

  final double t; // continuous 0..1 animation phase
  final String windowId;
  final String rugId;
  final String bedId;
  final Set<String> activeToys;
  final String plantId;
  final String bowlId;
  final double yarnOffsetX;
  final bool nightLampOn;
  final double fountainBoost;
  final bool sleepMode;

  bool get _isDarkWindow => windowId == 'win_night';

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final floorY = h * 0.62;

    _paintWallsAndFloor(canvas, w, h, floorY);
    _paintWindow(canvas, w, h, floorY);
    _paintCurtainsAndLamp(canvas, w, h, floorY);
    _paintWallPortrait(canvas, w, h, floorY);
    _paintWallDecor(canvas, w, h, floorY);
    _paintRug(canvas, w, h, floorY);
    _paintToy(canvas, w, h, floorY);
    _paintBed(canvas, w, h, floorY);
    _paintBowl(canvas, w, h, floorY);
    _paintLightingOverlay(canvas, w, h, floorY);
  }

  void _paintWallsAndFloor(Canvas canvas, double w, double h, double floorY) {
    // Upper warm wallpaper with subtle vertical stripes.
    final wallTop = _isDarkWindow
        ? const Color(0xFF47405A)
        : (windowId == 'win_sunset'
              ? const Color(0xFFF6DFCF)
              : const Color(0xFFFAF0E4));
    final wallBot = _isDarkWindow
        ? const Color(0xFF39324A)
        : (windowId == 'win_sunset'
              ? const Color(0xFFEBCDBB)
              : const Color(0xFFF1E2D1));
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, floorY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[wallTop, wallBot],
        ).createShader(Rect.fromLTWH(0, 0, w, floorY)),
    );

    final stripePaint = Paint()
      ..color = Colors.white.withValues(alpha: _isDarkWindow ? 0.04 : 0.22);
    for (double x = 0; x < w; x += 26) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 12, floorY * 0.72), stripePaint);
    }

    // Lower wainscoting paneling.
    final panelY = floorY * 0.72;
    canvas.drawRect(
      Rect.fromLTWH(0, panelY, w, floorY - panelY),
      Paint()
        ..color = _isDarkWindow
            ? const Color(0xFF534863)
            : const Color(0xFFE8D3BE),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, panelY - 4, w, 6),
      Paint()
        ..color = _isDarkWindow
            ? const Color(0xFF695D7A)
            : const Color(0xFFD8BC9F),
    );
    final plankSep = Paint()
      ..color = Colors.black.withValues(alpha: 0.05)
      ..strokeWidth = 1.2;
    for (double x = 18; x < w; x += 38) {
      canvas.drawLine(Offset(x, panelY), Offset(x, floorY), plankSep);
    }

    // Warm wooden floor planks.
    final floorPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: _isDarkWindow
            ? const <Color>[Color(0xFF5D4842), Color(0xFF473632)]
            : const <Color>[Color(0xFFD9B28A), Color(0xFFC3966C)],
      ).createShader(Rect.fromLTWH(0, floorY, w, h - floorY));
    canvas.drawRect(Rect.fromLTWH(0, floorY, w, h - floorY), floorPaint);

    final grain = Paint()
      ..color = const Color(0xFF6B4226).withValues(alpha: 0.14)
      ..strokeWidth = 1.2;
    for (double y = floorY + 18; y < h; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(w, y), grain);
    }
    // Baseboard shadow.
    canvas.drawRect(
      Rect.fromLTWH(0, floorY - 7, w, 9),
      Paint()
        ..color = _isDarkWindow
            ? const Color(0xFF3E3130)
            : const Color(0xFFB58C68),
    );
  }

  void _paintWindow(Canvas canvas, double w, double h, double floorY) {
    final winW = min(w * 0.44, 178.0);
    final winH = floorY * 0.56;
    final winRect = Rect.fromCenter(
      center: Offset(w * 0.5, floorY * 0.36),
      width: winW,
      height: winH,
    );
    final rrect = RRect.fromRectAndRadius(winRect, const Radius.circular(18));

    // Outer frame shadow & wood sill.
    canvas.drawRRect(
      rrect.inflate(9),
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );
    canvas.drawRRect(
      rrect.inflate(6),
      Paint()
        ..color = _isDarkWindow
            ? const Color(0xFF7B697A)
            : const Color(0xFFFFFAF2),
    );

    canvas.save();
    canvas.clipRRect(rrect);

    // Sky gradient based on equipped window.
    final skyColors = switch (windowId) {
      'win_sunset' => const <Color>[Color(0xFFFE9A74), Color(0xFFFFDCA3)],
      'win_night' => const <Color>[Color(0xFF1E254D), Color(0xFF3C4B85)],
      'win_snow' => const <Color>[Color(0xFF8EB8D9), Color(0xFFD8ECF8)],
      'win_rain' => const <Color>[Color(0xFF5D7690), Color(0xFF96AEBE)],
      'win_sakura' => const <Color>[Color(0xFF9FD4F7), Color(0xFFFFDFE8)],
      _ => const <Color>[Color(0xFF76C7F5), Color(0xFFD4F1FF)],
    };
    canvas.drawRect(
      winRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: skyColors,
        ).createShader(winRect),
    );

    // Animated weather/sky elements.
    if (windowId == 'win_sunny' || windowId == 'win_sunset') {
      final sunY = windowId == 'win_sunset'
          ? winRect.bottom - 22
          : winRect.top + 32;
      final sunX = winRect.left + winW * (windowId == 'win_sunset' ? 0.5 : 0.72);
      canvas.drawCircle(
        Offset(sunX, sunY),
        windowId == 'win_sunset' ? 28 : 20,
        Paint()
          ..color = windowId == 'win_sunset'
              ? const Color(0xFFFFE599)
              : const Color(0xFFFFF3A8),
      );
      final cloudShift = ((t * winW) % (winW + 70)) - 35;
      _drawCloud(
        canvas,
        Offset(winRect.left + cloudShift, winRect.top + 48),
        0.9,
      );
      _drawCloud(
        canvas,
        Offset(
          winRect.left + ((cloudShift + winW * 0.55) % (winW + 70)) - 35,
          winRect.top + 82,
        ),
        0.65,
      );
    } else if (windowId == 'win_night') {
      final moonCenter = Offset(winRect.left + winW * 0.72, winRect.top + 36);
      canvas.drawCircle(
        moonCenter,
        18,
        Paint()..color = const Color(0xFFFFF4C2),
      );
      canvas.drawCircle(
        moonCenter.translate(7, -4),
        15,
        Paint()..color = const Color(0xFF283260),
      );
      for (var i = 0; i < 14; i++) {
        final sx = winRect.left + ((i * 37) % winW.toInt());
        final sy = winRect.top + ((i * 29) % (winH * 0.72).toInt());
        final alpha = 0.4 + 0.6 * (0.5 + 0.5 * sin((t * 2 * pi * 2) + i));
        canvas.drawCircle(
          Offset(sx, sy),
          i % 3 == 0 ? 2.4 : 1.5,
          Paint()..color = Colors.white.withValues(alpha: alpha),
        );
      }
    } else if (windowId == 'win_snow') {
      for (var i = 0; i < 20; i++) {
        final fx = winRect.left + ((i * 29 + sin(t * 2 * pi + i) * 10) % winW);
        final fy = winRect.top + ((t * winH + i * 21) % winH);
        canvas.drawCircle(
          Offset(fx, fy),
          (i % 3 == 0) ? 3.0 : 1.9,
          Paint()..color = Colors.white.withValues(alpha: 0.92),
        );
      }
      // Snow ridge at bottom.
      canvas.drawRect(
        Rect.fromLTWH(winRect.left, winRect.bottom - 14, winW, 14),
        Paint()..color = Colors.white.withValues(alpha: 0.92),
      );
    } else if (windowId == 'win_rain') {
      final drop = Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 22; i++) {
        final rx = winRect.left + ((i * 19 - t * 40) % winW);
        final ry = winRect.top + ((t * winH * 2.2 + i * 17) % winH);
        canvas.drawLine(Offset(rx, ry), Offset(rx - 4, ry + 11), drop);
      }
    } else if (windowId == 'win_sakura') {
      // Soft sakura branch + drifting pink petals!
      canvas.drawLine(
        Offset(winRect.left, winRect.top + 28),
        Offset(winRect.left + winW * 0.62, winRect.top + 10),
        Paint()
          ..color = const Color(0xFF6B4E42)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
      for (var i = 0; i < 7; i++) {
        final bx = winRect.left + 12 + i * 14.0;
        final by = winRect.top + 26 - i * 2.4 + (i.isEven ? -4 : 5);
        canvas.drawCircle(
          Offset(bx, by),
          10.5,
          Paint()
            ..color = i.isEven
                ? const Color(0xFFFFC1D4)
                : const Color(0xFFFFDCE7),
        );
      }
      for (var i = 0; i < 12; i++) {
        final px =
            winRect.left + ((i * 23 + t * 55 + sin(t * 2 * pi + i) * 14) % winW);
        final py = winRect.top + ((t * winH * 1.1 + i * 19) % winH);
        canvas.save();
        canvas.translate(px, py);
        canvas.rotate(t * 2 * pi + i);
        canvas.drawOval(
          const Rect.fromLTWH(-4.5, -2.5, 9, 5),
          Paint()..color = const Color(0xFFFFA8C2).withValues(alpha: 0.9),
        );
        canvas.restore();
      }
    }

    canvas.restore();

    // Window crossbars.
    final barPaint = Paint()
      ..color = _isDarkWindow
          ? const Color(0xFF7B697A)
          : const Color(0xFFFFFAF2)
      ..strokeWidth = 5.5;
    canvas.drawLine(
      Offset(winRect.center.dx, winRect.top),
      Offset(winRect.center.dx, winRect.bottom),
      barPaint,
    );
    canvas.drawLine(
      Offset(winRect.left, winRect.center.dy),
      Offset(winRect.right, winRect.center.dy),
      barPaint,
    );
    // Cozy windowsill.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(winRect.center.dx, winRect.bottom + 5),
          width: winW + 24,
          height: 11,
        ),
        const Radius.circular(6),
      ),
      Paint()
        ..color = _isDarkWindow
            ? const Color(0xFF6B5A6B)
            : const Color(0xFFEAD7C3),
    );
  }

  void _paintCurtainsAndLamp(Canvas canvas, double w, double h, double floorY) {
    final winW = min(w * 0.44, 178.0);
    final winH = floorY * 0.56;
    final winCenter = Offset(w * 0.5, floorY * 0.36);
    final topY = winCenter.dy - winH / 2 - 10;
    final botY = winCenter.dy + winH / 2 + 18;
    final leftX = winCenter.dx - winW / 2 - 14;
    final rightX = winCenter.dx + winW / 2 + 14;

    // Curtain rod with cute brass finials.
    canvas.drawLine(
      Offset(leftX - 10, topY),
      Offset(rightX + 10, topY),
      Paint()
        ..color = _isDarkWindow
            ? const Color(0xFF8C7966)
            : const Color(0xFFB58A63)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(leftX - 12, topY),
      4.5,
      Paint()..color = const Color(0xFFE0B46C),
    );
    canvas.drawCircle(
      Offset(rightX + 12, topY),
      4.5,
      Paint()..color = const Color(0xFFE0B46C),
    );

    final curtainColor = _isDarkWindow
        ? const Color(0xFF7B678A)
        : (windowId == 'win_sunset'
              ? const Color(0xFFF3B49E)
              : const Color(0xFFF8E5D8));
    final foldColor = _isDarkWindow
        ? const Color(0xFF635270)
        : const Color(0xFFE5CCBC);

    // Left draped curtain.
    final leftPath = Path()
      ..moveTo(leftX - 6, topY + 2)
      ..lineTo(leftX + 20, topY + 2)
      ..quadraticBezierTo(leftX + 6, (topY + botY) * 0.5, leftX + 14, botY)
      ..lineTo(leftX - 12, botY)
      ..close();
    canvas.drawPath(leftPath, Paint()..color = curtainColor);
    canvas.drawLine(
      Offset(leftX + 4, topY + 4),
      Offset(leftX - 2, botY - 2),
      Paint()
        ..color = foldColor
        ..strokeWidth = 2.5,
    );

    // Right draped curtain.
    final rightPath = Path()
      ..moveTo(rightX + 6, topY + 2)
      ..lineTo(rightX - 20, topY + 2)
      ..quadraticBezierTo(rightX - 6, (topY + botY) * 0.5, rightX - 14, botY)
      ..lineTo(rightX + 12, botY)
      ..close();
    canvas.drawPath(rightPath, Paint()..color = curtainColor);
    canvas.drawLine(
      Offset(rightX - 4, topY + 4),
      Offset(rightX + 2, botY - 2),
      Paint()
        ..color = foldColor
        ..strokeWidth = 2.5,
    );

    // Cozy warm pendant ceiling lamp on top-right.
    final lx = w * 0.80;
    final lampSwing = sin(t * 2 * pi) * 3;
    canvas.drawLine(
      Offset(lx, 0),
      Offset(lx + lampSwing, 38),
      Paint()
        ..color = const Color(0xFF6B574C)
        ..strokeWidth = 2,
    );
    final shade = Path()
      ..moveTo(lx + lampSwing - 18, 56)
      ..lineTo(lx + lampSwing - 7, 36)
      ..lineTo(lx + lampSwing + 7, 36)
      ..lineTo(lx + lampSwing + 18, 56)
      ..close();
    canvas.drawPath(
      shade,
      Paint()
        ..color = nightLampOn
            ? const Color(0xFFFFD87A)
            : const Color(0xFFE0D1C5),
    );
    if (nightLampOn) {
      canvas.drawCircle(
        Offset(lx + lampSwing, 58),
        22,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFE694).withValues(alpha: 0.45),
              const Color(0xFFFFE694).withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(center: Offset(lx + lampSwing, 58), radius: 22),
          ),
      );
    }
  }

  void _paintWallPortrait(Canvas canvas, double w, double h, double floorY) {
    final rect = Rect.fromCenter(
      center: Offset(w * 0.84, floorY * 0.45),
      width: 36,
      height: 42,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.inflate(3), const Radius.circular(6)),
      Paint()..color = const Color(0xFFC2976E),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      Paint()..color = const Color(0xFFFFF8F0),
    );
    // Tiny cute paw print inside the frame!
    final p = Paint()..color = const Color(0xFFEAA0B5);
    canvas.drawCircle(rect.center.translate(0, 4), 5.5, p);
    canvas.drawCircle(rect.center.translate(-6, -4), 2.5, p);
    canvas.drawCircle(rect.center.translate(-1.5, -7), 2.5, p);
    canvas.drawCircle(rect.center.translate(3, -6.5), 2.5, p);
    canvas.drawCircle(rect.center.translate(6.5, -3), 2.5, p);
  }

  void _drawCloud(Canvas canvas, Offset center, double scale) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.86);
    canvas.drawCircle(center, 11 * scale, p);
    canvas.drawCircle(center.translate(10 * scale, -4 * scale), 13 * scale, p);
    canvas.drawCircle(center.translate(22 * scale, 1 * scale), 10 * scale, p);
  }

  void _paintWallDecor(Canvas canvas, double w, double h, double floorY) {
    if (plantId == 'plant_lights') {
      final path = Path()
        ..moveTo(0, floorY * 0.14)
        ..quadraticBezierTo(w * 0.25, floorY * 0.26, w * 0.5, floorY * 0.12)
        ..quadraticBezierTo(w * 0.75, floorY * 0.26, w, floorY * 0.14);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF6E574B)
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
      for (var i = 1; i <= 9; i++) {
        final u = i / 10.0;
        final x = w * u;
        final y =
            floorY * (0.14 + 0.08 * sin(u * pi * 2).abs());
        final glow = 0.65 + 0.35 * sin(t * 2 * pi * 2 + i * 1.4);
        canvas.drawCircle(
          Offset(x, y + 4),
          10 * glow,
          Paint()..color = const Color(0xFFFFD86B).withValues(alpha: 0.28),
        );
        canvas.drawCircle(
          Offset(x, y + 4),
          4.6,
          Paint()..color = const Color(0xFFFFE590),
        );
      }
      return;
    }

    if (plantId == 'plant_arch') {
      final shelfRect = Rect.fromLTWH(w * 0.06, floorY * 0.32, 74, 9);
      canvas.drawRRect(
        RRect.fromRectAndRadius(shelfRect, const Radius.circular(4)),
        Paint()..color = const Color(0xFFC3966C),
      );
      // Little pastel books.
      canvas.drawRect(
        Rect.fromLTWH(w * 0.06 + 8, floorY * 0.32 - 22, 11, 22),
        Paint()..color = const Color(0xFFF4B1C6),
      );
      canvas.drawRect(
        Rect.fromLTWH(w * 0.06 + 21, floorY * 0.32 - 18, 10, 18),
        Paint()..color = const Color(0xFF6BC0EF),
      );
      // Trailing ivy leaves.
      for (var i = 0; i < 4; i++) {
        canvas.drawCircle(
          Offset(w * 0.06 + 52 + sin(i) * 4, floorY * 0.32 + 6 + i * 9),
          5.5,
          Paint()..color = const Color(0xFF63A86B),
        );
      }
      return;
    }

    if (plantId == 'plant_cactus') {
      final base = Offset(w * 0.85, floorY - 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base.translate(0, -14), width: 32, height: 28),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFFD67C5A),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base.translate(0, -42), width: 18, height: 34),
          const Radius.circular(9),
        ),
        Paint()..color = const Color(0xFF6AB068),
      );
      canvas.drawCircle(
        base.translate(0, -60),
        5.5,
        Paint()..color = const Color(0xFFF59BB4),
      );
      return;
    }

    if (plantId == 'plant_fireplace') {
      final base = Offset(w * 0.85, floorY);
      // Warm amber floor glow!
      final flicker = 0.85 + 0.15 * sin(t * 2 * pi * 5);
      canvas.drawCircle(
        base.translate(0, -18),
        68 * flicker,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFA854).withValues(alpha: 0.34),
              const Color(0xFFFFA854).withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(center: base.translate(0, -18), radius: 68 * flicker),
          ),
      );
      // Mantle body.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base.translate(0, -32), width: 66, height: 64),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFFC47D64),
      );
      // Mantelpiece top shelf.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base.translate(0, -66), width: 76, height: 10),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFFF3E4D4),
      );
      // Dark hearth opening.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base.translate(0, -22), width: 42, height: 38),
          const Radius.circular(18),
        ),
        Paint()..color = const Color(0xFF3A2926),
      );
      // Animated cozy flame!
      canvas.drawOval(
        Rect.fromCenter(
          center: base.translate(0, -15 - sin(t * 2 * pi * 4) * 2),
          width: 24 * flicker,
          height: 28 * flicker,
        ),
        Paint()..color = const Color(0xFFFF8C42),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: base.translate(0, -11),
          width: 13 * flicker,
          height: 16 * flicker,
        ),
        Paint()..color = const Color(0xFFFFE073),
      );
      return;
    }

    if (plantId == 'plant_monstera') {
      final base = Offset(w * 0.84, floorY - 2);
      canvas.drawOval(
        Rect.fromCenter(center: base.translate(0, 2), width: 48, height: 12),
        Paint()..color = Colors.black.withValues(alpha: 0.14),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base.translate(0, -18), width: 40, height: 36),
          const Radius.circular(10),
        ),
        Paint()..color = const Color(0xFFE7D6C5),
      );
      for (final angle in <double>[-0.7, -0.25, 0.25, 0.7]) {
        canvas.save();
        canvas.translate(base.dx, base.dy - 34);
        canvas.rotate(angle + sin(t * 2 * pi) * 0.03);
        canvas.drawOval(
          const Rect.fromLTWH(-12, -46, 24, 34),
          Paint()..color = const Color(0xFF4B9461),
        );
        canvas.restore();
      }
    }
  }

  void _paintRug(Canvas canvas, double w, double h, double floorY) {
    final center = Offset(w * 0.5, floorY + (h - floorY) * 0.44);
    final rugRect = Rect.fromCenter(
      center: center,
      width: min(w * 0.78, 300),
      height: min((h - floorY) * 0.52, 112),
    );
    final shadow = rugRect.shift(const Offset(0, 4));
    canvas.drawOval(
      shadow,
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );

    final mainColor = switch (rugId) {
      'rug_pink' => const Color(0xFFF4B6C9),
      'rug_meadow' => const Color(0xFF93CC86),
      'rug_cloud' => const Color(0xFFF7FAFF),
      'rug_patchwork' => const Color(0xFFE8A662),
      'rug_tartan' => const Color(0xFFC97A63),
      _ => const Color(0xFFF3E4D4),
    };
    canvas.drawOval(rugRect, Paint()..color = mainColor);
    if (rugId == 'rug_tartan') {
      canvas.save();
      canvas.clipPath(Path()..addOval(rugRect));
      final stripeA = Paint()
        ..color = const Color(0xFF6B3E2E).withValues(alpha: 0.24)
        ..strokeWidth = 9;
      final stripeB = Paint()
        ..color = const Color(0xFFFFEBC2).withValues(alpha: 0.34)
        ..strokeWidth = 4;
      for (double dx = -160; dx <= 160; dx += 36) {
        canvas.drawLine(
          Offset(center.dx + dx, rugRect.top),
          Offset(center.dx + dx, rugRect.bottom),
          stripeA,
        );
        canvas.drawLine(
          Offset(center.dx + dx + 14, rugRect.top),
          Offset(center.dx + dx + 14, rugRect.bottom),
          stripeB,
        );
      }
      for (double dy = -60; dy <= 60; dy += 28) {
        canvas.drawLine(
          Offset(rugRect.left, center.dy + dy),
          Offset(rugRect.right, center.dy + dy),
          stripeA,
        );
      }
      canvas.restore();
    }
    canvas.drawOval(
      rugRect.deflate(10),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    if (rugId == 'rug_meadow') {
      for (var i = 0; i < 6; i++) {
        final dx = (i - 2.5) * 34.0;
        final dy = (i.isEven ? -14.0 : 12.0);
        canvas.drawCircle(
          center.translate(dx, dy),
          4.5,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          center.translate(dx, dy),
          2.1,
          Paint()..color = const Color(0xFFF7D55E),
        );
      }
    } else if (rugId == 'rug_patchwork') {
      final colors = <Color>[
        const Color(0xFF6BC0EF),
        const Color(0xFFF4B1C6),
        const Color(0xFF87C572),
        const Color(0xFFEFDA7E),
      ];
      for (var i = 0; i < 4; i++) {
        canvas.drawCircle(
          center.translate((i - 1.5) * 44.0, (i.isEven ? -10 : 10)),
          14,
          Paint()..color = colors[i].withValues(alpha: 0.65),
        );
      }
    }
  }

  void _paintToy(Canvas canvas, double w, double h, double floorY) {
    if (activeToys.contains('toy_aquarium')) {
      final cabinet = Rect.fromLTWH(w * 0.04, floorY - 58, 82, 58);
      canvas.drawRRect(
        RRect.fromRectAndRadius(cabinet, const Radius.circular(8)),
        Paint()..color = const Color(0xFF9C7250),
      );
      final tank = Rect.fromLTWH(w * 0.04 + 4, floorY - 102, 74, 44);
      canvas.drawRRect(
        RRect.fromRectAndRadius(tank, const Radius.circular(8)),
        Paint()..color = const Color(0xFF5DC4E8).withValues(alpha: 0.85),
      );
      // Swimming fish 1 (orange).
      final f1x = tank.left + 16 + (0.5 + 0.5 * sin(t * 2 * pi)) * 42;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(f1x, tank.top + 18), width: 14, height: 8),
        Paint()..color = const Color(0xFFFF8C42),
      );
      // Swimming fish 2 (gold).
      final f2x = tank.left + 16 + (0.5 + 0.5 * cos(t * 2 * pi)) * 40;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(f2x, tank.top + 30), width: 11, height: 6.5),
        Paint()..color = const Color(0xFFFFD86B),
      );
      // Rising bubbles.
      for (var i = 0; i < 3; i++) {
        final by = tank.bottom - ((t * 44 + i * 16) % 38);
        canvas.drawCircle(
          Offset(tank.left + 14 + i * 22, by),
          2.2,
          Paint()..color = Colors.white.withValues(alpha: 0.72),
        );
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(tank, const Radius.circular(8)),
        Paint()
          ..color = const Color(0xFF3E6C84)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    if (activeToys.contains('toy_tower')) {
      final baseX = activeToys.contains('toy_aquarium') ? w * 0.75 : w * 0.14;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(baseX, floorY - 8), width: 58, height: 14),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFFCAA582),
      );
      // Sisal post.
      canvas.drawRect(
        Rect.fromCenter(center: Offset(baseX, floorY - 52), width: 15, height: 78),
        Paint()..color = const Color(0xFFE5C8A3),
      );
      // Cozy top perch.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(baseX, floorY - 92), width: 50, height: 15),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFFF3ECE4),
      );
    }

    if (activeToys.contains('toy_stars')) {
      for (var i = 0; i < 3; i++) {
        final x = w * (0.10 + i * 0.08);
        final swing = sin(t * 2 * pi + i) * 6;
        final len = 44.0 + (i % 2) * 24;
        canvas.drawLine(
          Offset(x, 0),
          Offset(x + swing, len),
          Paint()
            ..color = const Color(0xFFD6B98C)
            ..strokeWidth = 1.6,
        );
        canvas.drawCircle(
          Offset(x + swing, len + 6),
          9,
          Paint()..color = const Color(0xFFFFD86B),
        );
      }
    }

    if (activeToys.contains('toy_mouse')) {
      final mx = w * (0.50 + sin(t * 2 * pi) * 0.26);
      final my = floorY + 72 + cos(t * 2 * pi * 2) * 10;
      final dir = cos(t * 2 * pi) >= 0 ? 1.0 : -1.0;
      canvas.save();
      canvas.translate(mx, my);
      canvas.scale(dir, 1.0);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 6), width: 22, height: 6),
        Paint()..color = Colors.black.withValues(alpha: 0.14),
      );
      canvas.drawLine(
        const Offset(-10, 1),
        const Offset(-20, -3),
        Paint()
          ..color = const Color(0xFFE89EB2)
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 22, height: 13),
        Paint()..color = const Color(0xFFB3A9A4),
      );
      canvas.drawCircle(
        const Offset(6, -6),
        4,
        Paint()..color = const Color(0xFFD6B8BC),
      );
      canvas.drawCircle(
        const Offset(11, -1),
        2.1,
        Paint()..color = const Color(0xFFE87E9C),
      );
      canvas.restore();
    }

    if (activeToys.contains('toy_butterfly')) {
      // Gentle figure-eight fluttering butterfly!
      final bx = w * (0.50 + sin(t * 2 * pi) * 0.28);
      final by = floorY - 38 + sin(t * 2 * pi * 2) * 26;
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
        Rect.fromCenter(center: Offset.zero, width: 3.5, height: 10),
        Paint()..color = const Color(0xFF5A403A),
      );
      canvas.restore();
    }

    if (activeToys.contains('toy_yarn')) {
      // Interactive yarn ball!
      final yCenter = Offset(
        (w * 0.22 + yarnOffsetX).clamp(32.0, w - 32.0),
        floorY + 34,
      );
      canvas.drawOval(
        Rect.fromCenter(center: yCenter.translate(0, 14), width: 32, height: 10),
        Paint()..color = Colors.black.withValues(alpha: 0.14),
      );
      canvas.drawCircle(yCenter, 16, Paint()..color = const Color(0xFFE87E9C));
      canvas.drawArc(
        Rect.fromCircle(center: yCenter, radius: 13),
        0.3,
        2.1,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      canvas.drawArc(
        Rect.fromCircle(center: yCenter, radius: 9),
        -1.2,
        2.4,
        false,
        Paint()
          ..color = const Color(0xFFC24E72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  void _paintBed(Canvas canvas, double w, double h, double floorY) {
    final center = Offset(w * 0.77, floorY + 24);
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(0, 16), width: 92, height: 22),
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );

    if (bedId == 'bed_pillow') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: 88, height: 34),
          const Radius.circular(18),
        ),
        Paint()..color = const Color(0xFFC4A6E3),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center.translate(0, -3), width: 72, height: 20),
          const Radius.circular(12),
        ),
        Paint()..color = const Color(0xFFE5D4F7),
      );
    } else if (bedId == 'bed_basket') {
      canvas.drawOval(
        Rect.fromCenter(center: center.translate(0, 4), width: 92, height: 38),
        Paint()..color = const Color(0xFFC49263),
      );
      canvas.drawOval(
        Rect.fromCenter(center: center.translate(0, -2), width: 74, height: 24),
        Paint()..color = const Color(0xFFFDF3E8),
      );
    } else if (bedId == 'bed_tent') {
      final tent = Path()
        ..moveTo(center.dx, center.dy - 66)
        ..lineTo(center.dx - 46, center.dy + 16)
        ..lineTo(center.dx + 46, center.dy + 16)
        ..close();
      canvas.drawPath(tent, Paint()..color = const Color(0xFFEAD4BC));
      final opening = Path()
        ..moveTo(center.dx, center.dy - 36)
        ..lineTo(center.dx - 18, center.dy + 16)
        ..lineTo(center.dx + 18, center.dy + 16)
        ..close();
      canvas.drawPath(opening, Paint()..color = const Color(0xFF7D5F4E));
      // Tiny wooden poles sticking out top!
      canvas.drawLine(
        Offset(center.dx - 8, center.dy - 78),
        Offset(center.dx + 8, center.dy - 54),
        Paint()
          ..color = const Color(0xFFA87E5A)
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(center.dx + 8, center.dy - 78),
        Offset(center.dx - 8, center.dy - 54),
        Paint()
          ..color = const Color(0xFFA87E5A)
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
    } else if (bedId == 'bed_royal') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: 92, height: 38),
          const Radius.circular(19),
        ),
        Paint()..color = const Color(0xFFD45B84),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center.translate(0, -6), width: 74, height: 20),
          const Radius.circular(12),
        ),
        Paint()..color = const Color(0xFFF5B7CB),
      );
      canvas.drawCircle(
        center.translate(-44, 6),
        6,
        Paint()..color = const Color(0xFFFFD86B),
      );
    } else {
      // Classic cardboard box!
      canvas.drawRect(
        Rect.fromCenter(center: center, width: 80, height: 36),
        Paint()..color = const Color(0xFFD1A475),
      );
      canvas.drawRect(
        Rect.fromCenter(center: center.translate(0, -14), width: 86, height: 10),
        Paint()..color = const Color(0xFFE2BA8F),
      );
    }
  }

  void _paintBowl(Canvas canvas, double w, double h, double floorY) {
    final center = Offset(w * 0.34, floorY + 26);
    if (bowlId == 'bowl_fountain') {
      canvas.drawOval(
        Rect.fromCenter(center: center.translate(0, 6), width: 46, height: 18),
        Paint()..color = const Color(0xFF5DC4D1),
      );
      canvas.drawRect(
        Rect.fromCenter(center: center.translate(0, -8), width: 10, height: 22),
        Paint()..color = const Color(0xFF9BE6EC),
      );
      final splash = 4 + 4 * sin(t * 2 * pi * 3 + fountainBoost);
      canvas.drawCircle(
        center.translate(0, -18 - splash * 0.4),
        4.5,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
      return;
    }

    canvas.drawOval(
      Rect.fromCenter(center: center, width: 38, height: 18),
      Paint()
        ..color = switch (bowlId) {
          'bowl_fish' => const Color(0xFFF09854),
          'bowl_sakura' => const Color(0xFFF2A6BE),
          _ => const Color(0xFF7CB4D2),
        },
    );
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(0, -4), width: 30, height: 10),
      Paint()
        ..color = bowlId == 'bowl_sakura'
            ? const Color(0xFFFFFBF4)
            : const Color(0xFF8C5932),
    );
    if (bowlId == 'bowl_sakura') {
      canvas.drawOval(
        Rect.fromCenter(center: center.translate(0, -4), width: 32, height: 12),
        Paint()
          ..color = const Color(0xFFE3B954)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
    if (bowlId == 'bowl_fish') {
      canvas.drawOval(
        Rect.fromCenter(center: center.translate(42, 0), width: 36, height: 17),
        Paint()..color = const Color(0xFF76C7F5),
      );
      canvas.drawOval(
        Rect.fromCenter(center: center.translate(42, -4), width: 28, height: 9),
        Paint()..color = const Color(0xFFD5F1FF),
      );
    }
  }

  void _paintLightingOverlay(Canvas canvas, double w, double h, double floorY) {
    if (windowId == 'win_sunny' || windowId == 'win_sunset') {
      final rayPath = Path()
        ..moveTo(w * 0.31, floorY * 0.14)
        ..lineTo(w * 0.69, floorY * 0.14)
        ..lineTo(w * 0.88, floorY + 75)
        ..lineTo(w * 0.24, floorY + 75)
        ..close();
      canvas.drawPath(
        rayPath,
        Paint()
          ..color = (windowId == 'win_sunset'
                  ? const Color(0xFFFFB266)
                  : const Color(0xFFFFF4C2))
              .withValues(alpha: 0.14),
      );
    } else if (_isDarkWindow && nightLampOn) {
      canvas.drawCircle(
        Offset(w * 0.5, floorY * 0.5),
        w * 0.55,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFD873).withValues(alpha: 0.20),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: Offset(w * 0.5, floorY * 0.5), radius: w * 0.55)),
      );
    }
    if (sleepMode) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = const Color(0xFF1F1B33).withValues(alpha: 0.30),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CatRoomPainter old) =>
      old.t != t ||
      old.windowId != windowId ||
      old.rugId != rugId ||
      old.bedId != bedId ||
      old.activeToys != activeToys ||
      old.plantId != plantId ||
      old.bowlId != bowlId ||
      old.yarnOffsetX != yarnOffsetX ||
      old.nightLampOn != nightLampOn ||
      old.fountainBoost != fountainBoost ||
      old.sleepMode != sleepMode;
}
