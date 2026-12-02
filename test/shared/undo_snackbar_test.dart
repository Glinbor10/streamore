import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/widgets/undo_snackbar.dart';

Future<void> _show(
  WidgetTester tester, {
  Future<void> Function()? onUndo,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showUndoSnackBar(
              ScaffoldMessenger.maybeOf(context),
              message: 'Quitado',
              onUndo: onUndo ?? () async {},
            ),
            child: const Text('go'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('go'));
  await tester.pump();
}

void main() {
  testWidgets('shows the message and the undo action', (tester) async {
    await _show(tester);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Quitado'), findsOneWidget);
    expect(find.text('Deshacer'), findsOneWidget);
  });

  testWidgets('hides itself after a few seconds even with an action', (
    tester,
  ) async {
    await _show(tester);
    // Let the entrance animation finish, as it does on a device.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Quitado'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Quitado'), findsNothing);
  });

  testWidgets('runs the undo callback when pressed', (tester) async {
    var undone = false;
    await _show(tester, onUndo: () async => undone = true);
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Deshacer'));
    await tester.pump();

    expect(undone, isTrue);
  });
}
