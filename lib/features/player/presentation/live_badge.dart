import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// "EN DIRECTO" mark for the live TV controls.
///
/// Live streams have no timeline, so this replaces the seek bar and the
/// elapsed time that make sense only for movies and episodes.
class LiveBadge extends StatelessWidget {
  /// Creates the badge.
  const new({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 8),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          key: Key('live-badge-dot'),
          decoration: BoxDecoration(
            color: AppColors.live,
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(dimension: 8),
        ),
        SizedBox(width: 8),
        Text(
          'EN DIRECTO',
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ],
    ),
  );
}
