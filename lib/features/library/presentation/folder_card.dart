import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/presentation/library_icons.dart';
import 'package:streamora/features/library/presentation/library_media.dart';
import 'package:streamora/shared/theme/app_theme.dart';
import 'package:streamora/shared/widgets/artwork.dart';

const _coverHeight = 112.0;

/// A large library folder tile with a four-poster mosaic and a count badge.
class FolderCard extends StatelessWidget {
  /// Creates a folder tile.
  const new({
    required this.folder,
    required this.count,
    required this.covers,
    required this.onTap,
    this.onRename,
    this.onDelete,
    this.width = 160,
    super.key,
  });

  /// Folder shown by this tile.
  final LibraryFolder folder;

  /// Number of saved titles in the folder.
  final int count;

  /// Covers of the newest titles, already resolved from the catalog.
  final List<LibraryCover> covers;

  /// Opens the folder.
  final VoidCallback onTap;

  /// Renames a custom folder; null for built-in folders.
  final VoidCallback? onRename;

  /// Deletes a custom folder; null for built-in folders.
  final VoidCallback? onDelete;

  /// Tile width, adapted by the caller.
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('library-folder-${folder.id}'),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Cover(folder: folder, covers: covers, count: count),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 4),
                child: Text(
                  folder.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (onRename != null || onDelete != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onRename != null)
                      IconButton(
                        key: Key('library-folder-rename-${folder.id}'),
                        tooltip: 'Renombrar carpeta',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: onRename,
                      ),
                    if (onDelete != null)
                      IconButton(
                        key: Key('library-folder-delete-${folder.id}'),
                        tooltip: 'Borrar carpeta',
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: onDelete,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const new({required this.folder, required this.covers, required this.count});

  final LibraryFolder folder;
  final List<LibraryCover> covers;
  final int count;

  @override
  Widget build(BuildContext context) {
    final visible = covers.take(4).toList();
    return Stack(
      children: [
        SizedBox(
          height: _coverHeight,
          child: visible.isEmpty
              ? ColoredBox(
                  color: AppColors.surfaceHigh,
                  child: Center(
                    child: Icon(
                      libraryIconData(folder.icon),
                      size: 44,
                      color: AppColors.accent,
                    ),
                  ),
                )
              : Row(
                  children: [
                    for (var column = 0; column < 2; column++)
                      Expanded(
                        child: Column(
                          children: [
                            for (var row = 0; row < 2; row++)
                              Expanded(
                                child: _cell(visible, column * 2 + row),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        if (visible.isNotEmpty && folder.icon != null)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.85),
                shape: BoxShape.circle,
              ),
              child: Icon(
                libraryIconData(folder.icon),
                size: 16,
                color: AppColors.accent,
              ),
            ),
          ),
        Positioned(
          left: 6,
          bottom: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.background.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _cell(List<LibraryCover> covers, int index) {
    if (index >= covers.length) {
      return const ColoredBox(color: AppColors.surfaceHigh);
    }
    final cover = covers[index];
    return Artwork(
      title: cover.title,
      imageUrl: cover.imageUrl,
      showTitle: false,
    );
  }
}

/// Tile that starts folder creation.
class FolderCreateCard extends StatelessWidget {
  /// Creates the add-folder tile.
  const new({required this.onTap, this.width = 160, super.key});

  /// Starts the create dialog.
  final VoidCallback onTap;

  /// Tile width, adapted by the caller.
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: OutlinedButton(
      key: const Key('library-new-folder-card'),
      style: OutlinedButton.styleFrom(
        minimumSize: Size(width, 160),
        side: const BorderSide(color: AppColors.accent),
      ),
      onPressed: onTap,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.add, color: AppColors.accent),
          SizedBox(height: 8),
          Text('Nueva carpeta'),
        ],
      ),
    ),
  );
}
