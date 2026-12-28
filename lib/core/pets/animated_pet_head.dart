import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'pet_media_widgets.dart';
import 'pet_skin.dart';

/// Brings any [PetSkin] (SVG or custom photo) to life with cozy staggered
/// breathing, playful head tilt, occasional happy hop, and a joyful wiggle +
/// floating heart when poked.
class AnimatedPetHead extends StatefulWidget {
  const AnimatedPetHead({
    super.key,
    required this.skin,
    this.size,
    this.seed = 0,
    this.enablePoke = false,
    this.ambientIdle = true,
  });

  final PetSkin skin;
  final double? size;

  /// Stagger seed so multiple pets on a board animate out of phase.
  final int seed;

  /// When true, tapping the pet triggers a happy hop and floating heart.
  final bool enablePoke;

  /// Enables gentle continuous idle animations (breathing, tilt, hop).
  final bool ambientIdle;

  @override
  State<AnimatedPetHead> createState() => _AnimatedPetHeadState();
}

class _AnimatedPetHeadState extends State<AnimatedPetHead>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _pokeController;
  late final double _phase;
  late final int _personality; // 0 = breath+tilt, 1 = bouncy, 2 = cozy sway

  @override
  void initState() {
    super.initState();
    final rng = Random(widget.seed * 7919 + 13);
    _phase = rng.nextDouble() * pi * 2;
    _personality = widget.seed.abs() % 3;

    _idleController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 2600 + (_personality * 450)),
    );
    _pokeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.ambientIdle && !disable) {
      if (!_idleController.isAnimating) {
        _idleController.repeat();
      }
    } else {
      _idleController.stop();
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    _pokeController.dispose();
    super.dispose();
  }

  void _triggerPoke() {
    _pokeController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    Widget body = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_idleController, _pokeController]),
      builder: (context, child) {
        final t = _idleController.value * pi * 2 + _phase;

        // Gentle staggered idle personality.
        final double breath = sin(t) * 0.032;
        final double scaleX = 1.0 - breath * 0.7;
        final double scaleY = 1.0 + breath;

        double tilt = 0.0;
        double hopY = 0.0;

        if (_personality == 0) {
          // Soft curious head tilt.
          tilt = sin(t * 0.5 + 0.6) * 0.065;
        } else if (_personality == 1) {
          // Occasional tiny happy purr-hop.
          final wave = max(0.0, sin(t));
          hopY = -wave * wave * 2.4;
          tilt = sin(t * 0.5) * 0.035;
        } else {
          // Cozy side-to-side sway.
          tilt = sin(t) * 0.055;
          hopY = -sin(t * 2).abs() * 1.1;
        }

        // Interactive joyful wiggle + jump when poked.
        final p = _pokeController.value;
        double pokeScaleX = 1.0;
        double pokeScaleY = 1.0;
        double pokeTilt = 0.0;
        double pokeY = 0.0;
        if (p > 0 && p < 1) {
          final jump = sin(p * pi);
          pokeY = -jump * 10.0;
          pokeScaleY = 1.0 + jump * 0.14;
          pokeScaleX = 1.0 - jump * 0.09;
          pokeTilt = sin(p * pi * 4) * (1 - p) * 0.18;
        }

        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: <Widget>[
            Transform.translate(
              offset: Offset(0, hopY + pokeY),
              child: Transform.rotate(
                angle: tilt + pokeTilt,
                child: Transform.scale(
                  scaleX: scaleX * pokeScaleX,
                  scaleY: scaleY * pokeScaleY,
                  child: child,
                ),
              ),
            ),
            if (p > 0 && p < 1)
              Positioned(
                top: -6 - p * 22,
                child: Opacity(
                  opacity: (1 - p).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 0.7 + sin(p * pi) * 0.5,
                    child: const Icon(
                      Icons.favorite_rounded,
                      size: 16,
                      color: Color(0xFFF06A82),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      child: PetHeadWidget(skin: widget.skin, size: widget.size),
    );

    if (widget.enablePoke) {
      body = GestureDetector(
        onTap: _triggerPoke,
        behavior: HitTestBehavior.translucent,
        child: body,
      );
    }

    return body;
  }
}
