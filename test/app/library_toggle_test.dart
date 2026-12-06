import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/library.dart';
import 'package:streamora/app/library_toggle.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/domain/library_repository.dart';
import 'package:streamora/features/library/domain/library_sort.dart';
import 'package:streamora/shared/theme/app_theme.dart';

class _FakeLibraryRepository implements LibraryRepository {
  // Keep the explicit type so the seed data shape is clear in this fake.
  // ignore: unnecessary_type_name_in_constructor
  _FakeLibraryRepository({
    Iterable<LibraryItem>? items,
    this.withCustomFolder = true,
  }) : _items = items?.toList() ?? [];

  final bool withCustomFolder;

  final List<LibraryItem> _items;

  LibraryItem? lastAdded;
  String? movedKey;
  String? movedFolder;
  String? removedKey;

  @override
  Future<List<LibraryItem>> all() async => List.unmodifiable(_items);

  @override
  Future<List<LibraryFolder>> folders() async => [
    const LibraryFolder(id: LibraryFolder.movies, name: 'Películas'),
    const LibraryFolder(id: LibraryFolder.series, name: 'Series'),
    if (withCustomFolder) const LibraryFolder(id: 'custom-1', name: 'Marvel'),
  ];

  @override
  Future<bool> contains(String key) async =>
      _items.any((item) => item.key == key);

  @override
  Future<void> add(LibraryItem item) async {
    lastAdded = item;
    _items.add(item);
  }

  @override
  Future<void> remove(String key) async {
    removedKey = key;
    _items.removeWhere((item) => item.key == key);
  }

  @override
  Future<void> move(String key, String folderId) async {
    movedKey = key;
    movedFolder = folderId;
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].key == key) {
        _items[i] = LibraryItem(
          key: key,
          kind: _items[i].kind,
          id: _items[i].id,
          folderId: folderId,
          addedAtMs: _items[i].addedAtMs,
        );
      }
    }
  }

  @override
  Future<void> createFolder(LibraryFolder folder) async {}

  @override
  Future<void> deleteFolder(String folderId) async {}

  @override
  Future<void> renameFolder(String folderId, String name) async {}

  @override
  Future<void> moveFolder(String folderId, int delta) async {}

  @override
  Future<Map<String, LibrarySort>> sorts() async => const {};

  @override
  Future<void> setSort(String folderId, LibrarySort sort) async {}

  @override
  Future<void> clear() async => _items.clear();
}

Widget _button(_FakeLibraryRepository repo, LibraryKind kind, int id) =>
    ProviderScope(
      overrides: [libraryRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        home: Scaffold(
          body: LibraryToggleButton(kind: kind, id: id),
        ),
      ),
    );

void main() {
  testWidgets('adds an unsaved movie to the chosen folder', (tester) async {
    final repo = _FakeLibraryRepository();
    await tester.pumpWidget(_button(repo, LibraryKind.movie, 42));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const Key('library-toggle-LibraryKind.movie-42')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Guardar en…'), findsOneWidget);
    expect(find.text('Películas'), findsOneWidget);
    expect(find.text('Marvel'), findsOneWidget);
    expect(find.text('Series'), findsNothing);

    await tester.tap(find.byKey(const Key('library-destination-custom-1')));
    await tester.pumpAndSettle();

    expect(repo.lastAdded?.key, 'movie:42');
    expect(repo.lastAdded?.folderId, 'custom-1');
  });

  testWidgets('moves a saved series to the chosen folder', (tester) async {
    final repo = _FakeLibraryRepository(
      items: [
        const LibraryItem(
          key: 'series:7',
          kind: LibraryKind.series,
          id: 7,
          folderId: LibraryFolder.series,
          addedAtMs: 1,
        ),
      ],
    );
    await tester.pumpWidget(_button(repo, LibraryKind.series, 7));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const Key('library-toggle-LibraryKind.series-7')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quitar de Mi lista'), findsOneWidget);
    await tester.tap(find.byKey(const Key('library-destination-custom-1')));
    await tester.pumpAndSettle();

    expect(repo.movedKey, 'series:7');
    expect(repo.movedFolder, 'custom-1');
  });

  testWidgets('removes a saved item from the menu', (tester) async {
    final repo = _FakeLibraryRepository(
      items: [
        const LibraryItem(
          key: 'movie:9',
          kind: LibraryKind.movie,
          id: 9,
          folderId: LibraryFolder.movies,
          addedAtMs: 1,
        ),
      ],
    );
    await tester.pumpWidget(_button(repo, LibraryKind.movie, 9));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const Key('library-toggle-LibraryKind.movie-9')),
    );
    await tester.pumpAndSettle();
    final label = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('library-destination-remove')),
        matching: find.text('Quitar de Mi lista'),
      ),
    );
    expect(label.style?.color, AppColors.live);
    await tester.tap(find.byKey(const Key('library-destination-remove')));
    await tester.pumpAndSettle();

    expect(repo.removedKey, 'movie:9');
  });

  group('with a single folder', () {
    testWidgets('adds straight away and offers to undo', (tester) async {
      final repo = _FakeLibraryRepository(withCustomFolder: false);
      await tester.pumpWidget(_button(repo, LibraryKind.movie, 42));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('library-toggle-LibraryKind.movie-42')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PopupMenuItem<String>), findsNothing);
      expect(repo.lastAdded?.key, 'movie:42');
      expect(repo.lastAdded?.folderId, LibraryFolder.movies);
      expect(find.text('Añadido a Mi lista'), findsOneWidget);

      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();

      expect(repo.removedKey, 'movie:42');
    });

    testWidgets('removes a saved item straight away and can restore it', (
      tester,
    ) async {
      final repo = _FakeLibraryRepository(
        withCustomFolder: false,
        items: [
          const LibraryItem(
            key: 'movie:9',
            kind: LibraryKind.movie,
            id: 9,
            folderId: LibraryFolder.movies,
            addedAtMs: 1,
          ),
        ],
      );
      await tester.pumpWidget(_button(repo, LibraryKind.movie, 9));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('library-toggle-LibraryKind.movie-9')),
      );
      await tester.pumpAndSettle();

      expect(repo.removedKey, 'movie:9');
      expect(find.text('Quitado de Mi lista'), findsOneWidget);

      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();

      expect(repo.lastAdded?.key, 'movie:9');
      expect(repo.lastAdded?.folderId, LibraryFolder.movies);
    });
  });
}
