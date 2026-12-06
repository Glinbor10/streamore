import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/domain/library_sort.dart';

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

  /// Removes a user folder and returns its items to their default folder.
  Future<void> deleteFolder(String folderId);

  /// Renames a user folder. Blank names and built-in folders are ignored.
  Future<void> renameFolder(String folderId, String name);

  /// Moves a user folder [delta] places among the user folders.
  Future<void> moveFolder(String folderId, int delta);

  /// Order chosen for each folder. Folders absent from the map use
  /// [LibrarySort.recent].
  Future<Map<String, LibrarySort>> sorts();

  /// Remembers [sort] for [folderId]. Unknown folders are ignored, and
  /// [LibrarySort.recent] (the default) removes the entry.
  Future<void> setSort(String folderId, LibrarySort sort);

  /// Clears saved items and user folders, keeping the built-in folders.
  Future<void> clear();
}
