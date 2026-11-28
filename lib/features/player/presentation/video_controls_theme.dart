import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// Applies Streamore's accent to media_kit's mobile controls.
///
/// media_kit defaults the played part of the seek bar and its thumb to pure
/// red. Wrapping the mobile controls in this theme keeps them in the same
/// deep blue as the rest of the app, including native fullscreen.
Widget mobileVideoControlsTheme(Widget child) {
  final theme = kDefaultMaterialVideoControlsThemeData.copyWith(
    seekBarPositionColor: AppColors.accent,
    seekBarThumbColor: AppColors.accent,
  );
  final fullscreen = kDefaultMaterialVideoControlsThemeDataFullscreen.copyWith(
    seekBarPositionColor: AppColors.accent,
    seekBarThumbColor: AppColors.accent,
  );
  return MaterialVideoControlsTheme(
    normal: theme,
    fullscreen: fullscreen,
    child: child,
  );
}
