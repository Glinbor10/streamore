import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/player/presentation/skip_button_slot.dart';

void main() {
  testWidgets('the skip button stays level with the play button', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              SkipButtonSlot(
                label: Text('Ep. 1'),
                button: SizedBox.square(key: Key('skip'), dimension: 48),
              ),
              SizedBox.square(key: Key('play'), dimension: 56),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.getCenter(find.byKey(const Key('skip'))).dy,
      tester.getCenter(find.byKey(const Key('play'))).dy,
    );
    expect(find.text('Ep. 1'), findsOneWidget);
  });

  testWidgets('keeps its size when there is no label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              SkipButtonSlot(
                label: SizedBox.shrink(),
                button: SizedBox.square(key: Key('skip'), dimension: 48),
              ),
            ],
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byType(SkipButtonSlot));
    expect(size.height, 48 + 2 * skipLabelHeight);
  });
}
