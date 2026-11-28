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
  testWidgets('names the episode each button jumps to', (tester) async {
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
    expect(find.textContaining('Prev: S1 E2'), findsOneWidget);
    expect(find.byKey(const Key('next-episode')), findsOneWidget);
    expect(find.textContaining('Next: S1 E4'), findsOneWidget);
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
