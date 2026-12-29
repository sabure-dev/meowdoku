import 'package:material_ui/material_ui.dart';

/// Pixel-verified per-pose anchor `(cx, cy, widthFrac, aspect)` matching every
/// hand-drawn watercolor cat sprite frame (including `sleep`, where `acc_bow`
/// is intentionally hidden because it sits tucked behind the curled paws!).
({double cx, double cy, double widthFrac, double aspect})?
catAccessoryPlacement(String pose, String accId) {
  if (pose == 'sleep' && accId == 'acc_bow') return null;

  final (double w, double asp) = switch (accId) {
    'acc_crown' => (0.21, 180 / 133),
    'acc_daisy' => (0.18, 179 / 180),
    'acc_bow' => (0.19, 180 / 104),
    _ => (0.0, 1.0),
  };
  if (w == 0) return null;

  final Offset pt = switch ((pose, accId)) {
    ('sleep', 'acc_crown') => const Offset(0.325, 0.465),
    ('sleep', 'acc_daisy') => const Offset(0.38, 0.49),
    ('sit', 'acc_crown') => const Offset(0.56, 0.23),
    ('sit', 'acc_daisy') => const Offset(0.63, 0.27),
    ('sit', 'acc_bow') => const Offset(0.59, 0.56),
    ('walk_a', 'acc_crown') => const Offset(0.70, 0.35),
    ('walk_a', 'acc_daisy') => const Offset(0.64, 0.37),
    ('walk_a', 'acc_bow') => const Offset(0.74, 0.64),
    ('walk_b', 'acc_crown') => const Offset(0.68, 0.32),
    ('walk_b', 'acc_daisy') => const Offset(0.61, 0.35),
    ('walk_b', 'acc_bow') => const Offset(0.70, 0.61),
    ('strut', 'acc_crown') => const Offset(0.71, 0.30),
    ('strut', 'acc_daisy') => const Offset(0.64, 0.33),
    ('strut', 'acc_bow') => const Offset(0.72, 0.60),
    ('stroll', 'acc_crown') => const Offset(0.72, 0.44),
    ('stroll', 'acc_daisy') => const Offset(0.64, 0.47),
    ('stroll', 'acc_bow') => const Offset(0.73, 0.72),
    ('hop', 'acc_crown') => const Offset(0.72, 0.23),
    ('hop', 'acc_daisy') => const Offset(0.63, 0.26),
    ('hop', 'acc_bow') => const Offset(0.72, 0.52),
    ('crouch', 'acc_crown') => const Offset(0.68, 0.56),
    ('crouch', 'acc_daisy') => const Offset(0.60, 0.59),
    ('crouch', 'acc_bow') => const Offset(0.68, 0.81),
    _ => const Offset(0.56, 0.23),
  };
  return (cx: pt.dx, cy: pt.dy, widthFrac: w, aspect: asp);
}

/// Composes a square cat sprite [asset] with its pose-matched accessory overlay
/// inside a single `boxSize × boxSize` stack (safe for flips, rotations & tints).
Widget buildCatWithAccessory({
  required String asset,
  required String pose,
  required String accessoryId,
  required double boxSize,
}) {
  final visual = Image.asset(
    asset,
    width: boxSize,
    height: boxSize,
    fit: BoxFit.contain,
    gaplessPlayback: true,
  );
  if (accessoryId == 'acc_none') return visual;
  final placement = catAccessoryPlacement(pose, accessoryId);
  if (placement == null) return visual;
  final accW = boxSize * placement.widthFrac;
  final accH = accW / placement.aspect;
  return SizedBox(
    width: boxSize,
    height: boxSize,
    child: Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        visual,
        Positioned(
          left: boxSize * placement.cx - accW / 2,
          top: boxSize * placement.cy - accH / 2,
          width: accW,
          height: accH,
          child: IgnorePointer(
            child: Image.asset(
              'assets/icons/$accessoryId.png',
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          ),
        ),
      ],
    ),
  );
}
