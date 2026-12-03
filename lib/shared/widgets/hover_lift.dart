import 'package:material_ui/material_ui.dart';

/// Lifts [child] slightly and adds a soft shadow while a mouse is over it.
///
/// Touch never hovers, so phones are unaffected.
class HoverLift extends StatefulWidget {
  /// Creates the wrapper. [borderRadius] should match the child's corners.
  const new({required this.child, required this.borderRadius, super.key});

  /// Content to lift.
  final Widget child;

  /// Corner radius of the shadow, matching the child.
  final double borderRadius;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.04 : 1,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: _hovered
                ? const [
                    BoxShadow(
                      color: Color(0x99000000),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
