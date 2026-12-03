import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/domain/library_repository.dart';

/// Reads the stored JSON blob, or null when empty.
typedef LibraryBlobReader = Future<String?> Function();

/// Writes the JSON blob.
typedef LibraryBlobWriter = Future<void> Function(String value);

const _prefsKey = 'local_library_v1';
const _maxItems = 2000;
const _maxFolders = 100;

Future<String?> _readPrefs() => SharedPreferencesAsync().getString(_prefsKey);

Future<void> _writePrefs(String value) =>
    SharedPreferencesAsync().setString(_prefsKey, value);

/// Decoded contents of the stored blob.
class _LibraryData {
  /// Creates data with optional custom folders and items.
  const new({this.folders = const [], this.items = const []});

  /// User-created folders.
  final List<LibraryFolder> folders;

  /// Saved items.
  final List<LibraryItem> items;
}

/// [LibraryRepository] storing one JSON blob in shared preferences.
///
/// Only local identifiers are persisted: no title, URL, credential or other
/// provider metadata. Reader and writer are injectable for tests.
class PrefsLibraryRepository implements LibraryRepository {
  /// Creates the repository.
  new({
    LibraryBlobReader reader = _readPrefs,
    LibraryBlobWriter writer = _writePrefs,
  }) : _read = reader,
       _write = writer;

  final LibraryBlobReader _read;
  final LibraryBlobWriter _write;

  Future<_LibraryData> _load() async {
    final raw = await _read();
    if (raw == null || raw.isEmpty) return const _LibraryData();
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final folders = (decoded['folders'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LibraryFolder.fromJson)
          .whereType<LibraryFolder>()
          .toList();
      final items = (decoded['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LibraryItem.fromJson)
          .whereType<LibraryItem>()
          .toList();
      return _LibraryData(folders: folders, items: items);
    } on Object {
      // Corrupted data must never break the app.
      return const _LibraryData();
    }
  }

  Future<void> _save(_LibraryData data) => _write(
    jsonEncode(<String, Object?>{
      'folders': [
        for (final folder in data.folders.take(_maxFolders)) folder.toJson(),
      ],
      'items': [
        for (final item in data.items.take(_maxItems)) item.toJson(),
      ],
    }),
  );

  @override
  Future<List<LibraryItem>> all() async {
    final items = (await _load()).items.toList()
      ..sort((a, b) => b.addedAtMs.compareTo(a.addedAtMs));
    return items;
  }

  @override
  Future<List<LibraryFolder>> folders() async {
    final custom = (await _load()).folders;
    return <LibraryFolder>[
      LibraryFolder.defaultFor(LibraryKind.movie),
      LibraryFolder.defaultFor(LibraryKind.series),
      ...custom,
    ];
  }

  @override
  Future<bool> contains(String key) async =>
      (await _load()).items.any((item) => item.key == key);

  @override
  Future<void> add(LibraryItem item) async {
    final data = await _load();
    final valid = <String>{
      LibraryFolder.movies,
      LibraryFolder.series,
      for (final folder in data.folders) folder.id,
    };
    final stored = LibraryItem(
      key: item.key,
      kind: item.kind,
      id: item.id,
      folderId: valid.contains(item.folderId)
          ? item.folderId
          : LibraryFolder.defaultId(item.kind),
      addedAtMs: item.addedAtMs,
    );
    final items = data.items.where((i) => i.key != stored.key).toList()
      ..insert(0, stored);
    await _save(_LibraryData(folders: data.folders, items: items));
  }

  @override
  Future<void> remove(String key) async {
    final data = await _load();
    await _save(
      _LibraryData(
        folders: data.folders,
        items: data.items.where((item) => item.key != key).toList(),
      ),
    );
  }

  @override
  Future<void> move(String key, String folderId) async {
    final data = await _load();
    final valid = <String>{
      LibraryFolder.movies,
      LibraryFolder.series,
      for (final folder in data.folders) folder.id,
    };
    if (!valid.contains(folderId)) return;
    await _save(
      _LibraryData(
        folders: data.folders,
        items: [
          for (final item in data.items)
            if (item.key == key)
              LibraryItem(
                key: item.key,
                kind: item.kind,
                id: item.id,
                folderId: folderId,
                addedAtMs: item.addedAtMs,
              )
            else
              item,
        ],
      ),
    );
  }

  @override
  Future<void> createFolder(LibraryFolder folder) async {
    if (folder.isDefault || folder.id.isEmpty || folder.name.isEmpty) return;
    final data = await _load();
    if (data.folders.any((f) => f.id == folder.id)) return;
    await _save(
      _LibraryData(
        folders: [...data.folders, folder],
        items: data.items,
      ),
    );
  }

  @override
  Future<void> deleteFolder(String folderId) async {
    if (folderId == LibraryFolder.movies ||
        folderId == LibraryFolder.series) {
      return;
    }
    final data = await _load();
    await _save(
      _LibraryData(
        folders: data.folders.where((f) => f.id != folderId).toList(),
        items: [
          for (final item in data.items)
            if (item.folderId == folderId)
              LibraryItem(
                key: item.key,
                kind: item.kind,
                id: item.id,
                folderId: LibraryFolder.defaultId(item.kind),
                addedAtMs: item.addedAtMs,
              )
            else
              item,
        ],
      ),
    );
  }

  @override
  Future<void> renameFolder(String folderId, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final data = await _load();
    if (!data.folders.any((f) => f.id == folderId)) return;
    await _save(
      _LibraryData(
        folders: [
          for (final folder in data.folders)
            if (folder.id == folderId)
              LibraryFolder(id: folder.id, name: trimmed)
            else
              folder,
        ],
        items: data.items,
      ),
    );
  }

  @override
  Future<void> moveFolder(String folderId, int delta) async {
    final data = await _load();
    final from = data.folders.indexWhere((f) => f.id == folderId);
    final to = from + delta;
    if (from < 0 || to < 0 || to >= data.folders.length) return;
    final folders = data.folders.toList();
    folders.insert(to, folders.removeAt(from));
    await _save(_LibraryData(folders: folders, items: data.items));
  }

  @override
  Future<void> clear() => _save(const _LibraryData());
}
