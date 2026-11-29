import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/catalog/data/demo_catalog_repository.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';

void main() {
  test(
    'every section starts on its first category, not on all items',
    () async {
      final container = ProviderContainer(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(
            DemoCatalogRepository(
              () => Future.value(
                File('assets/demo/demo.json').readAsStringSync(),
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(liveCategoriesProvider.future);
      await container.read(movieCategoriesProvider.future);
      await container.read(seriesCategoriesProvider.future);
      await container.read(moviesProvider.future);

      expect(container.read(liveQueryProvider).categoryId, 1);
      expect(container.read(movieQueryProvider).categoryId, 1);
      expect(container.read(seriesQueryProvider).categoryId, 1);

      container.read(movieQueryProvider.notifier).selectCategory(3);
      final movies = container.read(filteredMoviesProvider).value!;
      expect(movies, isNotEmpty);
      expect(movies.every((m) => m.categoryId == 3), isTrue);
    },
  );
}
