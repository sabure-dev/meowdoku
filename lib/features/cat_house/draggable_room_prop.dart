import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Shared draggable, horizontally flippable (`⇄`), soft-shadowed watercolor prop
/// widget used across **Чердак** and **Кухня** (synced via `furnitureLayout`
/// and `furnitureFlips` in Supabase `room_snapshot`!).
class DraggableRoomProp extends StatelessWidget {
  const DraggableRoomProp({
    super.key,
    required this.imgRect,
    required this.layoutKey,
    required this.asset,
    required this.pos,
    required this.widthN,
    required this.aspect,
    required this.flipped,
    required this.designMode,
    required this.tintFilter,
    required this.onDragDelta,
    required this.onDragEnd,
    required this.onFlip,
    this.onTap,
    this.minY = 0.42,
    this.maxY = 0.96,
    this.showShadow = true,
    this.glowColor,
  });

  final Rect imgRect;
  final String layoutKey;
  final String asset;
  final Offset pos;
  final double widthN;
  final double aspect;
  final bool flipped;
  final bool designMode;
  final ColorFilter tintFilter;
  final ValueChanged<Offset> onDragDelta;
  final VoidCallback onDragEnd;
  final VoidCallback onFlip;
  final VoidCallback? onTap;
  final double minY;
  final double maxY;
  final bool showShadow;
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    final fw = imgRect.width * widthN;
    final fh = fw / aspect;
    final left = imgRect.left + imgRect.width * pos.dx;
    final top = imgRect.top + imgRect.height * pos.dy - fh;

    final img = Transform.flip(
      flipX: flipped,
      child: ColorFiltered(
        colorFilter: tintFilter,
        child: Image.asset(
          asset,
          width: fw,
          height: fh,
          fit: BoxFit.contain,
          gaplessPlayback: true,
        ),
      ),
    );

    final body = Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: <Widget>[
        if (glowColor != null)
          Positioned(
            bottom: fh * 0.14,
            child: IgnorePointer(
              child: Container(
                width: fw * 1.45,
                height: fw * 1.45,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      glowColor!.withValues(alpha: 0.42),
                      glowColor!.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (showShadow)
          Positioned(
            bottom: -3,
            child: IgnorePointer(
              child: Container(
                width: fw * 0.82,
                height: max(7.0, fw * 0.13),
                decoration: BoxDecoration(
                  color: const Color(0xFF4E362C).withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        if (designMode)
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFB703), width: 2),
              color: const Color(0xFFFFF4C2).withValues(alpha: 0.22),
            ),
            child: img,
          )
        else
          img,
        if (designMode)
          const Positioned(
            right: -6,
            top: -6,
            child: CircleAvatar(
              radius: 10,
              backgroundColor: Color(0xFFFFB703),
              child: Icon(Icons.flip_rounded, size: 12, color: Colors.white),
            ),
          ),
      ],
    );

    return Positioned(
      left: left,
      top: top,
      width: fw,
      height: fh,
      child: designMode
          ? GestureDetector(
              onTap: onFlip,
              onPanUpdate: (d) {
                final nx = (pos.dx + d.delta.dx / imgRect.width)
                    .clamp(0.0, 1.0 - widthN);
                final ny = (pos.dy + d.delta.dy / imgRect.height)
                    .clamp(minY, maxY);
                onDragDelta(Offset(nx, ny));
              },
              onPanEnd: (_) => onDragEnd(),
              child: body,
            )
          : (onTap != null
                ? GestureDetector(onTap: onTap, child: body)
                : IgnorePointer(child: body)),
    );
  }
}
