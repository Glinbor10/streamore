import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:streamora/features/player/data/prefs_watched_repository.dart';
import 'package:streamora/features/player/domain/watched_repository.dart';

/// Where watched markers are stored. Override in tests.
///
/// Lives in the app layer because both the player (which marks an item as
/// watched) and the catalog (which displays the marker) use it.
final watchedRepositoryProvider = Provider<WatchedRepository>(
  (ref) => PrefsWatchedRepository(),
);

/// Keys of movies and episodes marked as watched.
final watchedKeysProvider = FutureProvider<Set<String>>(
  (ref) => ref.watch(watchedRepositoryProvider).all(),
);
