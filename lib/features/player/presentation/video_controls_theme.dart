import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:streamora/features/player/presentation/gesture_indicator.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// Space kept under the seek bar and the buttons so they are not glued to the
/// bottom edge, where system gestures and a small touch area get in the way.
const double _bottomInset = 24;

/// Dark layer behind the controls. media_kit's own 40% left white icons and
/// the title hard to read over bright video.
const Color _controlsBackdrop = Color(0x99000000);

/// Applies Streamore's accent and mobile controls behavior to media_kit.
///
/// Keeps the seek bar in the app accent, enables double-tap seek, and allows
/// injecting top bar buttons that hide/show with the controls.
///
/// [displaySeekBar] is false for live TV, which has no timeline.
///
/// Vertical swipes change the volume (right half) and the brightness (left
/// half) when the matching callback is given. They only work while the
/// controls are hidden, so the video stays clear while adjusting.
Widget mobileVideoControlsTheme(
  Widget child, {
  List<Widget> topButtonBar = const [],
  EdgeInsets? topButtonBarMargin,
  List<Widget>? bottomButtonBar,
  EdgeInsets? bottomButtonBarMargin,
  List<Widget>? primaryButtonBar,
  bool displaySeekBar = true,
  double? initialVolume,
  double? initialBrightness,
  void Function(double)? onVolumeChanged,
  void Function(double)? onBrightnessChanged,
}) {
  final theme = kDefaultMaterialVideoControlsThemeData.copyWith(
    seekBarPositionColor: AppColors.accent,
    seekBarThumbColor: AppColors.accent,
    displaySeekBar: displaySeekBar,
    backdropColor: _controlsBackdrop,
    // Keeps the subtitles above the seek bar while the controls show.
    shiftSubtitlesOnControlsVisibilityChange: true,
    seekOnDoubleTap: true,
    topButtonBar: topButtonBar,
    topButtonBarMargin: topButtonBarMargin,
    bottomButtonBar: bottomButtonBar,
    bottomButtonBarMargin:
        bottomButtonBarMargin ??
        const EdgeInsets.only(left: 16, right: 8, bottom: _bottomInset),
    seekBarMargin: const EdgeInsets.only(
      left: 16,
      right: 16,
      bottom: _bottomInset,
    ),
    primaryButtonBar: primaryButtonBar,
    buttonBarButtonSize: 28,
    seekBarHeight: 4,
    seekBarContainerHeight: 48,
    seekBarThumbSize: 14,
    volumeGesture: onVolumeChanged != null,
    brightnessGesture: onBrightnessChanged != null,
    gesturesEnabledWhileControlsVisible: false,
    initialVolume: initialVolume,
    initialBrightness: initialBrightness,
    onVolumeChanged: onVolumeChanged,
    onBrightnessChanged: onBrightnessChanged,
    volumeIndicatorBuilder: volumeGestureIndicator,
    brightnessIndicatorBuilder: brightnessGestureIndicator,
  );
  final fullscreen = kDefaultMaterialVideoControlsThemeDataFullscreen.copyWith(
    seekBarPositionColor: AppColors.accent,
    seekBarThumbColor: AppColors.accent,
    displaySeekBar: displaySeekBar,
    backdropColor: _controlsBackdrop,
    // Keeps the subtitles above the seek bar while the controls show.
    shiftSubtitlesOnControlsVisibilityChange: true,
    seekOnDoubleTap: true,
    topButtonBar: topButtonBar,
    topButtonBarMargin: topButtonBarMargin,
    bottomButtonBar: bottomButtonBar,
    bottomButtonBarMargin:
        bottomButtonBarMargin ??
        const EdgeInsets.only(left: 16, right: 8, bottom: _bottomInset),
    seekBarMargin: const EdgeInsets.only(
      left: 16,
      right: 16,
      bottom: _bottomInset,
    ),
    primaryButtonBar: primaryButtonBar,
    buttonBarButtonSize: 28,
    seekBarHeight: 4,
    seekBarContainerHeight: 48,
    seekBarThumbSize: 14,
    volumeGesture: onVolumeChanged != null,
    brightnessGesture: onBrightnessChanged != null,
    gesturesEnabledWhileControlsVisible: false,
    initialVolume: initialVolume,
    initialBrightness: initialBrightness,
    onVolumeChanged: onVolumeChanged,
    onBrightnessChanged: onBrightnessChanged,
    volumeIndicatorBuilder: volumeGestureIndicator,
    brightnessIndicatorBuilder: brightnessGestureIndicator,
  );
  return MaterialVideoControlsTheme(
    normal: theme,
    fullscreen: fullscreen,
    child: child,
  );
}
