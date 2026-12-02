import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// Vertical bar with an icon on top, shown while a volume or brightness
/// gesture is in progress.
///
/// It fills the whole video area so it can sit on either side of it.
class GestureIndicator extends StatelessWidget {
  /// Creates an indicator for [value] (0 to 1) on the [alignment] side.
  const new({
    required this.icon,
    required this.value,
    required this.alignment,
    super.key,
  });

  /// Icon drawn above the bar.
  final IconData icon;

  /// Current level, from 0 to 1.
  final double value;

  /// Side of the screen where the bar is drawn.
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    const shadow = [Shadow(blurRadius: 6, color: Colors.black87)];
    return SizedBox.expand(
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 28, shadows: shadow),
              const SizedBox(height: 10),
              Container(
                width: 8,
                height: 150,
                alignment: Alignment.bottomCenter,
                decoration: BoxDecoration(
                  color: Colors.white38,
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: const [
                    BoxShadow(blurRadius: 8, color: Colors.black54),
                  ],
                ),
                child: FractionallySizedBox(
                  heightFactor: value,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const SizedBox(width: 8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Indicator for the volume gesture, on the right side.
Widget volumeGestureIndicator(BuildContext? _, double value) =>
    GestureIndicator(
      icon: value == 0
          ? Icons.volume_off
          : value < 0.5
          ? Icons.volume_down
          : Icons.volume_up,
      value: value,
      alignment: Alignment.centerRight,
    );

/// Indicator for the brightness gesture, on the left side.
Widget brightnessGestureIndicator(BuildContext? _, double value) =>
    GestureIndicator(
      icon: Icons.brightness_6,
      value: value,
      alignment: Alignment.centerLeft,
    );
