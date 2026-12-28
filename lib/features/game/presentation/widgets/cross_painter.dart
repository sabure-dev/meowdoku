import 'package:material_ui/material_ui.dart';

/// Paints a crisp rounded X mark with stroke-by-stroke draw animation.
class CrossMarkPainter extends CustomPainter {
  const CrossMarkPainter({
    this.color = Colors.white,
    this.strokeFactor = 0.22,
    this.progress = 1.0,
  });

  final Color color;
  final double strokeFactor;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0.01) return;

    final side = size.shortestSide;
    final padding = side * 0.25;
    final paint = Paint()
      ..color = color
      ..strokeWidth = side * strokeFactor
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // First stroke: top-left -> bottom-right (progress 0.0..0.52).
    final t1 = (p / 0.52).clamp(0.0, 1.0);
    final start1 = Offset(padding, padding);
    final end1 = Offset(size.width - padding, size.height - padding);
    canvas.drawLine(start1, Offset.lerp(start1, end1, t1)!, paint);

    // Second stroke: top-right -> bottom-left (progress 0.48..1.0).
    if (p > 0.48) {
      final t2 = ((p - 0.48) / 0.52).clamp(0.0, 1.0);
      final start2 = Offset(size.width - padding, padding);
      final end2 = Offset(padding, size.height - padding);
      canvas.drawLine(start2, Offset.lerp(start2, end2, t2)!, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CrossMarkPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeFactor != strokeFactor ||
        oldDelegate.progress != progress;
  }
}

/// Self-animating X widget that sketches itself stroke by stroke on mount.
class AnimatedCrossMark extends StatelessWidget {
  const AnimatedCrossMark({
    super.key,
    this.color = Colors.white,
    this.duration = const Duration(milliseconds: 190),
  });

  final Color color;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return CustomPaint(
          painter: CrossMarkPainter(color: color, progress: progress),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}
