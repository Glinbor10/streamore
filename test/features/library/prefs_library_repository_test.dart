import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/library/data/prefs_library_repository.dart';
import 'package:streamora/features/library/domain/library_item.dart';

void main() {
  late String? blob;
  late PrefsLibraryRepository repo;

  setUp(() {
    blob = null;
    repo = PrefsLibraryRepository(
      reader: () async => blob,
      writer: (value) async => blob = value,
    );
  });

  LibraryItem item({
    int id = 1,
    LibraryKind kind = LibraryKind.movie,
    String folderId = LibraryFolder.movies,
  }) =>
      LibraryItem(
        key: LibraryItem.keyFor(kind, id),
        kind: kind,
        id: id,
        folderId: folderId,
        addedAtMs: 100 + id,
      );

  test('built-in folders come first', () async {
    final folders = await repo.folders();
    expect(
      folders.map((f) => f.id),
      [LibraryFolder.movies, LibraryFolder.series],
    );
  });

  test('saving, replacing, moving and removing items', () async {
    await repo.add(item());
    await repo.add(
      item(
        id: 2,
        kind: LibraryKind.series,
        folderId: LibraryFolder.series,
      ),
    );
    expect((await repo.all()).map((i) => i.key), ['series:2', 'movie:1']);
    expect(await repo.contains('movie:1'), isTrue);

    await repo.add(item(folderId: 'unknown-folder'));
    expect(
      (await repo.all()).firstWhere((i) => i.key == 'movie:1').folderId,
      LibraryFolder.movies,
    );

    await repo.move('movie:1', LibraryFolder.movies);
    expect(
      (await repo.all()).firstWhere((i) => i.key == 'movie:1').folderId,
      LibraryFolder.movies,
    );

    await repo.remove('movie:1');
    expect(await repo.contains('movie:1'), isFalse);
  });

  test('custom folders return their items to defaults when deleted', () async {
    await repo.createFolder(
      const LibraryFolder(id: 'custom-1', name: 'Favourites'),
    );
    await repo.add(item(folderId: 'custom-1'));
    await repo.add(
      item(id: 3, kind: LibraryKind.series, folderId: 'custom-1'),
    );

    expect(
      (await repo.folders()).map((f) => f.id),
      contains('custom-1'),
    );
    expect(
      (await repo.all()).where((i) => i.folderId == 'custom-1'),
      hasLength(2),
    );

    await repo.deleteFolder('custom-1');
    expect(
      (await repo.folders()).map((f) => f.id),
      isNot(contains('custom-1')),
    );
    final remaining = await repo.all();
    expect(
      remaining.firstWhere((i) => i.key == 'movie:1').folderId,
      LibraryFolder.movies,
    );
    expect(
      remaining.firstWhere((i) => i.key == 'series:3').folderId,
      LibraryFolder.series,
    );
  });

  test('built-in folders cannot be deleted', () async {
    await repo.add(item());
    await repo.deleteFolder(LibraryFolder.movies);
    expect(await repo.contains('movie:1'), isTrue);
    expect((await repo.all()).first.folderId, LibraryFolder.movies);
  });

  test('stored blob has identifiers, names and timestamps only', () async {
    await repo.createFolder(
      const LibraryFolder(id: 'custom-1', name: 'Favourites'),
    );
    await repo.add(item(folderId: 'custom-1'));

    final decoded = jsonDecode(blob!) as Map<String, dynamic>;
    expect(decoded['folders'], [
      {'id': 'custom-1', 'name': 'Favourites'},
    ]);
    expect(decoded['items'], [
      {
        'key': 'movie:1',
        'kind': 'movie',
        'id': 1,
        'folderId': 'custom-1',
        'addedAtMs': 101,
      },
    ]);
    expect(blob, isNot(contains('http')));
    expect(blob, isNot(contains('password')));
  });

  test('corrupted stored data is ignored', () async {
    blob = '{not json';
    expect(await repo.all(), isEmpty);
    expect(await repo.folders(), hasLength(2));
  });

  test('clear removes items and custom folders', () async {
    await repo.createFolder(
      const LibraryFolder(id: 'custom-1', name: 'Favourites'),
    );
    await repo.add(item(folderId: 'custom-1'));
    await repo.clear();

    expect(await repo.all(), isEmpty);
    expect(await repo.folders(), hasLength(2));
  });

  group('custom folders', () {
    Future<void> create(List<String> ids) async {
      for (final id in ids) {
        await repo.createFolder(LibraryFolder(id: id, name: 'Folder $id'));
      }
    }

    Future<List<String>> order() async => [
      for (final f in await repo.folders()) f.id,
    ];

    test('renaming keeps the id and order and trims the name', () async {
      await create(['a', 'b']);
      await repo.renameFolder('a', '  Marvel  ');

      final folders = await repo.folders();
      expect(folders.map((f) => f.id), ['movies', 'series', 'a', 'b']);
      expect(folders[2].name, 'Marvel');
    });

    test(
      'renaming ignores blank names, built-in and unknown folders',
      () async {
        await create(['a']);
        await repo.renameFolder('a', '   ');
        await repo.renameFolder(LibraryFolder.movies, 'Cine');
        await repo.renameFolder('missing', 'Nada');

        final folders = await repo.folders();
        expect(
          folders[0].name,
          LibraryFolder.defaultFor(LibraryKind.movie).name,
        );
        expect(folders[2].name, 'Folder a');
      },
    );

    test('moving swaps a folder with its neighbour', () async {
      await create(['a', 'b', 'c']);

      await repo.moveFolder('c', -1);
      expect(await order(), ['movies', 'series', 'a', 'c', 'b']);

      await repo.moveFolder('a', 1);
      expect(await order(), ['movies', 'series', 'c', 'a', 'b']);
    });

    test('moving past the ends or an unknown folder changes nothing', () async {
      await create(['a', 'b']);

      await repo.moveFolder('a', -1);
      await repo.moveFolder('b', 1);
      await repo.moveFolder('missing', 1);
      await repo.moveFolder(LibraryFolder.series, 1);

      expect(await order(), ['movies', 'series', 'a', 'b']);
    });
  });
}
