import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/downloads/domain/download_engine.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/downloads/domain/download_manager.dart';
import 'package:streamora/features/downloads/domain/download_repository.dart';
import 'package:streamora/features/downloads/domain/download_storage.dart';
import 'package:streamora/features/player/domain/playback.dart';

class _Repo implements DownloadRepository {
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

class _Storage implements DownloadStorage {
  final Set<String> files = {};
  bool cleared = false;

  @override
  Future<String> pathFor(String fileName) async => '/dl/$fileName';

  @override
  Future<bool> exists(String fileName) async => files.contains(fileName);

  @override
  Future<void> delete(String fileName) async => files.remove(fileName);

  @override
  Future<void> clear() async {
    cleared = true;
    files.clear();
  }
}

/// Engine whose downloads finish when the test says so.
class _Engine implements DownloadEngine {
  new(this.storage);

  final _Storage storage;
  final List<String> urls = [];
  final List<Completer<void>> gates = [];
  final List<void Function(int, int?)> progress = [];
  final List<DownloadCancelToken> tokens = [];

  @override
  Future<void> download({
    required String url,
    required String path,
    required void Function(int received, int? total) onProgress,
    required DownloadCancelToken cancel,
  }) async {
    urls.add(url);
    tokens.add(cancel);
    progress.add(onProgress);
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    if (cancel.isCancelled) throw const DownloadCancelled();
    storage.files.add(path.split('/').last);
  }
}

DownloadItem _movie(int id, {String ext = 'mkv'}) => DownloadItem(
  kind: PlaybackKind.movie,
  id: id,
  title: 'Movie $id',
  extension: ext,
);

extension on DownloadItem {
  DownloadItem withCoverUrl(String url) => DownloadItem(
    kind: kind,
    id: id,
    title: title,
    extension: extension,
    coverUrl: url,
  );
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _Repo repo;
  late _Storage storage;
  late _Engine engine;
  late DownloadManager manager;

  setUp(() async {
    repo = _Repo();
    storage = _Storage();
    engine = _Engine(storage);
    manager = DownloadManager(
      repository: repo,
      engine: engine,
      storage: storage,
      resolveUrl: (item) async => 'https://host/${item.key}',
    );
    await manager.init();
  });

  tearDown(() => manager.dispose());

  group('covers', () {
    late List<String> fetched;
    late DownloadManager withCovers;
    var failCover = false;

    setUp(() async {
      fetched = [];
      failCover = false;
      withCovers = DownloadManager(
        repository: repo,
        engine: engine,
        storage: storage,
        resolveUrl: (item) async => 'https://host/${item.key}',
        fetchCover: (url, path) async {
          fetched.add(url);
          if (failCover) throw Exception('offline');
          storage.files.add(path.split('/').last);
        },
      );
      await withCovers.init();
    });

    tearDown(() => withCovers.dispose());

    test('the cover is saved before the video and recorded', () async {
      await withCovers.enqueue(_movie(1).withCoverUrl('https://img/1.jpg'));
      await _settle();
      expect(fetched, ['https://img/1.jpg']);
      expect(storage.files, contains('movie_1.cover'));
      expect(withCovers.itemOf('movie:1')!.hasCover, isTrue);
      expect(await withCovers.coverPath('movie:1'), '/dl/movie_1.cover');
    });

    test('a cover that cannot be saved does not fail the download', () async {
      failCover = true;
      await withCovers.enqueue(_movie(1).withCoverUrl('https://img/1.jpg'));
      await _settle();
      expect(withCovers.itemOf('movie:1')!.status, DownloadStatus.downloading);
      expect(withCovers.itemOf('movie:1')!.hasCover, isFalse);
      expect(await withCovers.coverPath('movie:1'), isNull);
    });

    test('an item without a cover URL fetches nothing', () async {
      await withCovers.enqueue(_movie(1));
      await _settle();
      expect(fetched, isEmpty);
    });

    test('removing an item deletes its cover too', () async {
      await withCovers.enqueue(_movie(1).withCoverUrl('https://img/1.jpg'));
      await _settle();
      engine.gates.single.complete();
      await _settle();
      expect(storage.files, containsAll(['movie_1.mkv', 'movie_1.cover']));

      await withCovers.remove('movie:1');
      expect(storage.files, isEmpty);
    });
  });

  test('a download runs and ends as completed with a local path', () async {
    await manager.enqueue(_movie(1));
    await _settle();
    expect(manager.itemOf('movie:1')!.status, DownloadStatus.downloading);
    expect(engine.urls, ['https://host/movie:1']);

    engine.progress.single(50, 200);
    expect(manager.itemOf('movie:1')!.receivedBytes, 50);
    expect(manager.itemOf('movie:1')!.totalBytes, 200);

    engine.gates.single.complete();
    await _settle();
    expect(manager.itemOf('movie:1')!.status, DownloadStatus.completed);
    expect(await manager.localPath('movie:1'), '/dl/movie_1.mkv');
  });

