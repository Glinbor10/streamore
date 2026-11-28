import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:streamora/features/player/presentation/desktop_shortcuts.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// Builds mouse-and-keyboard controls for the Windows player.
///
/// media_kit's stock desktop controls are kept as-is: they already provide the
/// playlist skip buttons, a clickable seek bar, hover to reveal, full screen
/// and volume. This only adds tooltips, Streamore's blue seek bar and the
/// 10-second shortcuts used everywhere else in the app.
Widget desktopVideoControls({
  required VideoState state,
  required DesktopShortcutActions actions,
  required bool displaySeekBar,
}) {
  final theme = MaterialDesktopVideoControlsThemeData(
    displaySeekBar: displaySeekBar,
    // The desktop defaults already scroll to change volume and toggle full
    // screen on double click; only play/pause on a single click needs enabling.
    playAndPauseOnTap: true,
    keyboardShortcuts: desktopShortcuts(actions),
    controlsHoverDuration: const Duration(seconds: 4),
    seekBarPositionColor: AppColors.accent,
    seekBarThumbColor: AppColors.accent,
  );

  return MaterialDesktopVideoControlsTheme(
    normal: theme,
    fullscreen: theme,
    child: MaterialDesktopVideoControls(state),
  );
}
