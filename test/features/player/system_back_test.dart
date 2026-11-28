import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class BackProbeScreen extends StatelessWidget {
  const new(this.label, {this.next, super.key});

  final String label;
  final String? next;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (next != null)
            TextButton(
              onPressed: () => context.push(next!),
              child: const Text('open player'),
            ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets(
    'phone back button returns from the player to the previous screen',
    (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const BackProbeScreen('catalog', next: '/player'),
        ),
        GoRoute(
          path: '/player',
          builder: (_, _) => const BackProbeScreen('player'),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('open player'));
    await tester.pumpAndSettle();
    expect(find.text('player'), findsOneWidget);

    // handlePopRoute is the event Android sends when the phone's back button
    // is pressed, as opposed to tapping the back icon inside the app.
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();

    expect(find.text('catalog'), findsOneWidget);
    expect(find.text('player'), findsNothing);
  });

  testWidgets('phone back button returns from series detail to the grid', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const BackProbeScreen('series detail'),
                ),
              ),
              child: const Text('series grid'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('series grid'));
    await tester.pumpAndSettle();
    expect(find.text('series detail'), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();

    expect(find.text('series grid'), findsOneWidget);
    expect(find.text('series detail'), findsNothing);
  });
}
