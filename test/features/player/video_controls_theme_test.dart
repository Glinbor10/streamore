import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:streamora/features/player/presentation/video_controls_theme.dart';
import 'package:streamora/shared/theme/app_theme.dart';

void main() {
  testWidgets('mobile seek bar uses the app accent instead of red', (
    tester,
  ) async {
    late MaterialVideoControlsThemeData normal;
    late MaterialVideoControlsThemeData fullscreen;

    await tester.pumpWidget(
      mobileVideoControlsTheme(
        Builder(
          builder: (context) {
            final theme = MaterialVideoControlsTheme.of(context);
            normal = theme.normal;
            fullscreen = theme.fullscreen;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    for (final theme in [normal, fullscreen]) {
      expect(theme.seekBarPositionColor, AppColors.accent);
      expect(theme.seekBarThumbColor, AppColors.accent);
    }
  });
}
