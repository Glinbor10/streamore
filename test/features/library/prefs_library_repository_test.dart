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

  test('folder icon is stored and old blobs stay readable', () async {
    await repo.createFolder(
      const LibraryFolder(id: 'custom-1', name: 'Marvel', icon: 'bolt'),
    );

    expect((await repo.folders()).last.icon, 'bolt');
    expect((jsonDecode(blob!) as Map<String, dynamic>)['folders'], [
      {'id': 'custom-1', 'name': 'Marvel', 'icon': 'bolt'},
    ]);

    blob = jsonEncode(<String, Object?>{
      'folders': [
        {'id': 'custom-old', 'name': 'Old'},
      ],
      'items': const [],
    });
    expect((await repo.folders()).last.icon, isNull);
  });

  test('renaming keeps items and rejects invalid names', () async {
    await repo.createFolder(
      const LibraryFolder(id: 'custom-1', name: 'First'),
    );
    await repo.createFolder(
      const LibraryFolder(id: 'custom-2', name: 'Second'),
    );
    await repo.add(item(folderId: 'custom-1'));

    await repo.renameFolder('custom-1', ' Renamed ');
    expect(
      (await repo.folders()).firstWhere((f) => f.id == 'custom-1').name,
      'Renamed',
    );
    expect((await repo.all()).single.folderId, 'custom-1');

    await repo.renameFolder('custom-1', 'second');
    expect(
      (await repo.folders()).firstWhere((f) => f.id == 'custom-1').name,
      'Renamed',
    );
    await repo.renameFolder(LibraryFolder.movies, 'Other');
    expect((await repo.folders()).first.name, 'Películas');
  });

  test('duplicate folder names are rejected', () async {
    await repo.createFolder(
      const LibraryFolder(id: 'custom-1', name: 'Viajes'),
    );
    await repo.createFolder(
      const LibraryFolder(id: 'custom-2', name: ' viajes '),
    );

    expect((await repo.folders()).where((f) => !f.isDefault), hasLength(1));
  });
}
