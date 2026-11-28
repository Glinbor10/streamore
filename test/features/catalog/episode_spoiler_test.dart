import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/widgets/cards.dart';

Widget _card({required bool watched}) => MaterialApp(
  home: Scaffold(
    body: EpisodeCard(
      number: 3,
      title: 'Episode three',
      plot: 'Secret plot twist',
      watched: watched,
      onToggleWatched: () {},
      onTap: () {},
    ),
  ),
);

void main() {
  testWidgets('unwatched episode hides still and synopsis', (tester) async {
    await tester.pumpWidget(_card(watched: false));

    expect(find.byType(ImageFiltered), findsOneWidget);
    expect(find.text('Secret plot twist'), findsNothing);
    expect(find.text('Synopsis hidden to avoid spoilers'), findsOneWidget);
  });

  testWidgets('watched episode shows still and synopsis', (tester) async {
    await tester.pumpWidget(_card(watched: true));

    expect(find.byType(ImageFiltered), findsNothing);
    expect(find.text('Secret plot twist'), findsOneWidget);
    expect(find.text('Synopsis hidden to avoid spoilers'), findsNothing);
  });
}
