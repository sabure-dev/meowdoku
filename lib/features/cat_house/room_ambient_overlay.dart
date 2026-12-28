import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Lightweight animated overlays drawn on top of the hand-painted watercolor
/// room illustration (`room_day.jpg` / `room_night.jpg`): window weather
/// (snow, rain, sakura petals), fairy lights, fireplace glow, butterfly,
/// wind-up mouse, and the interactive yarn ball.
class RoomAmbientOverlayPainter extends CustomPainter {
  const RoomAmbientOverlayPainter({
    required this.t,
    required this.windowId,
    required this.plantId,
    required this.activeToys,
    required this.yarnOffsetX,
  });

  final double t;
  final String windowId;
  final String plantId;
  final Set<String> activeToys;
  final double yarnOffsetX;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final floorY = h * 0.62;

    // 1. Window weather clipped neatly to the watercolor window pane.
    final winRect = Rect.fromLTRB(w * 0.30, h * 0.08, w * 0.70, h * 0.41);
    if (windowId == 'win_snow' ||
        windowId == 'win_rain' ||
        windowId == 'win_sakura') {
      canvas.save();
      canvas.clipRect(winRect);
      if (windowId == 'win_snow') {
        for (var i = 0; i < 20; i++) {
          final fx = winRect.left +
              ((i * 29 + sin(t * 2 * pi + i) * 10) % winRect.width);
          final fy = winRect.top + ((t * winRect.height + i * 21) % winRect.height);
          canvas.drawCircle(
            Offset(fx, fy),
            (i % 3 == 0) ? 2.8 : 1.8,
            Paint()..color = Colors.white.withValues(alpha: 0.90),
          );
        }
      } else if (windowId == 'win_rain') {
        final drop = Paint()
          ..color = Colors.white.withValues(alpha: 0.58)
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 22; i++) {
          final rx = winRect.left + ((i * 19 - t * 40) % winRect.width);
          final ry =
              winRect.top + ((t * winRect.height * 2.2 + i * 17) % winRect.height);
          canvas.drawLine(Offset(rx, ry), Offset(rx - 4, ry + 11), drop);
        }
      } else if (windowId == 'win_sakura') {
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

    // 2. Warm twinkling fairy lights draped softly along the top wall.
    if (plantId == 'plant_lights') {
      final path = Path()
        ..moveTo(0, h * 0.06)
        ..quadraticBezierTo(w * 0.25, h * 0.14, w * 0.5, h * 0.04)
        ..quadraticBezierTo(w * 0.75, h * 0.14, w, h * 0.06);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF6B4E42).withValues(alpha: 0.65)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
      for (var i = 1; i <= 9; i++) {
        final u = i / 10.0;
        final x = w * u;
        final y = h * (0.06 + 0.05 * sin(u * pi * 2).abs());
        final glow = 0.7 + 0.3 * sin(t * 2 * pi * 2 + i * 1.4);
        canvas.drawCircle(
          Offset(x, y + 4),
          10 * glow,
          Paint()..color = const Color(0xFFFFD86B).withValues(alpha: 0.30),
        );
        canvas.drawCircle(
          Offset(x, y + 4),
          4.2,
          Paint()..color = const Color(0xFFFFEBA0),
        );
      }
    }

    // 3. Soft warm fireplace glow & flame when plant_fireplace is equipped.
    if (plantId == 'plant_fireplace') {
      final base = Offset(w * 0.85, floorY);
      final flicker = 0.86 + 0.14 * sin(t * 2 * pi * 5);
      canvas.drawCircle(
        base.translate(0, -14),
        64 * flicker,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFA854).withValues(alpha: 0.34),
              const Color(0xFFFFA854).withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: base.translate(0, -14),
              radius: 64 * flicker,
            ),
          ),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base.translate(0, -28), width: 62, height: 56),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFFC47D64),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base.translate(0, -58), width: 72, height: 9),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFFF3E4D4),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: base.translate(0, -19), width: 38, height: 34),
          const Radius.circular(16),
        ),
        Paint()..color = const Color(0xFF3A2926),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: base.translate(0, -13 - sin(t * 2 * pi * 4) * 2),
          width: 22 * flicker,
          height: 25 * flicker,
        ),
        Paint()..color = const Color(0xFFFF8C42),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: base.translate(0, -10),
          width: 12 * flicker,
          height: 15 * flicker,
        ),
        Paint()..color = const Color(0xFFFFE073),
      );
    }

    // 4. Live fluttering butterfly.
    if (activeToys.contains('toy_butterfly')) {
      final bx = w * (0.50 + sin(t * 2 * pi) * 0.28);
      final by = floorY - 34 + sin(t * 2 * pi * 2) * 22;
      final flap = 0.55 + 0.45 * sin(t * 2 * pi * 9).abs();
      canvas.save();
      canvas.translate(bx, by);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-6 * flap, -3),
          width: 12 * flap,
          height: 9,
        ),
        Paint()..color = const Color(0xFFB5A4EB).withValues(alpha: 0.92),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(6 * flap, -3),
          width: 12 * flap,
          height: 9,
        ),
        Paint()..color = const Color(0xFFF6B7C9).withValues(alpha: 0.92),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 3.2, height: 9.5),
        Paint()..color = const Color(0xFF5A403A),
      );
      canvas.restore();
    }

    // 5. Little wind-up mouse rolling across the rug.
    if (activeToys.contains('toy_mouse')) {
      final mx = w * (0.50 + sin(t * 2 * pi) * 0.24);
      final my = h * 0.80 + cos(t * 2 * pi * 2) * 9;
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
        const Offset(-19, -3),
        Paint()
          ..color = const Color(0xFFE89EB2)
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 21, height: 12.5),
        Paint()..color = const Color(0xFFB3A9A4),
      );
      canvas.drawCircle(
        const Offset(6, -5.5),
        3.8,
        Paint()..color = const Color(0xFFD6B8BC),
      );
      canvas.drawCircle(
        const Offset(10.5, -1),
        2.0,
        Paint()..color = const Color(0xFFE87E9C),
      );
      canvas.restore();
    }

    // 6. Interactive yarn ball with rolling physics!
    if (activeToys.contains('toy_yarn')) {
      final yCenter = Offset(
        (w * 0.22 + yarnOffsetX).clamp(28.0, w - 28.0),
        h * 0.72,
      );
      canvas.drawOval(
        Rect.fromCenter(center: yCenter.translate(0, 13), width: 28, height: 9),
        Paint()..color = const Color(0xFF4E362C).withValues(alpha: 0.18),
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
    }
  }

  @override
  bool shouldRepaint(covariant RoomAmbientOverlayPainter old) =>
      old.t != t ||
      old.windowId != windowId ||
      old.plantId != plantId ||
      old.activeToys != activeToys ||
      old.yarnOffsetX != yarnOffsetX;
}
