import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/downloads/domain/download_repository.dart';

/// Reads the stored JSON blob, or null when empty.
typedef BlobReader = Future<String?> Function();

/// Writes the JSON blob.
typedef BlobWriter = Future<void> Function(String value);

const _prefsKey = 'downloads';

Future<String?> _readPrefs() => SharedPreferencesAsync().getString(_prefsKey);

Future<void> _writePrefs(String value) =>
    SharedPreferencesAsync().setString(_prefsKey, value);

/// [DownloadRepository] storing one JSON list in shared preferences.
class PrefsDownloadRepository implements DownloadRepository {
  /// Creates the repository. Reader and writer are injectable for tests.
  new({BlobReader reader = _readPrefs, BlobWriter writer = _writePrefs})
    : _read = reader,
      _write = writer;

  final BlobReader _read;
  final BlobWriter _write;

  @override
  Future<List<DownloadItem>> all() async {
    final raw = await _read();
    if (raw == null || raw.isEmpty) return [];
    try {
      return [
        for (final item in jsonDecode(raw) as List<dynamic>)
          DownloadItem.fromJson(item as Map<String, dynamic>),
      ];
    } on Object {
      // Corrupted data must never break the app.
      return [];
    }
  }

  @override
  Future<void> save(DownloadItem item) async {
    final items = await all();
    final index = items.indexWhere((e) => e.key == item.key);
    if (index >= 0) {
      items[index] = item;
    } else {
      items.add(item);
    }
    await _persist(items);
  }

  @override
  Future<void> remove(String key) async {
    final items = (await all())..removeWhere((e) => e.key == key);
    await _persist(items);
  }

  @override
  Future<void> clear() => _persist(const []);

  Future<void> _persist(List<DownloadItem> items) =>
      _write(jsonEncode([for (final e in items) e.toJson()]));
}
