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
  testWidgets('keeps the measured card height without intrinsic sizing', (
    tester,
  ) async {
    await tester.pumpWidget(_card());

    final size = tester.getSize(find.byKey(const Key('episode-card-body')));
    expect(size.height, 127);
    expect(find.byType(IntrinsicHeight), findsNothing);
  });
}
