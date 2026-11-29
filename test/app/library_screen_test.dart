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
import 'package:streamora/shared/widgets/cards.dart';

LibraryItem _item(LibraryKind kind, int id, String folderId) => LibraryItem(
  key: LibraryItem.keyFor(kind, id),
  kind: kind,
  id: id,
  folderId: folderId,
  addedAtMs: id,
);

class _FakeLibraryRepository implements LibraryRepository {
  new({List<LibraryFolder>? folders, List<LibraryItem>? items})
    : _folders = [...?folders],
      _items = [...?items];

  final List<LibraryFolder> _folders;
  final List<LibraryItem> _items;
  bool failCreate = false;

  @override
  Future<List<LibraryItem>> all() async => List.unmodifiable(_items);

  @override
  Future<List<LibraryFolder>> folders() async => [
    LibraryFolder.defaultFor(LibraryKind.movie),
    LibraryFolder.defaultFor(LibraryKind.series),
    ..._folders,
  ];

  @override
  Future<bool> contains(String key) async =>
      _items.any((item) => item.key == key);

  @override
  Future<void> add(LibraryItem item) async => _items.add(item);

  @override
  Future<void> remove(String key) async =>
      _items.removeWhere((item) => item.key == key);

  @override
  Future<void> move(String key, String folderId) async {
    final index = _items.indexWhere((item) => item.key == key);
    if (index < 0) return;
    final item = _items[index];
    _items[index] = LibraryItem(
      key: item.key,
      kind: item.kind,
      id: item.id,
      folderId: folderId,
      addedAtMs: item.addedAtMs,
    );
  }

  @override
  Future<void> createFolder(LibraryFolder folder) async {
    if (failCreate) throw StateError('write failed');
    _folders.add(folder);
  }

  @override
  Future<void> renameFolder(String folderId, String name) async {
    final index = _folders.indexWhere((folder) => folder.id == folderId);
    if (index < 0) return;
    _folders[index] = _folders[index].copyWith(name: name);
  }

  @override
  Future<void> deleteFolder(String folderId) async {
    _folders.removeWhere((folder) => folder.id == folderId);
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item.folderId != folderId) continue;
      _items[i] = LibraryItem(
        key: item.key,
        kind: item.kind,
        id: item.id,
        folderId: LibraryFolder.defaultId(item.kind),
        addedAtMs: item.addedAtMs,
      );
    }
  }

  @override
  Future<void> clear() async {
    _folders.clear();
    _items.clear();
  }
}

