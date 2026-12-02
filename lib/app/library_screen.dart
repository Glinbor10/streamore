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
import 'package:streamora/shared/widgets/cards.dart';
import 'package:streamora/shared/widgets/layout.dart';

/// Local library: built-in Movies and Series folders first, then user folders.
class LibraryScreen extends ConsumerStatefulWidget {
  /// Creates the library screen.
  const new({super.key});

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

  Future<void> _remove(LibraryItem item) async {
    final repo = ref.read(libraryRepositoryProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    await repo.remove(item.key);
    ref.invalidate(libraryStateProvider);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Quitado de Mi lista'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () async {
              await repo.add(item);
              ref.invalidate(libraryStateProvider);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(libraryStateProvider).value;
    final repo = ref.read(libraryRepositoryProvider);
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
                            onDeleted: () => unawaited(
                              repo.deleteFolder(folder.id).then((_) {
                                ref.invalidate(libraryStateProvider);
                                setState(
                                  () => _folderId = LibraryFolder.movies,
                                );
                              }),
                            ),
                          ),
                  ),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyView(
              message:
                  'Aún no hay nada guardado aquí. Usa «Mi lista» en un título.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, shellBottomPadding),
            sliver: SliverGrid.builder(
              gridDelegate: posterGridDelegate,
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
                return Stack(
                  children: [
                    PosterCard(
                      title: movie?.title ?? show!.title,
                      imageUrl: movie?.posterUrl ?? show?.coverUrl,
                      subtitle: item.kind == LibraryKind.movie
                          ? 'Película'
                          : 'Serie',
                      onTap: () => openItem(item),
                    ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: IconButton.filledTonal(
                          key: Key('library-remove-${item.key}'),
                          tooltip: 'Quitar de Mi lista',
                          icon: const Icon(Icons.bookmark_remove, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints.tight(const Size(40, 40)),
                          onPressed: () => unawaited(_remove(item)),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }
}

class _FolderNameDialog extends StatefulWidget {
  const new();

  @override
  State<_FolderNameDialog> createState() => _FolderNameDialogState();
}

class _FolderNameDialogState extends State<_FolderNameDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Nueva carpeta'),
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
        child: const Text('Crear'),
      ),
    ],
  );
}
