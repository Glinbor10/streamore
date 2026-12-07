import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/widgets/cards.dart';

Widget _card() => MaterialApp(
  home: Scaffold(
    body: EpisodeCard(
      number: 3,
      title: 'Episode three',
      duration: '45 min',
      plot: 'A synopsis long enough to wrap onto two lines in the card body.',
      status: EpisodeStatus.watched,
      onToggleWatched: () {},
      onTap: () {},
    ),
  ),
);

void main() {
  testWidgets('a trailing action sits on the thumbnail, not in the text row', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EpisodeCard(
            number: 3,
            title: 'Episode three',
            plot: 'A synopsis.',
            onToggleWatched: () {},
            trailing: const SizedBox.square(key: Key('extra'), dimension: 40),
            onTap: () {},
          ),
        ),
      ),
    );

    final card = tester.getRect(find.byKey(const Key('episode-card-body')));
    final extra = tester.getRect(find.byKey(const Key('extra')));
    // The thumbnail is 160 wide; the text and its buttons start after it.
    expect(extra.right, lessThanOrEqualTo(card.left + 160));
    // Nothing else is squeezed: the reveal button still has its own space.
    expect(find.byKey(const Key('episode-reveal-3')), findsOneWidget);
  });

  testWidgets('keeps the measured card height without intrinsic sizing', (
    tester,
  ) async {
    await tester.pumpWidget(_card());

    final size = tester.getSize(find.byKey(const Key('episode-card-body')));
    expect(size.height, 135);
    expect(find.byType(IntrinsicHeight), findsNothing);
  });
}
