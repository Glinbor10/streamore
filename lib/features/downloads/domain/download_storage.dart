/// The folder where downloaded files live.
abstract interface class DownloadStorage {
  /// Full path of [fileName] inside the folder.
  Future<String> pathFor(String fileName);

  /// Whether [fileName] is there.
  Future<bool> exists(String fileName);

  /// Deletes [fileName] and any partial copy of it.
  Future<void> delete(String fileName);

  /// Deletes everything in the folder.
  Future<void> clear();
}
