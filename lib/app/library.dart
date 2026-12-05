import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:streamora/features/library/data/prefs_library_repository.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/domain/library_repository.dart';

/// Where the local library is stored. Override in tests.
///
/// Lives in the app layer because the catalog detail screens save items and
/// the library screen displays them.
final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => PrefsLibraryRepository(),
);

/// Folders and saved items of the current session.
final libraryStateProvider = FutureProvider<LibraryState>((ref) async {
  final repo = ref.watch(libraryRepositoryProvider);
  return LibraryState(
    folders: await repo.folders(),
    items: await repo.all(),
    sorts: await repo.sorts(),
  );
});
