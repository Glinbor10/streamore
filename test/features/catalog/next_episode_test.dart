import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/catalog/domain/next_episode.dart';

Episode _ep(int id) =>
    Episode(id: id, season: 1, number: id, title: 'Episode $id');

void main() {
  final episodes = [_ep(1), _ep(2), _ep(3)];

  test('prefers the episode in progress', () {
    final next = nextEpisodeToPlay(
      episodes,
      isWatched: (e) => e.id == 1,
      inProgress: (e) => e.id == 3,
    );
    expect(next?.id, 3);
  });

  test('otherwise picks the first one not watched', () {
    final next = nextEpisodeToPlay(
      episodes,
      isWatched: (e) => e.id == 1,
      inProgress: (_) => false,
    );
    expect(next?.id, 2);
  });

  test('starts over when everything is watched', () {
    final next = nextEpisodeToPlay(
      episodes,
      isWatched: (_) => true,
      inProgress: (_) => false,
    );
    expect(next?.id, 1);
  });

  test('has nothing to play without episodes', () {
    expect(
      nextEpisodeToPlay(
        const [],
        isWatched: (_) => false,
        inProgress: (_) => false,
      ),
      isNull,
    );
  });
}
