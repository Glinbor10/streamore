import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/downloads/data/prefs_download_repository.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/player/domain/playback.dart';

void main() {
  late String? blob;
  late PrefsDownloadRepository repo;

  setUp(() {
    blob = null;
    repo = PrefsDownloadRepository(
      reader: () async => blob,
      writer: (v) async => blob = v,
    );
  });

  const movie = DownloadItem(
    kind: PlaybackKind.movie,
    id: 1,
    title: 'Sintel',
    extension: 'mp4',
  );

  test('empty at first', () async {
    expect(await repo.all(), isEmpty);
  });

  test('saves, replaces and removes', () async {
    await repo.save(movie);
    await repo.save(movie.copyWith(status: DownloadStatus.completed));
    final all = await repo.all();
    expect(all, hasLength(1));
    expect(all.single.status, DownloadStatus.completed);

    await repo.remove('movie:1');
    expect(await repo.all(), isEmpty);
  });

  test('clear empties it', () async {
    await repo.save(movie);
    await repo.clear();
    expect(await repo.all(), isEmpty);
  });

  test('corrupted data reads as empty', () async {
    blob = '{not json';
    expect(await repo.all(), isEmpty);
  });

  test('remembers that a cover was saved but not where it came from', () async {
    await repo.save(
      const DownloadItem(
        kind: PlaybackKind.movie,
        id: 2,
        title: 'Tears',
        extension: 'mp4',
        coverUrl: 'https://img/2.jpg',
        hasCover: true,
      ),
    );
    expect(blob, isNot(contains('img')));
    final back = (await repo.all()).single;
    expect(back.hasCover, isTrue);
    expect(back.coverUrl, isNull);
  });

  test('what is stored holds no URL', () async {
    await repo.save(movie);
    expect(blob, isNot(contains('http')));
  });
}
