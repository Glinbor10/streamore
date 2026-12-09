import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/downloads/domain/download_manager.dart';
import 'package:streamora/features/downloads/domain/download_progress_notifier.dart';
import 'package:streamora/features/player/domain/playback.dart';

import '../../../app/download_fakes.dart';

class _Notifier implements DownloadProgressNotifier {
  final List<String> calls = [];
  bool failing = false;
  Completer<void>? block;

  @override
  void Function()? onCancel;

  @override
  Future<void> show({
    required String title,
    required int? percent,
    required int waiting,
  }) async {
    calls.add('show $title $percent +$waiting');
    await block?.future;
    if (failing) throw StateError('no notification');
  }

  @override
  Future<void> hide() async => calls.add('hide');
}

DownloadItem _movie(int id) => DownloadItem(
  kind: PlaybackKind.movie,
  id: id,
  title: 'Movie $id',
  extension: 'mkv',
);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeDownloadStorage storage;
  late FakeDownloadEngine engine;
  late _Notifier notifier;
  late DownloadManager manager;

  setUp(() async {
    storage = FakeDownloadStorage();
    engine = FakeDownloadEngine(storage);
    notifier = _Notifier();
    manager = DownloadManager(
      repository: FakeDownloadRepository(),
      engine: engine,
      storage: storage,
      resolveUrl: (_) async => 'https://host/video',
      notifier: notifier,
    );
    await manager.init();
  });

  tearDown(() => manager.dispose());

  test(
    'shows the title when a download starts and hides it at the end',
    () async {
      await manager.enqueue(_movie(1));
      await _settle();
      expect(notifier.calls, ['show Movie 1 null +0']);

      engine.gates.single.complete();
      await _settle();
      expect(notifier.calls.last, 'hide');
    },
  );

  test('reports each new percentage once', () async {
    await manager.enqueue(_movie(1));
    await _settle();
    engine.progress.single(10, 200);
    engine.progress.single(11, 200);
    engine.progress.single(20, 200);
    await _settle();
    expect(notifier.calls, [
      'show Movie 1 null +0',
      'show Movie 1 5 +0',
      'show Movie 1 10 +0',
    ]);
    engine.gates.single.complete();
    await _settle();
  });

  test('keeps the notification between queued downloads', () async {
    await manager.enqueue(_movie(1));
    await manager.enqueue(_movie(2));
    await _settle();
    expect(notifier.calls.last, 'show Movie 1 null +1');

    engine.gates.first.complete();
    await _settle();
    expect(notifier.calls.where((c) => c == 'hide'), isEmpty);
    expect(notifier.calls.last, 'show Movie 2 null +0');

    engine.gates.last.complete();
    await _settle();
    expect(notifier.calls.last, 'hide');
  });

  test('the notification cancel button removes the active download', () async {
    await manager.enqueue(_movie(1));
    await _settle();

    notifier.onCancel!();
    await _settle();
    engine.gates.single.complete();
    await _settle();

    expect(manager.itemOf('movie:1'), isNull);
    expect(notifier.calls.last, 'hide');
  });

  test('a failed download still hides the notification', () async {
    await manager.enqueue(_movie(1));
    await _settle();
    engine.gates.single.completeError(StateError('boom'));
    await _settle();
    expect(manager.itemOf('movie:1')?.status, DownloadStatus.failed);
    expect(notifier.calls.last, 'hide');
  });

  test('clearing hides the notification', () async {
    await manager.enqueue(_movie(1));
    await _settle();
    await manager.clear();
    await _settle();
    expect(notifier.calls.last, 'hide');
  });

  test('a notification stuck on a permission dialog never holds back the '
      'download', () async {
    notifier.block = Completer<void>();
    await manager.enqueue(_movie(1));
    await _settle();
    expect(engine.gates, hasLength(1));
  });

  test('a notifier that throws never breaks the download', () async {
    notifier.failing = true;
    await manager.enqueue(_movie(1));
    await _settle();
    engine.gates.single.complete();
    await _settle();
    expect(manager.itemOf('movie:1')?.status, DownloadStatus.completed);
  });
}
