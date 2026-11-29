import 'package:streamora/features/library/domain/library_item.dart';

/// Maximum number of user-created folders kept in the local blob.
const maxLibraryFolders = 100;

/// Local storage of the user's library and its folders.
abstract interface class LibraryRepository {
  /// All saved items, newest first.
  Future<List<LibraryItem>> all();

  /// Built-in folders followed by user-created folders.
  Future<List<LibraryFolder>> folders();

  /// Whether [key] is saved.
  Future<bool> contains(String key);

  /// Saves [item], replacing any previous entry with the same key.
  Future<void> add(LibraryItem item);

  /// Removes the item stored under [key].
  Future<void> remove(String key);

  /// Moves [key] to [folderId], if that folder exists.
  Future<void> move(String key, String folderId);

  /// Creates a user folder.
  Future<void> createFolder(LibraryFolder folder);

  /// Renames a user folder, keeping its items and icon.
  Future<void> renameFolder(String folderId, String name);

  /// Removes a user folder and returns its items to their default folder.
  Future<void> deleteFolder(String folderId);

  /// Clears saved items and user folders, keeping the built-in folders.
  Future<void> clear();
}
