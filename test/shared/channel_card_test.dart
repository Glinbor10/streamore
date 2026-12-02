import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';
import 'package:streamora/shared/widgets/artwork.dart';
import 'package:streamora/shared/widgets/cards.dart';

Widget _card({String? logoUrl, VoidCallback? onTap}) => MaterialApp(
  theme: AppTheme.dark(),
  home: Scaffold(
    body: SizedBox(
      width: 200,
      height: 200,
      child: ChannelCard(
        title: 'Cuatro HD',
        logoUrl: logoUrl,
        onTap: onTap ?? () {},
      ),
    ),
  ),
);

void main() {
  group('ChannelCard', () {
    testWidgets('does not repeat a LIVE badge on every tile', (tester) async {
      await tester.pumpWidget(_card(logoUrl: 'https://example.test/c4.png'));

      expect(find.text('EN DIRECTO'), findsNothing);
    });

    testWidgets('shows the whole logo on a neutral surface', (tester) async {
      await tester.pumpWidget(_card(logoUrl: 'https://example.test/c4.png'));

      final artwork = tester.widget<Artwork>(find.byType(Artwork));
      expect(artwork.fit, BoxFit.contain);
      final surface = tester.widget<ColoredBox>(
        find.byKey(const Key('channel-logo-surface')),
      );
      expect(surface.color, AppColors.surfaceHigh);
    });

    testWidgets('keeps a placeholder icon when the channel has no logo', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      expect(find.byIcon(Icons.live_tv), findsOneWidget);
    });

    testWidgets('does not draw a placeholder icon over a logo', (tester) async {
      await tester.pumpWidget(_card(logoUrl: 'https://example.test/c4.png'));

      expect(find.byIcon(Icons.live_tv), findsNothing);
    });

    testWidgets('calls onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_card(onTap: () => taps++));

      await tester.tap(find.text('Cuatro HD'));

      expect(taps, 1);
    });
  });
}
