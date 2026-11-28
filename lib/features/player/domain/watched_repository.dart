/// Local storage of watched markers for movies and episodes.
abstract interface class WatchedRepository {
  /// All watched keys.
  Future<Set<String>> all();

  /// Whether [key] is marked as watched.
  Future<bool> isWatched(String key);

  /// Marks [key] as watched when [watched] is true, otherwise clears it.
  Future<void> setWatched(String key, bool watched);

  /// Deletes every marker.
  Future<void> clear();
}
