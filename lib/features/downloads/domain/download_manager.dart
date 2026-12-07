import 'dart:async';

import 'package:streamora/features/downloads/domain/download_engine.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/downloads/domain/download_progress_notifier.dart';
import 'package:streamora/features/downloads/domain/download_repository.dart';
import 'package:streamora/features/downloads/domain/download_storage.dart';

/// Asks the catalog for the source URL of [item], or null if it is gone.
typedef DownloadUrlResolver = Future<String?> Function(DownloadItem item);

/// Saves the image at [url] into the file at [path]. Throws when it cannot.
typedef DownloadCoverFetcher = Future<void> Function(String url, String path);

/// Runs the downloads one at a time and keeps their records.
///
/// One at a time because the provider limits simultaneous connections and
/// watching a video already uses one. Source URLs are asked from
/// the resolver when a download starts and are never stored.
class DownloadManager {
  /// Creates the manager. Call `init` before using it.
  new({
    required this._repository,
    required this._engine,
    required this._storage,
    required this._resolveUrl,
    this._fetchCover,
    this._notifier,
  }) {
    _notifier?.onCancel = _cancelActive;
  }

  final DownloadRepository _repository;
  final DownloadEngine _engine;
  final DownloadStorage _storage;
  final DownloadUrlResolver _resolveUrl;
  final DownloadCoverFetcher? _fetchCover;
  final DownloadProgressNotifier? _notifier;

  final Map<String, DownloadItem> _items = {};
  final List<String> _queue = [];
  final StreamController<List<DownloadItem>> _changes =
      StreamController<List<DownloadItem>>.broadcast();

  String? _activeKey;
  DownloadCancelToken? _activeToken;
  bool _disposed = false;
  int? _shownPercent;
  int? _shownWaiting;

  /// Every item, in the order they were added.
  List<DownloadItem> get items => List.unmodifiable(_items.values);

  /// Emits the full list whenever something changes.
  Stream<List<DownloadItem>> get changes => _changes.stream;

  /// The item with [key], if any.
  DownloadItem? itemOf(String key) => _items[key];

  /// Loads the records. Whatever was running when the app closed is marked
  /// failed, because it is not resumed.
  Future<void> init() async {
    for (final item in await _repository.all()) {
      final interrupted =
          item.status == DownloadStatus.queued ||
          item.status == DownloadStatus.downloading;
      final restored = interrupted
          ? item.copyWith(status: DownloadStatus.failed)
          : item;
      _items[restored.key] = restored;
      if (interrupted) await _repository.save(restored);
    }
    _emit();
  }

  /// Adds [item] to the queue. Does nothing if it is already there.
  Future<void> enqueue(DownloadItem item) async {
    final existing = _items[item.key];
    if (existing != null && existing.status != DownloadStatus.failed) return;
    await _put(item.copyWith(status: DownloadStatus.queued, receivedBytes: 0));
    _queue.add(item.key);
    _refreshNotice();
    unawaited(_pump());
  }

  /// Runs a failed item again.
  Future<void> retry(String key) async {
    final item = _items[key];
    if (item == null || item.status != DownloadStatus.failed) return;
    await enqueue(item);
  }

  /// Cancels the item if it is running or waiting, deletes its file and
  /// forgets it.
  Future<void> remove(String key) async {
    final item = _items[key];
    if (item == null) return;
    _queue.remove(key);
    _refreshNotice();
    if (_activeKey == key) _activeToken?.cancel();
    _items.remove(key);
    await _repository.remove(key);
    await _storage.delete(item.fileName);
    await _storage.delete(item.coverFileName);
    _emit();
  }

  /// Path of the finished file of [key], or null when it is not downloaded or
  /// the file is gone.
  Future<String?> localPath(String key) async {
    final item = _items[key];
    if (item == null || item.status != DownloadStatus.completed) return null;
    if (!await _storage.exists(item.fileName)) return null;
    return await _storage.pathFor(item.fileName);
  }

  /// Path of the saved cover of [key], or null when it has none.
  Future<String?> coverPath(String key) async {
    final item = _items[key];
    if (item == null || !item.hasCover) return null;
    if (!await _storage.exists(item.coverFileName)) return null;
    return await _storage.pathFor(item.coverFileName);
  }

