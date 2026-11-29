import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// Applies Streamore's accent and mobile controls behavior to media_kit.
///
/// Keeps the seek bar in the app accent, enables double-tap seek, and allows
/// injecting top bar buttons that hide/show with the controls.
Widget mobileVideoControlsTheme(
  Widget child, {
  List<Widget> topButtonBar = const [],
  EdgeInsets? topButtonBarMargin,
  List<Widget>? bottomButtonBar,
  EdgeInsets? bottomButtonBarMargin,
  List<Widget>? primaryButtonBar,
}) {
  final theme = kDefaultMaterialVideoControlsThemeData.copyWith(
    seekBarPositionColor: AppColors.accent,
    seekBarThumbColor: AppColors.accent,
    seekOnDoubleTap: true,
    topButtonBar: topButtonBar,
    topButtonBarMargin: topButtonBarMargin,
    bottomButtonBar: bottomButtonBar,
    bottomButtonBarMargin: bottomButtonBarMargin,
    primaryButtonBar: primaryButtonBar,
    seekBarHeight: 4,
    seekBarContainerHeight: 48,
    seekBarThumbSize: 14,
  );
  final fullscreen = kDefaultMaterialVideoControlsThemeDataFullscreen.copyWith(
    seekBarPositionColor: AppColors.accent,
    seekBarThumbColor: AppColors.accent,
    seekOnDoubleTap: true,
    topButtonBar: topButtonBar,
    topButtonBarMargin: topButtonBarMargin,
    bottomButtonBar: bottomButtonBar,
    bottomButtonBarMargin: bottomButtonBarMargin,
    primaryButtonBar: primaryButtonBar,
    seekBarHeight: 4,
    seekBarContainerHeight: 48,
    seekBarThumbSize: 14,
  );
  return MaterialVideoControlsTheme(
    normal: theme,
    fullscreen: fullscreen,
    child: child,
  );
}
