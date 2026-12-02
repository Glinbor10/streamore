import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/player/presentation/gesture_indicator.dart';

Future<void> _pump(WidgetTester tester, Widget indicator) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(body: Stack(children: [indicator])),
  ),
);

void main() {
  testWidgets('fills the bar up to the current value', (tester) async {
    await _pump(tester, volumeGestureIndicator(null, 0.7));

    final fill = tester.widget<FractionallySizedBox>(
      find.byType(FractionallySizedBox),
    );
    expect(fill.heightFactor, 0.7);
  });

  testWidgets('shows no percentage text', (tester) async {
    await _pump(tester, brightnessGestureIndicator(null, 0.5));

    expect(find.byType(Text), findsNothing);
  });

  testWidgets('brightness sits on the left and volume on the right', (
    tester,
  ) async {
    await _pump(tester, brightnessGestureIndicator(null, 0.5));
    final left = tester.getCenter(find.byType(GestureIndicator)).dx;
    final leftBar = tester.getCenter(find.byType(FractionallySizedBox)).dx;

    await _pump(tester, volumeGestureIndicator(null, 0.5));
    final rightBar = tester.getCenter(find.byType(FractionallySizedBox)).dx;

    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(left, width / 2);
    expect(leftBar, lessThan(width / 2));
    expect(rightBar, greaterThan(width / 2));
  });

  testWidgets('volume icon follows the level', (tester) async {
    IconData iconFor(double value) {
      return (volumeGestureIndicator(null, value) as GestureIndicator).icon;
    }

    expect(iconFor(0), Icons.volume_off);
    expect(iconFor(0.3), Icons.volume_down);
    expect(iconFor(0.8), Icons.volume_up);
  });
}
