import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/player/presentation/mobile_primary_buttons.dart';

Widget _bar({required bool isLive, void Function(Duration)? onSeek}) =>
    MaterialApp(
      home: Scaffold(
        body: Row(
          children: mobilePrimaryButtons(
            isLive: isLive,
            previous: const SizedBox.square(key: Key('prev'), dimension: 48),
            play: const SizedBox.square(key: Key('play'), dimension: 64),
            next: const SizedBox.square(key: Key('next'), dimension: 48),
            onSeek: onSeek ?? (_) {},
          ),
        ),
      ),
    );

void main() {
  testWidgets('offers 10 second steps around play for movies and episodes', (
    tester,
  ) async {
    final steps = <Duration>[];
    await tester.pumpWidget(_bar(isLive: false, onSeek: steps.add));

    await tester.tap(find.byTooltip('Retroceder 10 s'));
    await tester.tap(find.byTooltip('Avanzar 10 s'));

    expect(steps, const [Duration(seconds: -10), Duration(seconds: 10)]);
    final back = tester.getCenter(find.byTooltip('Retroceder 10 s')).dx;
    final play = tester.getCenter(find.byKey(const Key('play'))).dx;
    final forward = tester.getCenter(find.byTooltip('Avanzar 10 s')).dx;
    expect(back, lessThan(play));
    expect(forward, greaterThan(play));
  });

  testWidgets('the step buttons are real touch targets', (tester) async {
    await tester.pumpWidget(_bar(isLive: false));

    for (final tooltip in ['Retroceder 10 s', 'Avanzar 10 s']) {
      final size = tester.getSize(find.byTooltip(tooltip));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('live TV has no 10 second steps', (tester) async {
    await tester.pumpWidget(_bar(isLive: true));

    expect(find.byTooltip('Retroceder 10 s'), findsNothing);
    expect(find.byTooltip('Avanzar 10 s'), findsNothing);
    expect(find.byKey(const Key('play')), findsOneWidget);
  });
}
