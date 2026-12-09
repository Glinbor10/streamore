import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/catalog/presentation/catalog_widgets.dart';

void main() {
  testWidgets('Escape clears the search and leaves the field', (tester) async {
    final changes = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchField(
            initialText: '',
            onChanged: changes.add,
            hint: 'Buscar',
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextFormField));
    await tester.enterText(find.byType(TextFormField), 'shark');
    await tester.pump();
    expect(changes.last, 'shark');
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(changes.last, '');
    expect(find.text('shark'), findsNothing);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isFalse,
    );
  });

  testWidgets('Escape on an empty search just leaves the field', (
    tester,
  ) async {
    final changes = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchField(
            initialText: '',
            onChanged: changes.add,
            hint: 'Buscar',
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextFormField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(changes, isEmpty);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isFalse,
    );
  });

  testWidgets('shows a clear button only while there is text', (tester) async {
    final changes = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchField(
            initialText: '',
            onChanged: changes.add,
            hint: 'Buscar',
          ),
        ),
      ),
    );
    expect(find.byTooltip('Borrar búsqueda'), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'shark');
    await tester.pump();
    expect(find.byTooltip('Borrar búsqueda'), findsOneWidget);
    expect(
      tester.getSize(find.byTooltip('Borrar búsqueda')).shortestSide,
      greaterThanOrEqualTo(48),
    );

    await tester.tap(find.byTooltip('Borrar búsqueda'));
    await tester.pump();

    expect(changes.last, '');
    expect(find.text('shark'), findsNothing);
    expect(find.byTooltip('Borrar búsqueda'), findsNothing);
  });

  testWidgets('shows the clear button for an initial query', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchField(
            initialText: 'shark',
            onChanged: (_) {},
            hint: 'Buscar',
          ),
        ),
      ),
    );
    expect(find.byTooltip('Borrar búsqueda'), findsOneWidget);
  });
}
