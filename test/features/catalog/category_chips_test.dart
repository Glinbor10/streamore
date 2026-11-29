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
}
