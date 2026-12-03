import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/library.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/features/catalog/presentation/catalog_widgets.dart';
import 'package:streamora/features/catalog/presentation/movie_detail_screen.dart';
import 'package:streamora/features/catalog/presentation/series_detail_screen.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/shared/widgets/cards.dart';
import 'package:streamora/shared/widgets/layout.dart';
import 'package:streamora/shared/widgets/undo_snackbar.dart';

/// Local library: built-in Movies and Series folders first, then user folders.
class LibraryScreen extends ConsumerStatefulWidget {
  /// Creates the library screen. With [onExplore] an empty folder offers a
  /// way to browse titles.
  const new({this.onExplore, super.key});

  /// Called with the kind of title to browse from an empty folder.
  final ValueChanged<LibraryKind>? onExplore;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _folderId = LibraryFolder.movies;

  Future<void> _createFolder(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _FolderNameDialog(),
    );
    if (name == null || name.isEmpty) return;
    try {
      await ref
          .read(libraryRepositoryProvider)
          .createFolder(
            LibraryFolder(
              id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
              name: name,
            ),
          );
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo crear la carpeta.')),
      );
      return;
    }
    ref.invalidate(libraryStateProvider);
  }

  Future<void> _openFolderMenu(
    BuildContext chipContext,
    LibraryFolder folder, {
    required bool isFirst,
    required bool isLast,
  }) async {
    final box = chipContext.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(chipContext).context.findRenderObject()! as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(Offset.zero, ancestor: overlay),
        box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );
    final action = await showMenu<_FolderAction>(
      context: chipContext,
      position: position,
      items: [
        const PopupMenuItem(
          key: Key('library-folder-rename'),
          value: _FolderAction.rename,
          child: Text('Renombrar'),
        ),
        PopupMenuItem(
          key: const Key('library-folder-left'),
          value: _FolderAction.left,
          enabled: !isFirst,
          child: const Text('Mover a la izquierda'),
        ),
        PopupMenuItem(
          key: const Key('library-folder-right'),
          value: _FolderAction.right,
          enabled: !isLast,
          child: const Text('Mover a la derecha'),
        ),
        const PopupMenuItem(
          key: Key('library-folder-delete'),
          value: _FolderAction.delete,
          child: Text('Eliminar'),
        ),
      ],
    );
    if (action == null || !mounted) return;
    final repo = ref.read(libraryRepositoryProvider);
    switch (action) {
      case _FolderAction.rename:
        final name = await showDialog<String>(
          context: context,
          builder: (_) => _FolderNameDialog(
            title: 'Renombrar carpeta',
            confirmLabel: 'Guardar',
            initialName: folder.name,
          ),
        );
        if (name == null || name.isEmpty) return;
        await repo.renameFolder(folder.id, name);
      case _FolderAction.left:
        await repo.moveFolder(folder.id, -1);
      case _FolderAction.right:
        await repo.moveFolder(folder.id, 1);
      case _FolderAction.delete:
        await repo.deleteFolder(folder.id);
        if (mounted) setState(() => _folderId = LibraryFolder.movies);
    }
    ref.invalidate(libraryStateProvider);
  }

  Future<void> _remove(LibraryItem item) async {
    final repo = ref.read(libraryRepositoryProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    await repo.remove(item.key);
    ref.invalidate(libraryStateProvider);
    showUndoSnackBar(
      messenger,
      message: 'Quitado de Mi lista',
      onUndo: () async {
        await repo.add(item);
        ref.invalidate(libraryStateProvider);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(libraryStateProvider).value;
    final folders =
        state?.folders ??
        [
          LibraryFolder.defaultFor(LibraryKind.movie),
          LibraryFolder.defaultFor(LibraryKind.series),
        ];
    final selected = state != null && state.hasFolder(_folderId)
        ? _folderId
        : LibraryFolder.movies;
    final items = state?.inFolder(selected) ?? const <LibraryItem>[];
    final customFolders = [
      for (final folder in folders)
        if (!folder.isDefault) folder,
    ];

    final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
    final series = ref.watch(seriesListProvider).value ?? const <Series>[];
    final movieById = <int, Movie>{for (final movie in movies) movie.id: movie};
    final seriesById = <int, Series>{for (final show in series) show.id: show};

    void openItem(LibraryItem item) {
      final movie = item.kind == LibraryKind.movie ? movieById[item.id] : null;
      final show = item.kind == LibraryKind.series ? seriesById[item.id] : null;
      if (movie != null) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MovieDetailScreen(movie: movie),
          ),
        );
      } else if (show != null) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SeriesDetailScreen(series: show),
          ),
        );
      }
    }

    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: TopPad()),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Text(
                  'Mi lista',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                IconButton(
                  key: const Key('library-new-folder'),
                  tooltip: 'Nueva carpeta',
                  icon: const Icon(Icons.create_new_folder_outlined),
                  onPressed: () => unawaited(_createFolder(context)),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final folder in folders)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: folder.isDefault
                        ? ChoiceChip(
                            key: Key('library-folder-${folder.id}'),
                            label: Text(folder.name),
                            selected: folder.id == selected,
                            showCheckmark: false,
                            onSelected: (_) =>
                                setState(() => _folderId = folder.id),
                          )
                        : Builder(
                            builder: (chipContext) => FilterChip(
                              key: Key('library-folder-${folder.id}'),
                              label: Text(folder.name),
                              selected: folder.id == selected,
                              showCheckmark: false,
                              onSelected: (_) =>
                                  setState(() => _folderId = folder.id),
                              deleteIcon: const Icon(Icons.more_vert, size: 18),
                              deleteButtonTooltipMessage:
                                  'Opciones de la carpeta',
                              onDeleted: () => unawaited(
                                _openFolderMenu(
                                  chipContext,
                                  folder,
                                  isFirst: customFolders.first.id == folder.id,
                                  isLast: customFolders.last.id == folder.id,
                                ),
                              ),
                            ),
                          ),
                  ),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyView(
              icon: Icons.bookmark_border,
              message:
                  'Aún no hay nada guardado aquí. Usa «Mi lista» en un título.',
              actionLabel: selected == LibraryFolder.series
                  ? 'Explorar series'
                  : 'Explorar películas',
              onAction: widget.onExplore == null
                  ? null
                  : () => widget.onExplore!(
                      selected == LibraryFolder.series
                          ? LibraryKind.series
                          : LibraryKind.movie,
                    ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, shellBottomPadding),
            sliver: SliverGrid.builder(
              gridDelegate: posterGridDelegateFor(context),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final movie = item.kind == LibraryKind.movie
                    ? movieById[item.id]
                    : null;
                final show = item.kind == LibraryKind.series
                    ? seriesById[item.id]
                    : null;
                if (movie == null && show == null) {
                  return const SizedBox.shrink();
                }
                return _RemovablePoster(
                  removeKey: Key('library-remove-${item.key}'),
                  onRemove: () => unawaited(_remove(item)),
                  poster: PosterCard(
                    title: movie?.title ?? show!.title,
                    imageUrl: movie?.posterUrl ?? show?.coverUrl,
                    subtitle: item.kind == LibraryKind.movie
                        ? 'Película'
                        : 'Serie',
                    onTap: () => openItem(item),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

enum _FolderAction { rename, left, right, delete }

/// A poster with its remove button.
///
/// With a mouse the button shows only on hover or keyboard focus; on touch
/// there is no hover, so it stays visible.
class _RemovablePoster extends StatefulWidget {
  const new({
    required this.poster,
    required this.removeKey,
    required this.onRemove,
  });

  final Widget poster;
  final Key removeKey;
  final VoidCallback onRemove;

  @override
  State<_RemovablePoster> createState() => _RemovablePosterState();
}

class _RemovablePosterState extends State<_RemovablePoster> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final visible =
        !RendererBinding.instance.mouseTracker.mouseIsConnected ||
        _hovered ||
        _focused;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: Stack(
          children: [
            widget.poster,
            Positioned(
              right: 4,
              top: 4,
              child: IgnorePointer(
                key: const Key('library-remove-guard'),
                ignoring: !visible,
                child: AnimatedOpacity(
                  opacity: visible ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: IconButton.filledTonal(
                      key: widget.removeKey,
                      tooltip: 'Quitar de Mi lista',
                      icon: const Icon(Icons.bookmark_remove, size: 18),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints.tight(const Size(40, 40)),
                      onPressed: widget.onRemove,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderNameDialog extends StatefulWidget {
  const new({
    this.title = 'Nueva carpeta',
    this.confirmLabel = 'Crear',
    this.initialName = '',
  });

  final String title;
  final String confirmLabel;
  final String initialName;

  @override
  State<_FolderNameDialog> createState() => _FolderNameDialogState();
}

class _FolderNameDialogState extends State<_FolderNameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      key: const Key('library-folder-name'),
      controller: _controller,
      decoration: const InputDecoration(hintText: 'Nombre de la carpeta'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        key: const Key('library-folder-save'),
        onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
        child: Text(widget.confirmLabel),
      ),
    ],
  );
}
