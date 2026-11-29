import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/library.dart';
import 'package:streamora/app/library_media.dart';
import 'package:streamora/features/catalog/presentation/catalog_widgets.dart';
import 'package:streamora/features/catalog/presentation/movie_detail_screen.dart';
import 'package:streamora/features/catalog/presentation/series_detail_screen.dart';
import 'package:streamora/features/library/domain/library_item.dart';
import 'package:streamora/features/library/presentation/folder_card.dart';
import 'package:streamora/features/library/presentation/library_controller.dart';
import 'package:streamora/features/library/presentation/library_icons.dart';
import 'package:streamora/features/library/presentation/library_media.dart';
import 'package:streamora/shared/theme/app_theme.dart';
import 'package:streamora/shared/widgets/cards.dart';
import 'package:streamora/shared/widgets/layout.dart';

typedef _FolderInput = ({String name, String? icon});

/// Local library: a folder overview that drills down into a mixed poster grid.
class LibraryScreen extends ConsumerStatefulWidget {
  /// Creates the library screen.
  const new({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String? _activeFolderId;

  void _backToOverview() => setState(() => _activeFolderId = null);

  Future<_FolderInput?> _folderDialog(
    BuildContext context, {
    required List<String> existingNames,
    LibraryFolder? folder,
  }) =>
      showDialog<_FolderInput>(
        context: context,
        builder: (_) => _FolderDialog(
          folder: folder,
          existingNames: existingNames,
        ),
      );

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createFolder(List<LibraryFolder> folders) async {
    final input = await _folderDialog(
      context,
      existingNames: [for (final folder in folders) folder.name],
    );
    if (input == null) return;
    try {
      await ref
          .read(libraryControllerProvider.notifier)
          .createFolder(input.name, input.icon);
    } on LibraryActionException catch (error) {
      _showError(error.message);
    } on Object {
      _showError('No se pudo crear la carpeta.');
    }
  }

  Future<void> _renameFolder(
    LibraryFolder folder,
    List<LibraryFolder> folders,
  ) async {
    final input = await _folderDialog(
      context,
      folder: folder,
      existingNames: [for (final item in folders) item.name],
    );
    if (input == null) return;
    try {
      await ref
          .read(libraryControllerProvider.notifier)
          .renameFolder(folder.id, input.name);
    } on LibraryActionException catch (error) {
      _showError(error.message);
    } on Object {
      _showError('No se pudo renombrar la carpeta.');
    }
  }

  Future<void> _deleteFolder(LibraryFolder folder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Borrar carpeta'),
        content: Text(
          '¿Borrar «${folder.name}»? Sus títulos volverán a Películas o Series '
          'según su tipo.',
        ),
        actions: [
          TextButton(
            key: const Key('library-delete-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('library-delete-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(libraryControllerProvider.notifier)
          .deleteFolder(folder.id);
      if (_activeFolderId == folder.id) _backToOverview();
    } on LibraryActionException catch (error) {
      _showError(error.message);
    } on Object {
      _showError('No se pudo borrar la carpeta.');
    }
  }

  Future<void> _removeItem(LibraryItem item) async {
    try {
      await ref.read(libraryControllerProvider.notifier).removeItem(item.key);
    } on Object {
      _showError('No se pudo quitar el título de la biblioteca.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(libraryStateProvider);
    final media = ref.watch(libraryMediaIndexProvider);
    final content = asyncState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => ErrorView(
        message: 'No se pudo cargar la biblioteca.',
        onRetry: () => ref.invalidate(libraryStateProvider),
      ),
      data: (state) => _dataContent(context, state, media),
    );
    if (_activeFolderId == null) return content;
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToOverview();
      },
      child: content,
    );
  }

  Widget _dataContent(
    BuildContext context,
    LibraryState state,
    LibraryMediaIndex media,
  ) {
    final activeId = _activeFolderId;
    if (activeId == null || !state.hasFolder(activeId)) {
      return _overview(context, state, media);
    }
    final folder = state.folders.firstWhere((item) => item.id == activeId);
    return _folderDetail(context, state, media, folder);
  }

  Widget _overview(
    BuildContext context,
    LibraryState state,
    LibraryMediaIndex media,
  ) {
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: TopPad()),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mi biblioteca',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.folders.length} carpetas · '
                        '${state.items.length} títulos',
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('library-new-folder'),
                  tooltip: 'Nueva carpeta',
                  icon: const Icon(Icons.create_new_folder_outlined),
                  onPressed: () => unawaited(_createFolder(state.folders)),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= desktopBreakpoint;
              final width = wide ? 180.0 : 150.0;
              final cards = <Widget>[
                for (final folder in state.folders)
                  FolderCard(
                    folder: folder,
                    count: state.inFolder(folder.id).length,
                    covers: _covers(state, media, folder.id),
                    width: width,
                    onTap: () => setState(() => _activeFolderId = folder.id),
                    onRename: folder.isDefault
                        ? null
                        : () => unawaited(
                            _renameFolder(folder, state.folders),
                          ),
                    onDelete: folder.isDefault
                        ? null
                        : () => unawaited(_deleteFolder(folder)),
                  ),
                FolderCreateCard(
                  width: width,
                  onTap: () => unawaited(_createFolder(state.folders)),
                ),
              ];
              if (wide) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(spacing: 12, runSpacing: 12, children: cards),
                );
              }
              return SizedBox(
                height: 210,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: cards.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, index) => cards[index],
                ),
              );
            },
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }

  List<LibraryCover> _covers(
    LibraryState state,
    LibraryMediaIndex media,
    String folderId,
  ) {
    final covers = <LibraryCover>[];
    for (final item in state.inFolder(folderId).take(4)) {
      final cover = media.coverOf(item);
      if (cover != null) covers.add(cover);
    }
    return covers;
  }

  Widget _folderDetail(
    BuildContext context,
    LibraryState state,
    LibraryMediaIndex media,
    LibraryFolder folder,
  ) {
    final items = state.inFolder(folder.id);
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: TopPad()),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 16, 16),
            child: Row(
              children: [
                IconButton(
                  key: const Key('library-back'),
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Volver a Mi lista',
                  onPressed: _backToOverview,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mi lista / ${folder.name}',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${items.length} títulos',
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ],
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
              message: 'Esta carpeta está vacía. Guarda títulos desde el '
                  'catálogo o muévelos aquí.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, shellBottomPadding),
            sliver: SliverGrid.builder(
              gridDelegate: posterGridDelegate,
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final cover = media.coverOf(item);
                if (cover == null) return const SizedBox.shrink();
                return Stack(
                  children: [
                    PosterCard(
                      title: cover.title,
                      imageUrl: cover.imageUrl,
                      subtitle: item.kind == LibraryKind.movie
                          ? 'Película'
                          : 'Serie',
                      onTap: () => _openItem(item, media),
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
                          constraints: BoxConstraints.tight(
                            const Size(40, 40),
                          ),
                          onPressed: () => unawaited(_removeItem(item)),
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

  void _openItem(LibraryItem item, LibraryMediaIndex media) {
    if (item.kind == LibraryKind.movie) {
      final movie = media.movieOf(item.id);
      if (movie != null) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MovieDetailScreen(movie: movie),
          ),
        );
      }
      return;
    }
    final show = media.seriesOf(item.id);
    if (show != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SeriesDetailScreen(series: show),
        ),
      );
    }
  }
}

