import 'package:material_ui/material_ui.dart';

/// Paints a crisp, thick rounded white X mark matching the reference board.
class CrossMarkPainter extends CustomPainter {
  const CrossMarkPainter({
    this.color = Colors.white,
    this.strokeFactor = 0.22,
  });

  final Color color;
  final double strokeFactor;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final padding = side * 0.25;
    final paint = Paint()
      ..color = color
      ..strokeWidth = side * strokeFactor
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(padding, padding),
      Offset(size.width - padding, size.height - padding),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - padding, padding),
      Offset(padding, size.height - padding),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CrossMarkPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeFactor != strokeFactor;
  }
}
