import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/shared/widgets/layout.dart';

class _ChipsHost extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(movieQueryProvider);
    return CategoryChips(
      categories: const [(id: 3, name: 'Action')],
      selectedId: query.categoryId,
      onSelected: ref.read(movieQueryProvider.notifier).selectCategory,
    );
  }
}

void main() {
  testWidgets('a category chip selects on the first tap and clears on the '
      'second', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: _ChipsHost())),
      ),
    );

    expect(container.read(movieQueryProvider).categoryId, isNull);

    await tester.tap(find.text('Action'));
    await tester.pump();
    expect(container.read(movieQueryProvider).categoryId, 3);

    await tester.tap(find.text('Action'));
    await tester.pump();
    expect(container.read(movieQueryProvider).categoryId, isNull);
  });

  group('categoryLabel', () {
    test('turns provider ALL CAPS into title case', () {
      expect(categoryLabel('CINE ACCIÓN-AVENTURA'), 'Cine Acción-Aventura');
      expect(categoryLabel('DEPORTES ESPAÑA'), 'Deportes España');
    });

    test('keeps small words lowercase and acronyms uppercase', () {
      expect(
        categoryLabel('SERIES ACCIÓN Y AVENTURA'),
        'Series Acción y Aventura',
      );
      expect(categoryLabel('NFL FÚTBOL AMERICANO'), 'NFL Fútbol Americano');
      expect(categoryLabel('F1 FORMULA 1'), 'F1 Formula 1');
    });

    test('leaves names that are already cased untouched', () {
      expect(categoryLabel('Películas'), 'Películas');
      expect(categoryLabel('Action'), 'Action');
    });
  });

  testWidgets('an "Todos" chip is first and selected without a filter', (
    tester,
  ) async {
    int? selected = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CategoryChips(
            categories: const [(id: 3, name: 'ACCIÓN')],
            selectedId: null,
            onSelected: (id) => selected = id,
          ),
        ),
      ),
    );

    final chips = tester
        .widgetList<ChoiceChip>(find.byType(ChoiceChip))
        .toList();
    expect((chips.first.label as Text).data, 'Todos');
    expect(chips.first.selected, isTrue);
    expect(chips.last.selected, isFalse);
    expect(find.text('Acción'), findsOneWidget);

    await tester.tap(find.text('Acción'));
    expect(selected, 3);
    await tester.tap(find.text('Todos'));
    expect(selected, isNull);
  });

  testWidgets('"Todos" is not selected while a category is', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CategoryChips(
            categories: const [(id: 3, name: 'Action')],
            selectedId: 3,
            onSelected: (_) {},
          ),
        ),
      ),
    );

    final todos = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Todos'),
    );
    expect(todos.selected, isFalse);
  });

  testWidgets('"Todos" is pinned apart from the scrolling categories', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CategoryChips(
            categories: [
              for (var i = 0; i < 12; i++) (id: i, name: 'Categoría número $i'),
            ],
            selectedId: null,
            onSelected: (_) {},
          ),
        ),
      ),
    );

    // It has its own icon, unlike the category chips.
    expect(
      find.descendant(
        of: find.widgetWithText(ChoiceChip, 'Todos'),
        matching: find.byIcon(Icons.apps),
      ),
      findsOneWidget,
    );
    // And it is not inside the horizontally scrolling list.
    expect(
      find.descendant(of: find.byType(ListView), matching: find.text('Todos')),
      findsNothing,
    );

    await tester.drag(find.byType(ListView), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('Todos'), findsOneWidget);
    expect(find.text('Categoría número 0'), findsNothing);
  });
}
