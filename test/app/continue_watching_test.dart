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
}
