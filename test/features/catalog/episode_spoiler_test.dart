import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/widgets/artwork.dart';
import 'package:streamora/shared/widgets/cards.dart';

Widget _card({
  required EpisodeStatus status,
  double? progress,
}) =>
    MaterialApp(
      home: Scaffold(
        body: EpisodeCard(
          number: 3,
          title: 'Episode three',
          plot: 'Secret plot twist',
          status: status,
          progress: progress,
          onToggleWatched: () {},
          onTap: () {},
        ),
      ),
    );

void main() {
  testWidgets('unwatched episode hides still and synopsis', (tester) async {
    await tester.pumpWidget(_card(status: EpisodeStatus.unwatched));

    expect(find.byType(ImageFiltered), findsOneWidget);
    expect(find.text('Secret plot twist'), findsNothing);
    expect(find.text('Synopsis hidden to avoid spoilers'), findsOneWidget);
    expect(find.text('Unwatched'), findsOneWidget);
    expect(find.text('Watching'), findsNothing);
    expect(find.text('Watched'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('watching episode shows still, synopsis and progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      _card(status: EpisodeStatus.watching, progress: 0.42),
    );

    expect(find.byType(ImageFiltered), findsNothing);
    expect(find.text('Secret plot twist'), findsOneWidget);
    expect(find.text('Synopsis hidden to avoid spoilers'), findsNothing);
    expect(find.text('Watching'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('watched episode shows still and synopsis', (tester) async {
    await tester.pumpWidget(_card(status: EpisodeStatus.watched));

    expect(find.byType(ImageFiltered), findsNothing);
    expect(find.text('Secret plot twist'), findsOneWidget);
    expect(find.text('Synopsis hidden to avoid spoilers'), findsNothing);
    expect(find.text('Watched'), findsOneWidget);
    expect(find.text('Watching'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('thumbnail fills the full height of the card', (tester) async {
    await tester.pumpWidget(_card(status: EpisodeStatus.watched));

    final body = tester.getRect(find.byKey(const Key('episode-card-body')));
    final thumbnail = tester.getRect(find.byType(Artwork));
    expect(thumbnail.top, equals(body.top));
    expect(thumbnail.bottom, equals(body.bottom));
  });
}
