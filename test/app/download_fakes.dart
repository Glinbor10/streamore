import 'dart:async';

import 'package:streamora/features/downloads/domain/download_engine.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/downloads/domain/download_manager.dart';
import 'package:streamora/features/downloads/domain/download_repository.dart';
import 'package:streamora/features/downloads/domain/download_storage.dart';

/// In-memory records.
class FakeDownloadRepository implements DownloadRepository {
  final Map<String, DownloadItem> stored = {};

  @override
  Future<List<DownloadItem>> all() async => stored.values.toList();

  @override
  Future<void> save(DownloadItem item) async => stored[item.key] = item;

  @override
  Future<void> remove(String key) async => stored.remove(key);

  @override
  Future<void> clear() async => stored.clear();
}

/// In-memory folder.
class FakeDownloadStorage implements DownloadStorage {
  final Set<String> files = {};

  @override
  Future<String> pathFor(String fileName) async => '/dl/$fileName';

  @override
  Future<bool> exists(String fileName) async => files.contains(fileName);

  @override
  Future<void> delete(String fileName) async => files.remove(fileName);

  @override
  Future<void> clear() async => files.clear();
}

/// Engine whose downloads finish or fail when the test says so.
class FakeDownloadEngine implements DownloadEngine {
  new(this.storage);

  final FakeDownloadStorage storage;
  final List<Completer<void>> gates = [];
  final List<void Function(int, int?)> progress = [];

  @override
  Future<void> download({
    required String url,
    required String path,
    required void Function(int received, int? total) onProgress,
    required DownloadCancelToken cancel,
  }) async {
    final gate = Completer<void>();
    gates.add(gate);
    progress.add(onProgress);
    await gate.future;
    if (cancel.isCancelled) throw const DownloadCancelled();
    storage.files.add(path.split('/').last);
  }
}

/// A manager wired to fakes.
class FakeDownloads {
  new() {
    engine = FakeDownloadEngine(storage);
    manager = DownloadManager(
      repository: repository,
      engine: engine,
      storage: storage,
      resolveUrl: (_) async => 'https://host/video',
      fetchCover: (_, path) async => storage.files.add(path.split('/').last),
    );
  }

  final FakeDownloadRepository repository = FakeDownloadRepository();
  final FakeDownloadStorage storage = FakeDownloadStorage();
  late final FakeDownloadEngine engine;
  late final DownloadManager manager;
}
