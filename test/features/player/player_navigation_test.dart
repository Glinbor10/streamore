import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/player/presentation/player_navigation.dart';

void main() {
  testWidgets('popPlayer returns to the screen that opened the player', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).pushNamed('/player'),
              child: const Text('catalog'),
            ),
          ),
        ),
        routes: {
          '/player': (_) => Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                key: const Key('back'),
                onPressed: () => popPlayer(context),
                child: const Text('back'),
              ),
            ),
          ),
        },
      ),
    );

    await tester.tap(find.text('catalog'));
    await tester.pumpAndSettle();
    expect(find.text('back'), findsOneWidget);

    await tester.tap(find.byKey(const Key('back')));
    await tester.pumpAndSettle();
    expect(find.text('catalog'), findsOneWidget);
    expect(find.text('back'), findsNothing);
  });
}
