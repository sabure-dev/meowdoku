import 'package:material_ui/material_ui.dart';

/// Handcrafted soft-clay / paper-press tactile button with a solid darker
/// bottom lip that smoothly depresses when tapped (no generic Material shadow!).
class ClayButton extends StatefulWidget {
  const ClayButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.background,
    this.lipColor,
    this.borderColor,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.lipHeight = 3.5,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color background;
  final Color? lipColor;
  final Color? borderColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double lipHeight;

  @override
  State<ClayButton> createState() => _ClayButtonState();
}

class _ClayButtonState extends State<ClayButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final lip = widget.lipColor ??
        Color.lerp(widget.background, const Color(0xFF4A2E22), 0.22)!;
    final border = widget.borderColor ??
        Color.lerp(widget.background, const Color(0xFF4A2E22), 0.12)!;
    final shift = _down ? widget.lipHeight - 0.5 : 0.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              widget.onTap?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 70),
        padding: EdgeInsets.only(top: shift, bottom: widget.lipHeight - shift),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 70),
          padding: widget.padding,
          decoration: BoxDecoration(
            color: enabled
                ? widget.background
                : widget.background.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(color: border, width: 1.4),
            boxShadow: _down
                ? const <BoxShadow>[]
                : <BoxShadow>[
                    BoxShadow(
                      color: lip,
                      offset: Offset(0, widget.lipHeight),
                      blurRadius: 0,
                    ),
                  ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
