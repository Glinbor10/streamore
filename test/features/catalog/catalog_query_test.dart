import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/catalog/domain/catalog_query.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/shared/text_normalizer.dart';

List<Movie> _movies(int count) => [
  for (var i = 0; i < count; i++)
    Movie(
      id: i,
      title: i == 7 ? 'Película Épica' : 'Movie number $i',
      categoryId: i % 10,
    ),
];

void main() {
  test('normalizer lowercases and strips accents', () {
    expect(
      TextNormalizer.normalize('  Película ÉPICA ñandú '),
      'pelicula epica nandu',
    );
  });

  test('year sorting is newest first, with no-year items last', () {
    final items = [
      Movie(id: 1, title: 'Old', year: '2008'),
      Movie(id: 2, title: 'Unknown'),
      Movie(id: 3, title: 'Árbol', year: '2024'),
      Movie(id: 4, title: 'animal', year: '2024'),
      Movie(id: 5, title: 'New', year: '2010'),
    ];

    final sorted = sortEntriesByYear(items, (m) => m.year);

    expect(sorted.map((m) => m.title), [
      'animal',
      'Árbol',
      'New',
      'Old',
      'Unknown',
    ]);
    expect(items.first.title, 'Old');
  });

  test('year sorting reads years inside ranges and labels', () {
    final items = [
      Movie(id: 1, title: 'Range', year: '2020-2021'),
      Movie(id: 2, title: 'Label', year: 'Desde 2022'),
      Movie(id: 3, title: 'Plain', year: '2024'),
      Movie(id: 4, title: 'Missing', year: 'N/A'),
    ];

    final sorted = sortEntriesByYear(items, (m) => m.year);

    expect(sorted.map((m) => m.title), ['Plain', 'Label', 'Range', 'Missing']);
  });

  test('added-date sorting is newest first, with undated items last', () {
    final added = DateTime.utc(2024);
    final items = [
      Movie(id: 1, title: 'Old', addedAt: DateTime.utc(2020), year: '2025'),
      Movie(id: 2, title: 'Unknown', year: '2026'),
      Movie(id: 3, title: 'New', addedAt: added, year: '1999'),
      Movie(
        id: 4,
        title: 'Same day',
        addedAt: added.add(const Duration(days: 1)),
        year: '2001',
      ),
    ];

    final sorted = sortEntriesByAddedAt(
      items,
      (m) => m.addedAt,
      yearOf: (m) => m.year,
    );

    expect(sorted.map((m) => m.title), ['Same day', 'New', 'Old', 'Unknown']);
    expect(items.first.title, 'Old');
  });

  test('added-date ties fall back to year, then title', () {
    final added = DateTime.utc(2024);
    final items = [
      Movie(id: 1, title: 'Zeta', addedAt: added, year: '2020'),
      Movie(id: 2, title: 'Alfa', addedAt: added, year: '2020'),
      Movie(id: 3, title: 'Older release', addedAt: added, year: '1999'),
    ];

    final sorted = sortEntriesByAddedAt(
      items,
      (m) => m.addedAt,
      yearOf: (m) => m.year,
    );

    expect(sorted.map((m) => m.title), ['Alfa', 'Zeta', 'Older release']);
  });

  test('added-date sorting falls back to year when no dates are available', () {
    final items = [
      Movie(id: 1, title: 'Old', year: '2010'),
      Movie(id: 2, title: 'New', year: '2025'),
    ];

    final sorted = sortEntriesByAddedAt(
      items,
      (m) => m.addedAt,
      yearOf: (m) => m.year,
    );

    expect(sorted.map((m) => m.title), ['New', 'Old']);
  });

  test('empty query returns the same list', () {
    final items = _movies(20);
    expect(
      identical(filterEntries(items, const CatalogQuery()), items),
      isTrue,
    );
  });

  test('search ignores case and accents', () {
    final result = filterEntries(
      _movies(20),
      const CatalogQuery(text: 'pelicula epica'),
    );
    expect(result.map((m) => m.id), [7]);
  });

  test('category filter keeps only that category', () {
    final result = filterEntries(
      _movies(100),
      const CatalogQuery(categoryId: 3),
    );
    expect(result, hasLength(10));
    expect(result.every((m) => m.categoryId == 3), isTrue);
  });

  test('category and text combine', () {
    final result = filterEntries(
      _movies(100),
      const CatalogQuery(categoryId: 3, text: 'number 13'),
    );
    expect(result.map((m) => m.id), [13]);
  });

  test('10,000 items filter and search stay fast', () {
    final items = _movies(10000);
    final watch = Stopwatch()..start();
    final result = filterEntries(
      items,
      const CatalogQuery(categoryId: 4, text: 'number 99'),
    );
    watch.stop();
    expect(result, isNotEmpty);
    expect(watch.elapsedMilliseconds, lessThan(50));
  });
}
