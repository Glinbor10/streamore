import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/app/session_cleanup.dart';
import 'package:streamora/app/watched.dart';
import 'package:streamora/features/auth/data/xtream_auth_repository.dart';
import 'package:streamora/features/auth/domain/credential_store.dart';
import 'package:streamora/features/auth/domain/credentials.dart';
import 'package:streamora/features/auth/presentation/auth_providers.dart';
import 'package:streamora/features/player/data/prefs_progress_repository.dart';
import 'package:streamora/features/player/domain/playback.dart';
import 'package:streamora/features/player/domain/watched_repository.dart';
import 'package:streamora/features/player/presentation/player_providers.dart';

import '../features/auth/fakes.dart';

class _ThrowingStore implements CredentialStore {
  @override
  Future<Credentials?> read() async => null;

  @override
  Future<void> write(Credentials credentials) async {}

  @override
  Future<void> clear() async => throw StateError('keystore unavailable');
}

class _FakeWatchedRepository implements WatchedRepository {
  final Set<String> _keys = {'episode:1'};
  int clears = 0;

  @override
  Future<Set<String>> all() async => _keys;

  @override
  Future<bool> isWatched(String key) async => _keys.contains(key);

  @override
  Future<void> setWatched(String key, bool watched) async {
    if (watched) {
      _keys.add(key);
    } else {
      _keys.remove(key);
    }
  }

  @override
  Future<void> clear() async {
    clears++;
    _keys.clear();
  }
}

WatchProgress _entry() => const WatchProgress(
  key: 'movie:1',
  kind: PlaybackKind.movie,
  id: 1,
  title: 'T',
  positionMs: 60000,
  durationMs: 600000,
  updatedAtMs: 1,
);

void main() {
  late String? blob;
  late PrefsProgressRepository progress;
  late _FakeWatchedRepository watched;
  late int cacheClears;

  setUp(() async {
    blob = null;
    watched = _FakeWatchedRepository();
    cacheClears = 0;
    progress = PrefsProgressRepository(
      reader: () async => blob,
      writer: (v) async => blob = v,
    );
    await progress.save(_entry());
  });

  ProviderContainer containerWith(CredentialStore store) {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          XtreamAuthRepository(store: store, checker: (_) async {}),
        ),
        progressRepositoryProvider.overrideWithValue(progress),
        watchedRepositoryProvider.overrideWithValue(watched),
        imageCacheClearerProvider.overrideWithValue(() async => cacheClears++),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('sign out removes credentials, progress, watched markers and artwork',
      () async {
    final store = FakeCredentialStore()
      ..stored = const Credentials(
        server: 'http://fake.test',
        username: 'user',
        password: 'pass',
      );
    final container = containerWith(store);
    await container.read(authControllerProvider.future);

    await signOut(container);

    expect(store.stored, isNull);
    expect(await progress.all(), isEmpty);
    expect(await watched.all(), isEmpty);
    expect(watched.clears, 1);
    expect(cacheClears, 1);
    expect(container.read(authControllerProvider).value, isNull);
  });

  test(
    'a failing credential delete aborts the cleanup (fails closed)',
    () async {
      final container = containerWith(_ThrowingStore());
      await container.read(authControllerProvider.future);

      await expectLater(signOut(container), throwsStateError);

      expect(await progress.all(), isNotEmpty);
      expect(await watched.all(), isNotEmpty);
      expect(watched.clears, 0);
      expect(cacheClears, 0);
    },
  );
}
