import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/player/data/prefs_watched_repository.dart';

void main() {
  late String? blob;
  late PrefsWatchedRepository repo;

  setUp(() {
    blob = null;
    repo = PrefsWatchedRepository(
      reader: () async => blob,
      writer: (value) async => blob = value,
    );
  });

  test('marking, unmarking and clearing watched keys', () async {
    await repo.setWatched('episode:1', true);
    await repo.setWatched('movie:2', true);

    expect(await repo.all(), {'episode:1', 'movie:2'});
    expect(await repo.isWatched('episode:1'), isTrue);

    await repo.setWatched('episode:1', false);
    expect(await repo.isWatched('episode:1'), isFalse);

    await repo.clear();
    expect(await repo.all(), isEmpty);
  });

  test('stored blob contains identifiers only', () async {
    await repo.setWatched('episode:42', true);

    final decoded = jsonDecode(blob!) as List<dynamic>;
    expect(decoded, ['episode:42']);
    expect(blob, isNot(contains('http')));
    expect(blob, isNot(contains('password')));
  });

  test('corrupted stored data is ignored', () async {
    blob = '{not json';
    expect(await repo.all(), isEmpty);
  });
}
