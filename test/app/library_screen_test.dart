import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/library.dart';
import 'package:streamora/app/library_screen.dart';
import 'package:streamora/features/catalog/data/demo_catalog_repository.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/domain/library_repository.dart';

class _Repo implements LibraryRepository {
  final List<LibraryFolder> _folders = [
    LibraryFolder.defaultFor(LibraryKind.movie),
    LibraryFolder.defaultFor(LibraryKind.series),
  ];
  final List<LibraryItem> _items = [];

  @override
  Future<List<LibraryItem>> all() async => List.unmodifiable(_items);

  @override
  Future<List<LibraryFolder>> folders() async => List.unmodifiable(_folders);

  @override
  Future<bool> contains(String key) async =>
      _items.any((item) => item.key == key);

  @override
  Future<void> add(LibraryItem item) async => _items.add(item);

  @override
  Future<void> remove(String key) async =>
      _items.removeWhere((item) => item.key == key);

  @override
  Future<void> move(String key, String folderId) async {}

  @override
  Future<void> createFolder(LibraryFolder folder) async => _folders.add(folder);

  @override
  Future<void> deleteFolder(String folderId) async =>
      _folders.removeWhere((folder) => folder.id == folderId);

  @override
  Future<void> clear() async {
    _folders
      ..clear()
      ..add(LibraryFolder.defaultFor(LibraryKind.movie))
      ..add(LibraryFolder.defaultFor(LibraryKind.series));
    _items.clear();
  }
}

void main() {
  testWidgets('creates a custom folder without using a disposed controller', (
    tester,
  ) async {
    final repo = _Repo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryRepositoryProvider.overrideWithValue(repo),
          catalogRepositoryProvider.overrideWithValue(
            DemoCatalogRepository(
              () => Future.value(
                File('assets/demo/demo.json').readAsStringSync(),
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: LibraryScreen())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('library-new-folder')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('library-folder-name')),
      'Marvel',
    );
    await tester.tap(find.byKey(const Key('library-folder-save')));
    await tester.pumpAndSettle();

    expect(find.text('Marvel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('removing a title can be undone', (tester) async {
    final demo = DemoCatalogRepository(
      () => Future.value(File('assets/demo/demo.json').readAsStringSync()),
    );
    final movie = (await demo.movies()).first;
    final item = LibraryItem(
      key: LibraryItem.keyFor(LibraryKind.movie, movie.id),
      kind: LibraryKind.movie,
      id: movie.id,
      folderId: LibraryFolder.movies,
      addedAtMs: 1,
    );
    final repo = _Repo();
    await repo.add(item);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryRepositoryProvider.overrideWithValue(repo),
          catalogRepositoryProvider.overrideWithValue(demo),
        ],
        child: const MaterialApp(home: Scaffold(body: LibraryScreen())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('library-remove-${item.key}')));
    await tester.pumpAndSettle();

    expect(await repo.contains(item.key), isFalse);
    expect(find.text('Quitado de Mi lista'), findsOneWidget);

    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();

    expect(await repo.contains(item.key), isTrue);
    expect(find.byKey(Key('library-remove-${item.key}')), findsOneWidget);
  });
}
