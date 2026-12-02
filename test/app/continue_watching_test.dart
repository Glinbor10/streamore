import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/app/continue_watching.dart';
import 'package:streamora/features/player/domain/playback.dart';

WatchProgress _progress(PlaybackKind kind, int id) => WatchProgress(
  key: '${kind.name}:$id',
  kind: kind,
  id: id,
  title: 'Title $id',
  positionMs: 100,
  durationMs: 1000,
  updatedAtMs: id,
);

void main() {
  final entries = [
    _progress(PlaybackKind.movie, 7),
    _progress(PlaybackKind.episode, 7),
    _progress(PlaybackKind.live, 7),
  ];

  test('movies tab only shows movies, even with a matching episode id', () {
    final shown = continueWatchingFor(entries, PlaybackKind.movie);
    expect(shown, hasLength(1));
    expect(shown.single.kind, PlaybackKind.movie);
    expect(shown.single.id, 7);
  });

  test('series tab only shows episodes', () {
    final shown = continueWatchingFor(entries, PlaybackKind.episode);
    expect(shown, hasLength(1));
    expect(shown.single.kind, PlaybackKind.episode);
  });

  test('null kind keeps the previous all-kinds behaviour', () {
    expect(continueWatchingFor(entries, null), hasLength(3));
  });

  group('one entry per series', () {
    WatchProgress episode(int id, int seriesId, int updatedAtMs) =>
        WatchProgress(
          key: 'episode:$id',
          kind: PlaybackKind.episode,
          id: id,
          title: 'Series $seriesId',
          seriesId: seriesId,
          positionMs: 100,
          durationMs: 1000,
          updatedAtMs: updatedAtMs,
        );

    test('keeps only the most recent episode of each series', () {
      final shown = continueWatchingFor([
        episode(1, 10, 100),
        episode(2, 10, 300),
        episode(3, 20, 200),
      ], PlaybackKind.episode);

      expect(shown.map((p) => p.id), [2, 3]);
    });

    test('orders the result by most recent first', () {
      final shown = continueWatchingFor([
        episode(1, 10, 100),
        episode(3, 20, 200),
      ], null);

      expect(shown.map((p) => p.id), [3, 1]);
    });

    test('does not merge movies or episodes without a series', () {
      const noSeries = WatchProgress(
        key: 'episode:9',
        kind: PlaybackKind.episode,
        id: 9,
        title: 'Orphan',
        positionMs: 100,
        durationMs: 1000,
        updatedAtMs: 5,
      );
      final shown = continueWatchingFor([
        _progress(PlaybackKind.movie, 1),
        _progress(PlaybackKind.movie, 2),
        noSeries,
        episode(4, 10, 50),
      ], null);

      expect(shown, hasLength(4));
    });

    test('removing a series clears the progress of all its episodes', () {
      final all = [
        episode(1, 10, 100),
        episode(2, 10, 300),
        episode(3, 20, 200),
        _progress(PlaybackKind.movie, 2),
      ];

      expect(progressKeysToClear(all, all[1]), ['episode:1', 'episode:2']);
      expect(progressKeysToClear(all, all[3]), ['movie:2']);
    });
  });
}
