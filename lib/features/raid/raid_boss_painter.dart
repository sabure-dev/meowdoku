import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Expressive cozy hand-drawn style painters for the 3 funny household bosses:
/// **Жужжик** (vacuum), **Пухляш** (yarn golem), and **Картоныч** (box king).
class RaidBossPainter extends CustomPainter {
  const RaidBossPainter({
    required this.bossId,
    required this.t,
    required this.defeated,
    required this.hitFlash,
  });

  final String bossId;
  final double t;
  final bool defeated;
  final double hitFlash;

  static const Color _ink = Color(0xFF5A4035);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // Ground oval shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.89),
        width: w * 0.62,
        height: h * 0.12,
      ),
      Paint()..color = const Color(0xFF4E362C).withValues(alpha: 0.18),
    );

    final bob = defeated ? 0.0 : sin(t * 2 * pi) * 3.5;
    canvas.save();
    canvas.translate(0, bob);

    switch (bossId) {
      case 'vacuum':
        _paintVacuum(canvas, w, h);
      case 'yarn_golem':
        _paintYarnGolem(canvas, w, h);
      default:
        _paintBoxKing(canvas, w, h);
    }

    if (hitFlash > 0.01) {
      canvas.drawCircle(
        Offset(cx, cy),
        w * 0.38,
        Paint()..color = Colors.white.withValues(alpha: hitFlash * 0.55),
      );
    }
    canvas.restore();
  }

  void _paintVacuum(Canvas canvas, double w, double h) {
    final cx = w * 0.50;
    final outline = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Cute wavy hose sticking out to the right.
    final hose = Path()
      ..moveTo(cx + w * 0.24, h * 0.56)
      ..cubicTo(w * 0.90, h * 0.56, w * 0.94, h * 0.26, w * 0.78, h * 0.22);
    canvas.drawPath(
      hose,
      Paint()
        ..color = const Color(0xFF7B90A6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      hose,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Nozzle tip with tiny puff of dust.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.76, h * 0.22), width: 16, height: 12),
      Paint()..color = const Color(0xFFFFA585),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.76, h * 0.22), width: 16, height: 12),
      outline,
    );

    // Wheels.
    for (final dx in <double>[-0.24, 0.24]) {
      final wc = Offset(cx + w * dx, h * 0.76);
      canvas.drawCircle(wc, 10, Paint()..color = const Color(0xFF6B6570));
      canvas.drawCircle(wc, 10, outline);
      canvas.drawCircle(wc, 3.5, Paint()..color = const Color(0xFFD8DEE8));
    }

    // Main vacuum body dome.
    final body = Rect.fromCenter(
      center: Offset(cx, h * 0.56),
      width: w * 0.62,
      height: h * 0.48,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(28)),
      Paint()..color = const Color(0xFF8FB8DE),
    );
    // Coral top cap stripe.
    final cap = Rect.fromCenter(
      center: Offset(cx, h * 0.43),
      width: w * 0.42,
      height: h * 0.16,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(cap, const Radius.circular(14)),
      Paint()..color = const Color(0xFFFFA184),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(cap, const Radius.circular(14)),
      outline,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(28)),
      outline,
    );

    // Funny angry eyes or dizzy spirals.
    _drawEyesAndMouth(canvas, cx, h * 0.59, outline, mouthY: h * 0.69);

    // Power button cheek dots.
    canvas.drawCircle(
      Offset(cx - w * 0.18, h * 0.66),
      4.5,
      Paint()..color = const Color(0xFFFFB5B5).withValues(alpha: 0.75),
    );
    canvas.drawCircle(
      Offset(cx + w * 0.18, h * 0.66),
      4.5,
      Paint()..color = const Color(0xFFFFB5B5).withValues(alpha: 0.75),
    );
  }

  void _paintYarnGolem(Canvas canvas, double w, double h) {
    final cx = w * 0.50;
    final cy = h * 0.52;
    final r = w * 0.31;
    final outline = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Two knitting needles stuck like funny viking horns!
    for (final side in <double>[-1, 1]) {
      final p0 = Offset(cx + side * r * 0.3, cy - r * 0.45);
      final p1 = Offset(cx + side * r * 1.12, h * 0.12);
      canvas.drawLine(
        p0,
        p1,
        Paint()
          ..color = const Color(0xFFD9AE7E)
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        p0,
        p1,
        Paint()
          ..color = _ink
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(p1, 5.5, Paint()..color = const Color(0xFFFFE082));
      canvas.drawCircle(p1, 5.5, outline);
    }

    // Dangling yarn arms.
    final armWave = sin(t * 2 * pi) * 4;
    for (final side in <double>[-1, 1]) {
      final arm = Path()
        ..moveTo(cx + side * r * 0.85, cy + 4)
        ..quadraticBezierTo(
          cx + side * r * 1.25,
          cy + 14 + armWave * side,
          cx + side * r * 1.12,
          cy + 28,
        );
      canvas.drawPath(
        arm,
        Paint()
          ..color = const Color(0xFFF39BB5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(arm, outline);
    }

    // Giant pastel yarn ball body.
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()..color = const Color(0xFFF6AEC3),
    );
    // Swirled yarn texture lines clipped inside ball.
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );
    final strand = Paint()
      ..color = const Color(0xFFE07A9B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (var i = -2; i <= 2; i++) {
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset(cx + i * 7, cy - 10),
          radius: r * 0.95,
        ),
        0.2,
        2.5,
        false,
        strand,
      );
    }
    canvas.restore();
    canvas.drawCircle(Offset(cx, cy), r, outline);

    _drawEyesAndMouth(canvas, cx, cy - 2, outline, mouthY: cy + 14);
  }

  void _paintBoxKing(Canvas canvas, double w, double h) {
    final cx = w * 0.50;
    final outline = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Tiny crooked paper crown taped on top!
    final crown = Path()
      ..moveTo(cx - 18, h * 0.28)
      ..lineTo(cx - 22, h * 0.11)
      ..lineTo(cx - 8, h * 0.20)
      ..lineTo(cx, h * 0.08)
      ..lineTo(cx + 8, h * 0.20)
      ..lineTo(cx + 22, h * 0.11)
      ..lineTo(cx + 18, h * 0.28)
      ..close();
    canvas.drawPath(crown, Paint()..color = const Color(0xFFFFD86B));
    canvas.drawPath(crown, outline);

    // Lower wider box.
    final baseRect = Rect.fromCenter(
      center: Offset(cx, h * 0.68),
      width: w * 0.64,
      height: h * 0.34,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(baseRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFFDAB183),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(baseRect, const Radius.circular(8)),
      outline,
    );

    // Upper head box.
    final headRect = Rect.fromCenter(
      center: Offset(cx, h * 0.43),
      width: w * 0.48,
      height: h * 0.30,
    );
    // Open side flaps like cute cardboard ears.
    for (final side in <double>[-1, 1]) {
      final flap = Path()
        ..moveTo(cx + side * w * 0.24, h * 0.30)
        ..lineTo(cx + side * w * 0.34, h * 0.36)
        ..lineTo(cx + side * w * 0.24, h * 0.40)
        ..close();
      canvas.drawPath(flap, Paint()..color = const Color(0xFFC89A6A));
      canvas.drawPath(flap, outline);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(headRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFFE7C299),
    );
    // Tape strip on belly.
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, h * 0.60),
        width: w * 0.16,
        height: h * 0.11,
      ),
      Paint()..color = const Color(0xFFF3E2BA),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(headRect, const Radius.circular(8)),
      outline,
    );

    _drawEyesAndMouth(canvas, cx, h * 0.42, outline, mouthY: h * 0.51);

    // Funny mustache!
    final stache = Path()
      ..moveTo(cx - 12, h * 0.49)
      ..quadraticBezierTo(cx - 5, h * 0.46, cx, h * 0.49)
      ..quadraticBezierTo(cx + 5, h * 0.46, cx + 12, h * 0.49);
    canvas.drawPath(stache, outline);
  }

  void _drawEyesAndMouth(
    Canvas canvas,
    double cx,
    double eyeY,
    Paint outline, {
    required double mouthY,
  }) {
    if (defeated) {
      // Silly X X dizzy eyes + wavy mouth!
      for (final dx in <double>[-13, 13]) {
        canvas.drawLine(
          Offset(cx + dx - 4, eyeY - 4),
          Offset(cx + dx + 4, eyeY + 4),
          outline,
        );
        canvas.drawLine(
          Offset(cx + dx + 4, eyeY - 4),
          Offset(cx + dx - 4, eyeY + 4),
          outline,
        );
      }
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, mouthY), width: 10, height: 8),
        outline,
      );
      return;
    }

    // Bright cartoon eyes with grumpy eyebrows!
    for (final side in <double>[-1, 1]) {
      final ex = cx + side * 13;
      canvas.drawCircle(Offset(ex, eyeY), 6.2, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(ex, eyeY), 6.2, outline);
      canvas.drawCircle(
        Offset(ex - side * 1.2, eyeY + 0.5),
        2.8,
        Paint()..color = _ink,
      );
      canvas.drawLine(
        Offset(ex - side * 7, eyeY - 9),
        Offset(ex + side * 6, eyeY - 5),
        outline,
      );
    }

    // Cheeky grin / triangle mouth.
    final mouth = Path()
      ..moveTo(cx - 9, mouthY)
      ..quadraticBezierTo(cx, mouthY + 8, cx + 9, mouthY);
    canvas.drawPath(mouth, outline);
  }

  @override
  bool shouldRepaint(covariant RaidBossPainter old) =>
      old.t != t ||
      old.bossId != bossId ||
      old.defeated != defeated ||
      old.hitFlash != hitFlash;
}
