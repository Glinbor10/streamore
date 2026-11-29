import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:streamora/app/library.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/domain/library_repository.dart';

/// A validation or write failure surfaced by the library UI.
class LibraryActionException implements Exception {
  /// Creates an exception with a user-facing message.
  const new(this.message);

  /// Message safe to show in a snackbar or dialog.
  final String message;

  @override
  String toString() => message;
}

/// Owns every write to the local library and its validation.
class LibraryController extends Notifier<Null> {
  @override
  Null build() => null;

  LibraryRepository _repository() => ref.read(libraryRepositoryProvider);

  String _clean(String name, List<LibraryFolder> folders, {String? ignoreId}) {
    final clean = name.trim();
    if (clean.isEmpty) {
      throw const LibraryActionException('Escribe un nombre para la carpeta.');
    }
    if (folders.any(
      (f) =>
          f.id != ignoreId && f.name.toLowerCase() == clean.toLowerCase(),
    )) {
      throw const LibraryActionException(
        'Ya existe una carpeta con ese nombre.',
      );
    }
    return clean;
  }

  /// Creates a custom folder and returns it.
  Future<LibraryFolder> createFolder(String name, String? icon) async {
    final repo = _repository();
    final folders = await repo.folders();
    final clean = _clean(name, folders);
    final custom = folders.where((f) => !f.isDefault).length;
    if (custom >= maxLibraryFolders) {
      throw const LibraryActionException(
        'No se pueden crear más de 100 carpetas.',
      );
    }
    final folder = LibraryFolder(
      id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
      name: clean,
      icon: icon,
    );
    await repo.createFolder(folder);
    ref.invalidate(libraryStateProvider);
    return folder;
  }

  /// Renames a custom folder without changing its items or icon.
  Future<void> renameFolder(String id, String name) async {
    final repo = _repository();
    if (id == LibraryFolder.movies || id == LibraryFolder.series) {
      throw const LibraryActionException(
        'Las carpetas fijas no se pueden renombrar.',
      );
    }
    final folders = await repo.folders();
    final clean = _clean(name, folders, ignoreId: id);
    await repo.renameFolder(id, clean);
    ref.invalidate(libraryStateProvider);
  }

  /// Deletes a custom folder; its items return to their default folder.
  Future<void> deleteFolder(String id) async {
    final repo = _repository();
    if (id == LibraryFolder.movies || id == LibraryFolder.series) {
      throw const LibraryActionException(
        'Las carpetas fijas no se pueden borrar.',
      );
    }
    await repo.deleteFolder(id);
    ref.invalidate(libraryStateProvider);
  }

  /// Removes one saved title.
  Future<void> removeItem(String key) async {
    final repo = _repository();
    await repo.remove(key);
    ref.invalidate(libraryStateProvider);
  }

  /// Moves one saved title to [folderId]. Used by the next phase.
  Future<void> moveItem(String key, String folderId) async {
    final repo = _repository();
    await repo.move(key, folderId);
    ref.invalidate(libraryStateProvider);
  }
}

/// Provides the library controller.
final libraryControllerProvider =
    NotifierProvider<LibraryController, Null>(LibraryController.new);
