import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';

/// Lightweight pure-Flutter confetti burst played on level victory.
class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({super.key});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final rng = Random(42);
    _particles = List<_Particle>.generate(38, (i) {
      final angle = -pi * 0.9 + rng.nextDouble() * pi * 0.8;
      final speed = 140.0 + rng.nextDouble() * 240.0;
      return _Particle(
        originX: 0.2 + rng.nextDouble() * 0.6,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed - 60,
        size: 6 + rng.nextDouble() * 6,
        color: AppColors.regionColor(i % 9),
        spin: (rng.nextDouble() - 0.5) * 10,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _ConfettiPainter(
              progress: _controller.value,
              particles: _particles,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.originX,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.spin,
  });

  final double originX;
  final double vx;
  final double vy;
  final double size;
  final Color color;
  final double spin;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({
    required this.progress,
    required this.particles,
  });

  final double progress;
  final List<_Particle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * 1.4;
    final fade = (1 - progress).clamp(0.0, 1.0);
    final paint = Paint();

    for (final p in particles) {
      final x = size.width * p.originX + p.vx * t;
      final y = size.height * 0.35 + p.vy * t + 280 * t * t;
      paint.color = p.color.withValues(alpha: fade);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.65),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
