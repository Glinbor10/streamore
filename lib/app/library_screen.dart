import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/library.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/features/catalog/presentation/catalog_widgets.dart';
import 'package:streamora/features/catalog/presentation/movie_detail_screen.dart';
import 'package:streamora/features/catalog/presentation/series_detail_screen.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/domain/library_repository.dart';
import 'package:streamora/shared/widgets/action_sheet.dart';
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
    LibraryFolder folder, {
    required bool isFirst,
    required bool isLast,
  }) => showActionSheet(
    context,
    title: folder.name,
    actions: [
      SheetAction(
        key: const Key('library-folder-rename'),
        icon: Icons.edit,
        label: 'Renombrar',
        onTap: () => unawaited(_renameFolder(folder)),
      ),
      SheetAction(
        key: const Key('library-folder-left'),
        icon: Icons.arrow_back,
        label: 'Mover a la izquierda',
        enabled: !isFirst,
        onTap: () =>
            unawaited(_changeFolder((r) => r.moveFolder(folder.id, -1))),
      ),
      SheetAction(
        key: const Key('library-folder-right'),
        icon: Icons.arrow_forward,
        label: 'Mover a la derecha',
        enabled: !isLast,
        onTap: () =>
            unawaited(_changeFolder((r) => r.moveFolder(folder.id, 1))),
      ),
      SheetAction(
        key: const Key('library-folder-delete'),
        icon: Icons.delete,
        label: 'Eliminar',
        destructive: true,
        onTap: () => unawaited(
          _changeFolder((r) async {
            await r.deleteFolder(folder.id);
            if (mounted) setState(() => _folderId = LibraryFolder.movies);
          }),
        ),
      ),
    ],
  );

  Future<void> _renameFolder(LibraryFolder folder) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _FolderNameDialog(
        title: 'Renombrar carpeta',
        confirmLabel: 'Guardar',
        initialName: folder.name,
      ),
    );
    if (name == null || name.isEmpty) return;
    await _changeFolder((r) => r.renameFolder(folder.id, name));
  }

  Future<void> _changeFolder(
    Future<void> Function(LibraryRepository repo) change,
  ) async {
    await change(ref.read(libraryRepositoryProvider));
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
                        : FilterChip(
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
                                folder,
                                isFirst: customFolders.first.id == folder.id,
                                isLast: customFolders.last.id == folder.id,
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
              // A custom folder can hold both kinds, so it offers both.
              actions: [
                if (widget.onExplore != null &&
                    selected != LibraryFolder.movies &&
                    selected != LibraryFolder.series)
                  OutlinedButton(
                    onPressed: () => widget.onExplore!(LibraryKind.series),
                    child: const Text('Explorar series'),
                  ),
              ],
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
                return PosterCard(
                  title: movie?.title ?? show!.title,
                  imageUrl: movie?.posterUrl ?? show?.coverUrl,
                  subtitle: item.kind == LibraryKind.movie
                      ? 'Película'
                      : 'Serie',
                  onTap: () => openItem(item),
                  onRemove: () => unawaited(_remove(item)),
                  removeKey: Key('library-remove-${item.key}'),
                  removeTooltip: 'Quitar de Mi lista',
                );
              },
            ),
          ),
      ],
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
