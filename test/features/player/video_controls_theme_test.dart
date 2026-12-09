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

  testWidgets('seek bar and buttons are lifted off the bottom edge', (
    tester,
  ) async {
    late MaterialVideoControlsTheme theme;
    await tester.pumpWidget(
      mobileVideoControlsTheme(
        Builder(
          builder: (context) {
            theme = MaterialVideoControlsTheme.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    for (final data in [theme.normal, theme.fullscreen]) {
      expect(data.seekBarMargin.bottom, greaterThanOrEqualTo(24));
      expect(data.bottomButtonBarMargin.bottom, data.seekBarMargin.bottom);
      expect(data.seekBarContainerHeight, greaterThanOrEqualTo(48));
    }
  });

  group('vertical gestures', () {
    Future<List<MaterialVideoControlsThemeData>> themes(
      WidgetTester tester, {
      void Function(double)? onVolumeChanged,
      void Function(double)? onBrightnessChanged,
    }) async {
      late MaterialVideoControlsTheme theme;
      await tester.pumpWidget(
        mobileVideoControlsTheme(
          Builder(
            builder: (context) {
              theme = MaterialVideoControlsTheme.of(context);
              return const SizedBox.shrink();
            },
          ),
          initialVolume: 0.4,
          initialBrightness: 0.8,
          onVolumeChanged: onVolumeChanged,
          onBrightnessChanged: onBrightnessChanged,
        ),
      );
      return [theme.normal, theme.fullscreen];
    }

    testWidgets('are enabled only while the controls are hidden', (
      tester,
    ) async {
      for (final theme in await themes(
        tester,
        onVolumeChanged: (_) {},
        onBrightnessChanged: (_) {},
      )) {
        expect(theme.volumeGesture, isTrue);
        expect(theme.brightnessGesture, isTrue);
        expect(theme.gesturesEnabledWhileControlsVisible, isFalse);
        expect(theme.initialVolume, 0.4);
        expect(theme.initialBrightness, 0.8);
      }
    });

    testWidgets('forward the new values to the callbacks', (tester) async {
      final volumes = <double>[];
      final brightnesses = <double>[];

      for (final theme in await themes(
        tester,
        onVolumeChanged: volumes.add,
        onBrightnessChanged: brightnesses.add,
      )) {
        theme.onVolumeChanged!(0.3);
        theme.onBrightnessChanged!(0.6);
      }

      expect(volumes, [0.3, 0.3]);
      expect(brightnesses, [0.6, 0.6]);
    });

    testWidgets('stay off without callbacks', (tester) async {
      for (final theme in await themes(tester)) {
        expect(theme.volumeGesture, isFalse);
        expect(theme.brightnessGesture, isFalse);
      }
    });
  });

  testWidgets('button icons are larger than the media_kit default', (
    tester,
  ) async {
    late MaterialVideoControlsTheme theme;
    await tester.pumpWidget(
      mobileVideoControlsTheme(
        Builder(
          builder: (context) {
            theme = MaterialVideoControlsTheme.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    for (final data in [theme.normal, theme.fullscreen]) {
      expect(data.buttonBarButtonSize, greaterThanOrEqualTo(28));
    }
  });
}