Future<void> _pump(WidgetTester tester, _FakeLibraryRepository repo) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        libraryRepositoryProvider.overrideWithValue(repo),
        catalogRepositoryProvider.overrideWithValue(
          DemoCatalogRepository(
            () async => File('assets/demo/demo.json').readAsStringSync(),
          ),
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(body: LibraryScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _saveFolder(WidgetTester tester, String name) async {
  await tester.enterText(find.byKey(const Key('library-folder-name')), name);
  await tester.tap(find.byKey(const Key('library-folder-save')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('folder card opens a mixed poster grid and back returns', (
    tester,
  ) async {
    final repo = _FakeLibraryRepository(
      folders: const [
        LibraryFolder(id: 'custom-1', name: 'Marvel', icon: 'bolt'),
      ],
      items: [
        _item(LibraryKind.movie, 2, 'custom-1'),
        _item(LibraryKind.series, 500, 'custom-1'),
      ],
    );
    await _pump(tester, repo);

    expect(find.byKey(const Key('library-folder-custom-1')), findsOneWidget);
    expect(find.text('Mi biblioteca'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('library-folder-custom-1')));
    await tester.pumpAndSettle();

    expect(find.text('Mi lista / Marvel'), findsOneWidget);
    expect(find.byType(PosterCard), findsNWidgets(2));
    expect(find.text('Película'), findsOneWidget);
    expect(find.text('Serie'), findsOneWidget);

    await tester.tap(find.byKey(const Key('library-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('library-folder-custom-1')), findsOneWidget);
  });

  testWidgets('creates a folder with a chosen icon', (tester) async {
    final repo = _FakeLibraryRepository();
    await _pump(tester, repo);

    await tester.tap(find.byKey(const Key('library-new-folder')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-icon-travel')));
    await _saveFolder(tester, 'Viajes');

    expect(find.text('Viajes'), findsOneWidget);
    expect(repo._folders.single.name, 'Viajes');
    expect(repo._folders.single.icon, 'travel');
    expect(tester.takeException(), isNull);
  });

  testWidgets('rejects duplicate names and keeps the dialog open', (
    tester,
  ) async {
    final repo = _FakeLibraryRepository(
      folders: const [LibraryFolder(id: 'custom-1', name: 'Viajes')],
    );
    await _pump(tester, repo);

    await tester.tap(find.byKey(const Key('library-new-folder')));
    await tester.pumpAndSettle();
    await _saveFolder(tester, ' viajes ');

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Ya existe una carpeta con ese nombre.'), findsOneWidget);
    expect(repo._folders, hasLength(1));
  });

  testWidgets('renames a custom folder', (tester) async {
    final repo = _FakeLibraryRepository(
      folders: const [LibraryFolder(id: 'custom-1', name: 'Marvel')],
    );
    await _pump(tester, repo);

    await tester.tap(find.byKey(const Key('library-folder-rename-custom-1')));
    await tester.pumpAndSettle();
    await _saveFolder(tester, 'Marvel 2026');

    expect(find.text('Marvel 2026'), findsOneWidget);
    expect(repo._folders.single.name, 'Marvel 2026');
  });

  testWidgets('delete asks for confirmation and redistributes items', (
    tester,
  ) async {
    final repo = _FakeLibraryRepository(
      folders: const [LibraryFolder(id: 'custom-1', name: 'Marvel')],
      items: [
        _item(LibraryKind.movie, 2, 'custom-1'),
        _item(LibraryKind.series, 500, 'custom-1'),
      ],
    );
    await _pump(tester, repo);

    await tester.tap(find.byKey(const Key('library-folder-delete-custom-1')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.textContaining('volverán a Películas o Series'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('library-delete-confirm')));
    await tester.pumpAndSettle();

    expect(repo._folders, isEmpty);
    expect(repo._items.firstWhere((i) => i.kind == LibraryKind.movie).folderId,
        LibraryFolder.movies);
    expect(repo._items.firstWhere((i) => i.kind == LibraryKind.series).folderId,
        LibraryFolder.series);
  });

  testWidgets('shows a snackbar when the write fails', (tester) async {
    final repo = _FakeLibraryRepository()..failCreate = true;
    await _pump(tester, repo);

    await tester.tap(find.byKey(const Key('library-new-folder')));
    await tester.pumpAndSettle();
    await _saveFolder(tester, 'Viajes');

    expect(find.byType(SnackBar), findsOneWidget);
    expect(repo._folders, isEmpty);
  });

  testWidgets('narrow layout wraps cards instead of overflowing sideways', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _FakeLibraryRepository(
      folders: const [
        LibraryFolder(id: 'custom-1', name: 'Marvel'),
        LibraryFolder(id: 'custom-2', name: 'Viajes'),
      ],
    );
    await _pump(tester, repo);

    final movies = tester.getTopLeft(
      find.byKey(const Key('library-folder-movies')),
    );
    final series = tester.getTopLeft(
      find.byKey(const Key('library-folder-series')),
    );
    final custom = tester.getTopLeft(
      find.byKey(const Key('library-folder-custom-1')),
    );

    expect(series.dx, greaterThan(movies.dx));
    expect(series.dy, closeTo(movies.dy, 1));
    expect(custom.dy, greaterThan(movies.dy));
    expect(tester.takeException(), isNull);
  });
}
