import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/player/domain/media_sources.dart';
import 'package:streamora/features/player/domain/playback.dart';

PlaybackTarget _t(PlaybackKind kind, int id) =>
    PlaybackTarget(kind: kind, id: id, title: 'T$id', url: 'http://h/$id.mp4');

void main() {
  test(
    'uses the downloaded file when there is one, the URL otherwise',
    () async {
      final queue = [_t(PlaybackKind.episode, 1), _t(PlaybackKind.episode, 2)];

      final sources = await mediaSources(
        queue,
        (key) async => key == 'episode:2' ? '/dl/episode_2.mp4' : null,
      );

      expect(sources, ['http://h/1.mp4', '/dl/episode_2.mp4']);
    },
  );

  test('live channels always use their URL', () async {
    final sources = await mediaSources([
      _t(PlaybackKind.live, 1),
    ], (_) async => '/should/not/be/used');

    expect(sources, ['http://h/1.mp4']);
  });

  test('a lookup that fails falls back to the URL', () async {
    final sources = await mediaSources([
      _t(PlaybackKind.movie, 1),
    ], (_) async => throw StateError('disk'));

    expect(sources, ['http://h/1.mp4']);
  });
}
