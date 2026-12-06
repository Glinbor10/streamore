import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/widgets/cards.dart';
import 'package:streamora/shared/widgets/detail_parts.dart';

import 'adaptive_shell_test.dart' show pumpDemo;

Future<void> _openFirstMovie(WidgetTester tester) async {
  await tester.tap(find.byType(PosterCard).first);
  await tester.pumpAndSettle();
  expect(find.byType(DetailBackButton), findsOneWidget);
}

void main() {
  testWidgets('Escape goes back from a detail page', (tester) async {
    await pumpDemo(tester, const Size(1280, 800));
    await _openFirstMovie(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byType(DetailBackButton), findsNothing);
    expect(find.byType(PosterCard), findsWidgets);
  });

  testWidgets('the phone back button goes back from a detail page', (
    tester,
  ) async {
    await pumpDemo(tester, const Size(360, 800));
    await _openFirstMovie(tester);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();

    expect(find.byType(DetailBackButton), findsNothing);
  });

  testWidgets('Escape closes an open Mi lista folder', (tester) async {
    await pumpDemo(tester, const Size(1280, 800));
    await tester.tap(find.byKey(const Key('nav-library')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-folder-movies')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('library-back')), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('library-back')), findsNothing);
    expect(find.byKey(const Key('library-folder-movies')), findsOneWidget);
  });

  testWidgets('Escape on the home screen does nothing', (tester) async {
    await pumpDemo(tester, const Size(1280, 800));

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('nav-movies')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
