import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Tiny playful sparkle/confetti ring bursting around a newly placed pet cell.
class CellBurstOverlay extends StatelessWidget {
  const CellBurstOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          return CustomPaint(
            painter: _CellBurstPainter(progress: t),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _CellBurstPainter extends CustomPainter {
  const _CellBurstPainter({required this.progress});

  final double progress;

  static const List<Color> _colors = <Color>[
    Color(0xFFFFD54F),
    Color(0xFFFFFFFF),
    Color(0xFFF48FB1),
    Color(0xFF81C784),
    Color(0xFF64B5F6),
    Color(0xFFFFB74D),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1.0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.shortestSide * 0.92;
    final radius = maxRadius * progress;
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final paint = Paint();

    // Expanding soft sparkle ring.
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * alpha
      ..color = Colors.white.withValues(alpha: alpha * 0.85);
    canvas.drawCircle(center, radius * 0.72, paint);

    // 8 outward confetti dots.
    paint.style = PaintingStyle.fill;
    for (var i = 0; i < 8; i++) {
      final angle = (i * pi / 4) + (progress * 0.25);
      final pos = Offset(
        center.dx + cos(angle) * radius,
        center.dy + sin(angle) * radius,
      );
      paint.color = _colors[i % _colors.length].withValues(alpha: alpha);
      canvas.drawCircle(pos, (3.2 - progress * 1.4).clamp(1.0, 4.0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CellBurstPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
