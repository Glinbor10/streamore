import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:streamora/features/player/presentation/desktop_shortcuts.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// Builds mouse-and-keyboard controls for the Windows player.
///
/// The stock desktop controls already provide a seek bar you can click or
/// drag, hover to reveal, and a full screen button. This adds tooltips and
/// replaces the default 2-second arrow keys with the 10-second shortcuts used
/// everywhere else in the app.
Widget desktopVideoControls({
  required VideoState state,
  required DesktopShortcutActions actions,
  required bool displaySeekBar,
  required List<Widget> bottomButtonBar,
}) {
  final theme = MaterialDesktopVideoControlsThemeData(
    displaySeekBar: displaySeekBar,
    // The desktop defaults already scroll to change volume and toggle full
    // screen on double click; only play/pause on a single click needs enabling.
    playAndPauseOnTap: true,
    keyboardShortcuts: desktopShortcuts(actions),
    controlsHoverDuration: const Duration(seconds: 4),
    bottomButtonBar: bottomButtonBar,
    seekBarPositionColor: AppColors.accent,
    seekBarThumbColor: AppColors.accent,
  );

  return MaterialDesktopVideoControlsTheme(
    normal: theme,
    fullscreen: theme,
    child: MaterialDesktopVideoControls(state),
  );
}

/// A tooltip-wrapped button that works inside the desktop controls overlay.
Widget desktopButton({
  required String key,
  required String tooltip,
  required IconData icon,
  required VoidCallback onPressed,
}) => Tooltip(
  message: tooltip,
  child: IconButton(
    key: Key(key),
    color: Colors.white,
    icon: Icon(icon),
    onPressed: onPressed,
  ),
);