  test('only one download runs at a time and the rest wait in order', () async {
    await manager.enqueue(_movie(1));
    await manager.enqueue(_movie(2));
    await manager.enqueue(_movie(3));
    await _settle();

    expect(engine.urls, ['https://host/movie:1']);
    expect(manager.itemOf('movie:2')!.status, DownloadStatus.queued);

    engine.gates[0].complete();
    await _settle();
    expect(engine.urls, ['https://host/movie:1', 'https://host/movie:2']);
    expect(manager.itemOf('movie:3')!.status, DownloadStatus.queued);
  });

  test('enqueueing the same item twice does nothing', () async {
    await manager.enqueue(_movie(1));
    await manager.enqueue(_movie(1));
    await _settle();
    expect(engine.urls, hasLength(1));
    expect(manager.items, hasLength(1));
  });

  test('a failed download is marked failed and the queue moves on', () async {
    await manager.enqueue(_movie(1));
    await manager.enqueue(_movie(2));
    await _settle();

    engine.gates[0].completeError(Exception('network'));
    await _settle();

    expect(manager.itemOf('movie:1')!.status, DownloadStatus.failed);
    expect(engine.urls, hasLength(2));
  });

  test('a URL that cannot be resolved fails the item', () async {
    final m = DownloadManager(
      repository: repo,
      engine: engine,
      storage: storage,
      resolveUrl: (_) async => null,
    );
    await m.init();
    await m.enqueue(_movie(9));
    await _settle();
    expect(m.itemOf('movie:9')!.status, DownloadStatus.failed);
    expect(engine.urls, isEmpty);
    await m.dispose();
  });

  test('retry runs a failed item again', () async {
    await manager.enqueue(_movie(1));
    await _settle();
    engine.gates[0].completeError(Exception('network'));
    await _settle();

    await manager.retry('movie:1');
    await _settle();
    expect(manager.itemOf('movie:1')!.status, DownloadStatus.downloading);
    expect(engine.urls, hasLength(2));
  });

  test(
    'cancelling the active download removes it and starts the next',
    () async {
      await manager.enqueue(_movie(1));
      await manager.enqueue(_movie(2));
      await _settle();

      await manager.remove('movie:1');
      expect(engine.tokens[0].isCancelled, isTrue);
      engine.gates[0].complete();
      await _settle();

      expect(manager.itemOf('movie:1'), isNull);
      expect(repo.stored.containsKey('movie:1'), isFalse);
      expect(engine.urls, hasLength(2));
    },
  );

  test('removing a queued item just drops it', () async {
    await manager.enqueue(_movie(1));
    await manager.enqueue(_movie(2));
    await _settle();

    await manager.remove('movie:2');
    engine.gates[0].complete();
    await _settle();

    expect(engine.urls, hasLength(1));
    expect(manager.itemOf('movie:2'), isNull);
  });

  test('removing a completed item deletes its file', () async {
    await manager.enqueue(_movie(1));
    await _settle();
    engine.gates[0].complete();
    await _settle();
    expect(storage.files, contains('movie_1.mkv'));

    await manager.remove('movie:1');
    expect(storage.files, isEmpty);
    expect(manager.itemOf('movie:1'), isNull);
  });

  test('on start, interrupted downloads become failed', () async {
    repo.stored['movie:5'] = _movie(5)
        .copyWith(status: DownloadStatus.downloading, receivedBytes: 10);
    repo.stored['movie:6'] = _movie(6).copyWith(status: DownloadStatus.queued);
    repo.stored['movie:7'] = _movie(7)
        .copyWith(status: DownloadStatus.completed);
    final fresh = DownloadManager(
      repository: repo,
      engine: engine,
      storage: storage,
      resolveUrl: (_) async => 'u',
    );
    await fresh.init();

    expect(fresh.itemOf('movie:5')!.status, DownloadStatus.failed);
    expect(fresh.itemOf('movie:6')!.status, DownloadStatus.failed);
    expect(fresh.itemOf('movie:7')!.status, DownloadStatus.completed);
    expect(engine.urls, isEmpty);
    await fresh.dispose();
  });

  test('a completed item whose file vanished is not playable', () async {
    repo.stored['movie:7'] = _movie(7)
        .copyWith(status: DownloadStatus.completed);
    final fresh = DownloadManager(
      repository: repo,
      engine: engine,
      storage: storage,
      resolveUrl: (_) async => 'u',
    );
    await fresh.init();
    expect(await fresh.localPath('movie:7'), isNull);
    await fresh.dispose();
  });

  test(
    'clear cancels the active download and wipes files and records',
    () async {
      await manager.enqueue(_movie(1));
      await manager.enqueue(_movie(2));
      await _settle();

      await manager.clear();
      expect(engine.tokens[0].isCancelled, isTrue);
      engine.gates[0].complete();
      await _settle();

      expect(manager.items, isEmpty);
      expect(repo.stored, isEmpty);
      expect(storage.cleared, isTrue);
      expect(engine.urls, hasLength(1));
    },
  );

  test('the change stream announces updates', () async {
    final seen = <int>[];
    final sub = manager.changes.listen((items) => seen.add(items.length));
    await manager.enqueue(_movie(1));
    await _settle();
    await sub.cancel();
    expect(seen, isNotEmpty);
    expect(seen.last, 1);
  });

  test('items never carry a URL', () {
    expect(_movie(1).toJson().toString(), isNot(contains('http')));
  });
}
