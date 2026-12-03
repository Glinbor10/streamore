import 'dart:io';

import 'package:flutter/gestures.dart';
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
  Future<void> renameFolder(String folderId, String name) async {
    final i = _folders.indexWhere((f) => f.id == folderId);
    if (i < 0 || _folders[i].isDefault || name.trim().isEmpty) return;
    _folders[i] = LibraryFolder(id: folderId, name: name.trim());
  }

  @override
  Future<void> moveFolder(String folderId, int delta) async {
    final from = _folders.indexWhere((f) => f.id == folderId);
    final to = from + delta;
    if (from < 2 || to < 2 || to >= _folders.length) return;
    _folders.insert(to, _folders.removeAt(from));
  }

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

  Future<_Repo> pumpLibrary(
    WidgetTester tester, {
    List<String> folderIds = const [],
    bool withItem = false,
    ValueChanged<LibraryKind>? onExplore,
  }) async {
    final demo = DemoCatalogRepository(
      () => Future.value(File('assets/demo/demo.json').readAsStringSync()),
    );
    final repo = _Repo();
    for (final id in folderIds) {
      await repo.createFolder(LibraryFolder(id: id, name: 'Folder $id'));
    }
    if (withItem) {
      final movie = (await demo.movies()).first;
      await repo.add(
        LibraryItem(
          key: LibraryItem.keyFor(LibraryKind.movie, movie.id),
          kind: LibraryKind.movie,
          id: movie.id,
          folderId: LibraryFolder.movies,
          addedAtMs: 1,
        ),
      );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryRepositoryProvider.overrideWithValue(repo),
          catalogRepositoryProvider.overrideWithValue(demo),
        ],
        child: MaterialApp(
          home: Scaffold(body: LibraryScreen(onExplore: onExplore)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  Finder folderMenu(String id) => find.descendant(
    of: find.byKey(Key('library-folder-$id')),
    matching: find.byIcon(Icons.more_vert),
  );

  Future<void> choose(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('a custom folder can be renamed from its menu', (tester) async {
    final repo = await pumpLibrary(tester, folderIds: ['a']);

    await tester.tap(folderMenu('a'));
    await tester.pumpAndSettle();
    await choose(tester, 'library-folder-rename');
    await tester.enterText(
      find.byKey(const Key('library-folder-name')),
      'Cine',
    );
    await tester.tap(find.byKey(const Key('library-folder-save')));
    await tester.pumpAndSettle();

    expect(find.text('Cine'), findsOneWidget);
    expect((await repo.folders()).last.name, 'Cine');
  });

  testWidgets('a custom folder moves left and right from its menu', (
    tester,
  ) async {
    final repo = await pumpLibrary(tester, folderIds: ['a', 'b']);

    await tester.tap(folderMenu('b'));
    await tester.pumpAndSettle();
    await choose(tester, 'library-folder-left');
    expect((await repo.folders()).map((f) => f.id), [
      'movies',
      'series',
      'b',
      'a',
    ]);

    await tester.tap(folderMenu('b'));
    await tester.pumpAndSettle();
    await choose(tester, 'library-folder-right');
    expect((await repo.folders()).map((f) => f.id), [
      'movies',
      'series',
      'a',
      'b',
    ]);
  });

  testWidgets('the first folder cannot move left nor the last move right', (
    tester,
  ) async {
    await pumpLibrary(tester, folderIds: ['a', 'b']);

    bool enabled(String key) =>
        tester.widget<PopupMenuItem<void>>(find.byKey(Key(key))).enabled;

    await tester.tap(folderMenu('a'));
    await tester.pumpAndSettle();
    expect(enabled('library-folder-left'), isFalse);
    expect(enabled('library-folder-right'), isTrue);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.tap(folderMenu('b'));
    await tester.pumpAndSettle();
    expect(enabled('library-folder-left'), isTrue);
    expect(enabled('library-folder-right'), isFalse);
  });

  testWidgets('a custom folder can still be deleted from its menu', (
    tester,
  ) async {
    final repo = await pumpLibrary(tester, folderIds: ['a']);

    await tester.tap(folderMenu('a'));
    await tester.pumpAndSettle();
    await choose(tester, 'library-folder-delete');

    expect((await repo.folders()).map((f) => f.id), ['movies', 'series']);
  });

  testWidgets('the remove button is always shown without a mouse', (
    tester,
  ) async {
    final repo = await pumpLibrary(tester, withItem: true);
    final key = Key('library-remove-${(await repo.all()).first.key}');

    expect(find.byKey(key), findsOneWidget);
    expect(
      tester
          .widget<IgnorePointer>(
            find
                .ancestor(
                  of: find.byKey(key),
                  matching: find.byType(IgnorePointer),
                )
                .first,
          )
          .ignoring,
      isFalse,
    );
  });

  testWidgets('with a mouse the remove button appears only on hover', (
    tester,
  ) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(1, 1));
    addTearDown(mouse.removePointer);
    final repo = await pumpLibrary(tester, withItem: true);
    final key = Key('library-remove-${(await repo.all()).first.key}');

    double opacity() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byKey(key),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;

    expect(opacity(), 0);

    await mouse.moveTo(tester.getCenter(find.byType(PosterCard)));
    await tester.pumpAndSettle();
    expect(opacity(), 1);

    await mouse.moveTo(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(opacity(), 0);
  });

  testWidgets('an empty folder offers to explore titles', (tester) async {
    LibraryKind? explored;
    await pumpLibrary(tester, onExplore: (kind) => explored = kind);

    expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
    await tester.tap(find.text('Explorar películas'));
    expect(explored, LibraryKind.movie);

    await tester.tap(find.byKey(const Key('library-folder-series')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar series'));
    expect(explored, LibraryKind.series);
  });
}
