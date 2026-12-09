import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/player/presentation/live_badge.dart';
import 'package:streamora/shared/theme/app_theme.dart';

void main() {
  testWidgets('says EN DIRECTO next to a dot in the live color', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: LiveBadge())),
      ),
    );

    expect(find.text('EN DIRECTO'), findsOneWidget);
    final dot = tester.widget<DecoratedBox>(
      find.byKey(const Key('live-badge-dot')),
    );
    expect((dot.decoration as BoxDecoration).color, AppColors.live);
  });
}