  /// Stops everything and deletes every file and record.
  Future<void> clear() async {
    _queue.clear();
    _activeToken?.cancel();
    _items.clear();
    await _repository.clear();
    await _storage.clear();
    unawaited(_hideNotice());
    _emit();
  }

  /// Stops the manager. Running work is cancelled.
  Future<void> dispose() async {
    _disposed = true;
    _notifier?.onCancel = null;
    _activeToken?.cancel();
    await _hideNotice();
    await _changes.close();
  }

  Future<void> _pump() async {
    if (_activeKey != null || _disposed) return;
    while (_queue.isNotEmpty) {
      final key = _queue.removeAt(0);
      final item = _items[key];
      if (item == null) continue;
      _activeKey = key;
      try {
        await _run(item);
      } finally {
        _activeKey = null;
        _activeToken = null;
      }
      if (_disposed) return;
    }
    await _hideNotice();
  }

  void _cancelActive() {
    final key = _activeKey;
    if (key != null) unawaited(remove(key));
  }

  Future<void> _run(DownloadItem item) async {
    final key = item.key;
    final token = _activeToken = DownloadCancelToken();
    await _put(item.copyWith(status: DownloadStatus.downloading));
    _shownPercent = null;
    _shownWaiting = null;
    // Not awaited: asking for the notification permission waits for the user.
    unawaited(_showNotice(item));
    await _saveCover(item);
    try {
      final url = await _resolveUrl(item);
      if (token.isCancelled) throw const DownloadCancelled();
      if (url == null || url.isEmpty) throw StateError('No source');
      final path = await _storage.pathFor(item.fileName);
      await _engine.download(
        url: url,
        path: path,
        cancel: token,
        onProgress: (received, total) {
          final current = _items[key];
          if (current == null || token.isCancelled) return;
          final updated = _items[key] = current.copyWith(
            receivedBytes: received,
            totalBytes: total,
          );
          _emit();
          unawaited(_showNotice(updated));
        },
      );
      if (token.isCancelled || !_items.containsKey(key)) {
        await _storage.delete(item.fileName);
        return;
      }
      final done = _items[key]!;
      await _put(
        done.copyWith(
          status: DownloadStatus.completed,
          totalBytes: done.totalBytes ?? done.receivedBytes,
        ),
      );
    } on Object {
      await _storage.delete(item.fileName);
      final current = _items[key];
      if (current != null && !token.isCancelled) {
        await _put(current.copyWith(status: DownloadStatus.failed));
      }
    }
  }

  /// Saves the cover of [item] when it has one to save. A failure only leaves
  /// the item without a picture, so it never stops the download.
  Future<void> _saveCover(DownloadItem item) async {
    final fetch = _fetchCover;
    final url = item.coverUrl;
    if (fetch == null || url == null || url.isEmpty) return;
    try {
      await fetch(url, await _storage.pathFor(item.coverFileName));
      final current = _items[item.key];
      if (current == null) {
        await _storage.delete(item.coverFileName);
      } else {
        await _put(current.copyWith(hasCover: true));
      }
    } on Object {
      await _storage.delete(item.coverFileName);
    }
  }

  /// Updates the notification of [item] when its percentage changed. A failure
  /// here must never stop a download.
  Future<void> _showNotice(DownloadItem item) async {
    final notifier = _notifier;
    if (notifier == null || _disposed) return;
    final total = item.totalBytes;
    final percent = total == null || total <= 0
        ? null
        : (item.receivedBytes * 100 ~/ total).clamp(0, 100);
    final waiting = _queue.length;
    if (percent != null &&
        percent == _shownPercent &&
        waiting == _shownWaiting) {
      return;
    }
    if (percent != null) _shownPercent = percent;
    _shownWaiting = waiting;
    try {
      await notifier.show(
        title: item.title,
        percent: percent,
        waiting: waiting,
      );
    } on Object {
      // No notification is better than no download.
    }
  }

  /// Shows again the item that runs, e.g. when the queue behind it changed.
  void _refreshNotice() {
    final active = _activeKey == null ? null : _items[_activeKey];
    if (active != null) unawaited(_showNotice(active));
  }

  Future<void> _hideNotice() async {
    try {
      await _notifier?.hide();
    } on Object {
      // Nothing to hide.
    }
  }

  Future<void> _put(DownloadItem item) async {
    _items[item.key] = item;
    await _repository.save(item);
    _emit();
  }

  void _emit() {
    if (!_disposed) _changes.add(items);
  }
}