class _FolderDialog extends StatefulWidget {
  const new({required this.existingNames, this.folder});

  final List<String> existingNames;
  final LibraryFolder? folder;

  @override
  State<_FolderDialog> createState() => _FolderDialogState();
}

class _FolderDialogState extends State<_FolderDialog> {
  late final TextEditingController _controller;
  String? _icon;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.folder?.name ?? '');
    _icon = widget.folder?.icon;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Escribe un nombre para la carpeta.');
      return;
    }
    if (widget.existingNames.any(
      (other) =>
          other != widget.folder?.name &&
          other.toLowerCase() == name.toLowerCase(),
    )) {
      setState(() => _error = 'Ya existe una carpeta con ese nombre.');
      return;
    }
    Navigator.of(context).pop((name: name, icon: _icon));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.folder == null ? 'Nueva carpeta' : 'Renombrar carpeta'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('library-folder-name'),
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Nombre de la carpeta',
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Icono', style: Theme.of(context).textTheme.labelLarge),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in libraryIcons)
                ChoiceChip(
                  key: Key('library-icon-${option.key}'),
                  label: Icon(option.icon, size: 18),
                  tooltip: option.label,
                  selected: _icon == option.key,
                  onSelected: (_) => setState(
                    () => _icon = _icon == option.key ? null : option.key,
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        key: const Key('library-folder-save'),
        onPressed: _save,
        child: Text(widget.folder == null ? 'Crear' : 'Guardar'),
      ),
    ],
  );
}
