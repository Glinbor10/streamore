import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/library.dart';
import 'package:streamora/features/library/domain/library_item.dart';

/// Button that saves or unsaves a movie or series in the local library.
class LibraryToggleButton extends ConsumerWidget {
  /// Creates the button for an item of [kind] with [id].
  const new({required this.kind, required this.id, super.key});

  /// Type of the item.
  final LibraryKind kind;

  /// Identifier inside the current catalog.
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = LibraryItem.keyFor(kind, id);
    final saved =
        ref.watch(libraryStateProvider).value?.contains(key) ?? false;
    final repo = ref.read(libraryRepositoryProvider);

    Future<void> toggle() async {
      if (saved) {
        await repo.remove(key);
      } else {
        await repo.add(
          LibraryItem(
            key: key,
            kind: kind,
            id: id,
            folderId: LibraryFolder.defaultId(kind),
            addedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }
      ref.invalidate(libraryStateProvider);
    }

    return OutlinedButton.icon(
      key: Key('library-toggle-$kind-$id'),
      onPressed: () => unawaited(toggle()),
      icon: Icon(
        saved ? Icons.bookmark_added : Icons.bookmark_add_outlined,
      ),
      label: Text(saved ? 'In My list' : 'My list'),
    );
  }
}
