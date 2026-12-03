import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/player/presentation/playback_error_banner.dart';
import 'package:streamora/shared/theme/app_theme.dart';

Widget _app({VoidCallback? onRetry, VoidCallback? onBack}) => MaterialApp(
  theme: AppTheme.dark(),
  home: Scaffold(
    body: Stack(
      children: [
        const ColoredBox(color: Colors.blueGrey, child: SizedBox.expand()),
        PlaybackErrorBanner(
          message: 'Se perdió la conexión con el proveedor.',
          onRetry: onRetry ?? () {},
          onBack: onBack ?? () {},
        ),
      ],
    ),
  ),
);

void main() {
  testWidgets('shows the cause with retry and back actions', (tester) async {
    await tester.pumpWidget(_app());

    expect(
      find.text('Se perdió la conexión con el proveedor.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('playback-error-retry')), findsOneWidget);
    expect(find.byKey(const Key('playback-error-back')), findsOneWidget);
  });

  testWidgets('calls retry and back', (tester) async {
    var retries = 0;
    var backs = 0;
    await tester.pumpWidget(
      _app(onRetry: () => retries++, onBack: () => backs++),
    );

    await tester.tap(find.byKey(const Key('playback-error-retry')));
    await tester.tap(find.byKey(const Key('playback-error-back')));

    expect(retries, 1);
    expect(backs, 1);
  });

  testWidgets('does not cover the video behind it', (tester) async {
    await tester.pumpWidget(_app());

    final banner = tester.getSize(find.byKey(const Key('playback-error-card')));
    final screen = tester.getSize(find.byType(Scaffold));

    expect(banner.height, lessThan(screen.height / 3));
  });
}
