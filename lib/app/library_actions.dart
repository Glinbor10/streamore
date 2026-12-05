import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:streamora/app/library.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/domain/library_repository.dart';
import 'package:streamora/features/library/domain/library_sort.dart';

/// Why a folder name cannot be used, or null when it is fine.
String? folderNameError(String name, {required Iterable<String> existing}) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return 'Escribe un nombre.';
  if (trimmed.length > 40) return 'Máximo 40 caracteres.';
  final lower = trimmed.toLowerCase();
  if (existing.any((other) => other.trim().toLowerCase() == lower)) {
    return 'Ya existe una carpeta con ese nombre.';
  }
  return null;
}

/// Writes to the local library and refreshes `libraryStateProvider`.
///
/// Every method returns whether the write succeeded, so the screen can show
/// a notice instead of silently ignoring a failure.
class LibraryActions {
  /// Creates the actions on top of the Riverpod `ref`.
  const new(this._ref);

  final Ref _ref;

  LibraryRepository get _repo => _ref.read(libraryRepositoryProvider);

  Future<bool> _run(Future<void> Function() write) async {
    try {
      await write();
      return true;
    } on Object {
      return false;
    } finally {
      _ref.invalidate(libraryStateProvider);
    }
  }

  /// Creates a folder named [name] and returns its id, or null on failure.
  Future<String?> createFolder(String name) async {
    final id = 'custom-${DateTime.now().microsecondsSinceEpoch}';
    final ok = await _run(
      () => _repo.createFolder(LibraryFolder(id: id, name: name.trim())),
    );
    return ok ? id : null;
  }

  /// Renames a user folder.
  Future<bool> renameFolder(String folderId, String name) =>
      _run(() => _repo.renameFolder(folderId, name));

  /// Moves a user folder [delta] places among the user folders.
  Future<bool> moveFolder(String folderId, int delta) =>
      _run(() => _repo.moveFolder(folderId, delta));

  /// Deletes a user folder; its items return to Movies or Series.
  Future<bool> deleteFolder(String folderId) =>
      _run(() => _repo.deleteFolder(folderId));

  /// Moves a saved item to another folder.
  Future<bool> moveItem(String key, String folderId) =>
      _run(() => _repo.move(key, folderId));

  /// Removes a saved item.
  Future<bool> removeItem(String key) => _run(() => _repo.remove(key));

  /// Saves [item] again (undo of a removal).
  Future<bool> restoreItem(LibraryItem item) => _run(() => _repo.add(item));

  /// Remembers the order of a folder.
  Future<bool> setSort(String folderId, LibrarySort sort) =>
      _run(() => _repo.setSort(folderId, sort));
}

/// Actions on the local library.
final libraryActionsProvider = Provider<LibraryActions>(LibraryActions.new);
