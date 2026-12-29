import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'cat_accessory_placement.dart';

/// Living, tappable watercolor room cat used across **Садик**, **Чердак** and
/// **Кухня**: breathes softly at idle, hops with a gentle squash-stretch on tap,
/// pops a floating reaction bubble (`♥`, `Мрр…`, `zZz`, `✨`), and keeps its
/// personal equipped accessory and smooth night tint!
class AliveRoomCat extends StatefulWidget {
  const AliveRoomCat({
    super.key,
    required this.asset,
    required this.pose,
    required this.accessoryId,
    required this.boxSize,
    required this.ambient,
    required this.tintFilter,
    this.flipX = false,
    this.phaseOffset = 0.0,
    this.bubbles = const <String>['♥', 'Мрр…', 'Мяу!', '✨'],
    this.onTap,
  });

  final String asset;
  final String pose;
  final String accessoryId;
  final double boxSize;
  final Animation<double> ambient;
  final ColorFilter tintFilter;
  final bool flipX;
  final double phaseOffset;
  final List<String> bubbles;
  final VoidCallback? onTap;

  @override
  State<AliveRoomCat> createState() => _AliveRoomCatState();
}

class _AliveRoomCatState extends State<AliveRoomCat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  String? _bubble;
  Timer? _bubbleTimer;
  int _tapIdx = 0;

  @override
  void dispose() {
    _bubbleTimer?.cancel();
    _hop.dispose();
    super.dispose();
  }

  void _handleTap() {
    _hop.forward(from: 0);
    _bubbleTimer?.cancel();
    setState(() {
      _bubble = widget.bubbles[_tapIdx % widget.bubbles.length];
      _tapIdx++;
    });
    _bubbleTimer = Timer(const Duration(milliseconds: 1650), () {
      if (mounted) setState(() => _bubble = null);
    });
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.translucent,
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[widget.ambient, _hop]),
        builder: (_, _) {
          final breath =
              1.0 +
              sin(widget.ambient.value * 2 * pi * 1.3 + widget.phaseOffset) *
                  0.022;
          final hv = _hop.value;
          final jumpY = -sin(hv * pi) * (widget.pose == 'sleep' ? 5.0 : 11.0);
          final squash = sin(hv * pi) * 0.06;

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: <Widget>[
              Transform.translate(
                offset: Offset(0, jumpY),
                child: ColorFiltered(
                  colorFilter: widget.tintFilter,
                  child: Transform.flip(
                    flipX: widget.flipX,
                    child: Transform.scale(
                      alignment: Alignment.bottomCenter,
                      scaleX: 1.0 - squash * 0.45,
                      scaleY: breath + squash,
                      child: buildCatWithAccessory(
                        asset: widget.asset,
                        pose: widget.pose,
                        accessoryId: widget.accessoryId,
                        boxSize: widget.boxSize,
                      ),
                    ),
                  ),
                ),
              ),
              if (_bubble != null)
                Positioned(
                  top: -12 + jumpY * 0.5,
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey<int>(_tapIdx),
                      tween: Tween<double>(begin: 0.4, end: 1.0),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.elasticOut,
                      builder: (_, s, child) =>
                          Transform.scale(scale: s, child: child),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          _bubble!,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFD85B7B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
