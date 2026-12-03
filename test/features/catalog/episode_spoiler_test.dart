import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/widgets/artwork.dart';
import 'package:streamora/shared/widgets/cards.dart';

Widget _card({required EpisodeStatus status, double? progress}) => MaterialApp(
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
    expect(find.text('Sinopsis oculta para evitar spoilers'), findsOneWidget);
    expect(find.text('No visto'), findsNothing);
    expect(find.text('En progreso'), findsNothing);
    expect(find.text('Visto'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('unwatched synopsis is revealed without playing', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EpisodeCard(
            number: 3,
            title: 'Episode three',
            plot: 'Secret plot twist',
            onTap: () => taps++,
          ),
        ),
      ),
    );

    final reveal = find.byKey(const Key('episode-reveal-3'));
    expect(find.text('Mostrar sinopsis'), findsOneWidget);
    expect(tester.getSize(reveal).height, greaterThanOrEqualTo(48));

    await tester.tap(reveal);
    await tester.pump();
    expect(find.text('Secret plot twist'), findsOneWidget);
    expect(find.text('Sinopsis oculta para evitar spoilers'), findsNothing);
    expect(find.text('Ocultar sinopsis'), findsOneWidget);
    expect(taps, 0);

    await tester.tap(reveal);
    await tester.pump();
    expect(find.text('Secret plot twist'), findsNothing);
    expect(find.text('Mostrar sinopsis'), findsOneWidget);
    expect(taps, 0);
  });

  testWidgets('no reveal button when watched or without a synopsis', (
    tester,
  ) async {
    await tester.pumpWidget(_card(status: EpisodeStatus.watched));
    expect(find.byKey(const Key('episode-reveal-3')), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EpisodeCard(number: 3, title: 'Episode three', onTap: () {}),
        ),
      ),
    );
    expect(find.byKey(const Key('episode-reveal-3')), findsNothing);
  });

  testWidgets('the watched toggle is a 48 px icon button, not a long label', (
    tester,
  ) async {
    await tester.pumpWidget(_card(status: EpisodeStatus.unwatched));

    final toggle = find.byKey(const Key('episode-watched-3'));
    expect(tester.getSize(toggle).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(toggle).height, greaterThanOrEqualTo(48));
    expect(find.text('Marcar como visto'), findsNothing);
    expect(find.byTooltip('Marcar como visto'), findsOneWidget);
  });

  testWidgets('watching episode shows still, synopsis and progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      _card(status: EpisodeStatus.watching, progress: 0.42),
    );

    expect(find.byType(ImageFiltered), findsNothing);
    expect(find.text('Secret plot twist'), findsOneWidget);
    expect(find.text('Sinopsis oculta para evitar spoilers'), findsNothing);
    expect(find.text('En progreso'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('watched episode shows still and synopsis', (tester) async {
    await tester.pumpWidget(_card(status: EpisodeStatus.watched));

    expect(find.byType(ImageFiltered), findsNothing);
    expect(find.text('Secret plot twist'), findsOneWidget);
    expect(find.text('Sinopsis oculta para evitar spoilers'), findsNothing);
    expect(find.text('Visto'), findsOneWidget);
    expect(find.text('En progreso'), findsNothing);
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
