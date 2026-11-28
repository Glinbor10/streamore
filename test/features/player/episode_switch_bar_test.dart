import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/player/domain/playback.dart';
import 'package:streamora/features/player/presentation/episode_switch_bar.dart';

PlaybackTarget _target(int id, String subtitle) => PlaybackTarget(
  kind: PlaybackKind.episode,
  id: id,
  title: 'Series',
  subtitle: subtitle,
  url: 'https://example.invalid/episode/$id',
);

void main() {
  testWidgets('shows a short episode number on each button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EpisodeSwitchBar(
            previous: _target(2, 'S1 E2 · The earlier one'),
            next: _target(4, 'S1 E4 · The later one'),
            onPrevious: () {},
            onNext: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('prev-episode')), findsOneWidget);
    expect(find.text('Prev Ep 2'), findsOneWidget);
    expect(find.byKey(const Key('next-episode')), findsOneWidget);
    expect(find.text('Next Ep 4'), findsOneWidget);
    expect(find.textContaining('The earlier one'), findsNothing);
    expect(find.textContaining('The later one'), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is SizedBox && w.width == 16),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not offer a missing neighbour', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EpisodeSwitchBar(
            previous: null,
            next: _target(4, 'S1 E4 · The later one'),
            onPrevious: () {},
            onNext: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('prev-episode')), findsNothing);
    expect(find.byKey(const Key('next-episode')), findsOneWidget);
  });
}
