import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/features/catalog/presentation/playback_targets.dart';
import 'package:streamora/features/catalog/presentation/series_detail_screen.dart';
import 'package:streamora/features/player/domain/playback.dart';
import 'package:streamora/features/player/presentation/player_providers.dart';
import 'package:streamora/features/player/presentation/player_screen.dart';
import 'package:streamora/shared/widgets/cards.dart';
import 'package:streamora/shared/widgets/layout.dart';

/// Filters saved progress to the kind shown in a given catalog tab.
List<WatchProgress> continueWatchingFor(
  Iterable<WatchProgress> progress,
  PlaybackKind? kind,
) => progress.where((p) => kind == null || p.kind == kind).toList();

/// "Continue watching" row. Lives in the app layer because it combines the
/// player's progress with the catalog.
class ContinueWatchingSection extends ConsumerWidget {
  /// Creates the section for [kind], or for all kinds when null.
  const new({this.kind, super.key});

  /// Only show progress of this kind; null shows movies and episodes.
  final PlaybackKind? kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = continueWatchingFor(
      ref.watch(continueWatchingProvider).value ?? const [],
      kind,
    );
    if (progress.isEmpty) return const SizedBox.shrink();
    final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
    final hasEpisodes = progress.any((p) => p.kind == PlaybackKind.episode);
    final series = hasEpisodes
        ? ref.watch(seriesListProvider).value ?? const <Series>[]
        : const <Series>[];

    Future<void> remove(WatchProgress entry) async {
      await ref.read(progressRepositoryProvider).remove(entry.key);
      ref.invalidate(continueWatchingProvider);
    }

    final cards = <Widget>[];
    for (final p in progress) {
      switch (p.kind) {
        case PlaybackKind.movie:
          final movie = movies.where((m) => m.id == p.id).firstOrNull;
          if (movie == null) continue;
          cards.add(
            PosterCard(
              title: movie.title,
              imageUrl: movie.posterUrl,
              subtitle: 'Resume',
              progress: p.fraction,
              onTap: () => play(
                context,
                movieTarget(ref.read(catalogRepositoryProvider), movie),
              ),
              onRemove: () => remove(p),
            ),
          );
        case PlaybackKind.episode:
          final show = series.where((s) => s.id == p.seriesId).firstOrNull;
          if (show == null) continue;
          cards.add(
            _ContinueEpisodeCard(
              progress: p,
              show: show,
              onRemove: () => remove(p),
            ),
          );
        case PlaybackKind.live:
          break;
      }
    }
    if (cards.isEmpty) return const SizedBox.shrink();
    return SectionRow(
      title: 'Continue watching',
      itemCount: cards.length,
      itemBuilder: (_, i) => cards[i],
    );
  }
}

class _ContinueEpisodeCard extends ConsumerWidget {
  const new({
    required this.progress,
    required this.show,
    required this.onRemove,
  });

  final WatchProgress progress;
  final Series show;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(seriesDetailProvider(show)).value;
    final episode = detail == null
        ? null
        : [for (final s in detail.seasons) ...?detail.episodesBySeason[s]]
              .where((e) => e.id == progress.id)
              .firstOrNull;

    return PosterCard(
      title: show.title,
      imageUrl: show.coverUrl,
      subtitle: progress.subtitle,
      progress: progress.fraction,
      onRemove: onRemove,
      onTap: () {
        if (detail == null || episode == null) return;
        final target = episodeTarget(
          ref.read(catalogRepositoryProvider),
          detail,
          episode,
        );
        // Open the series first so "back" from the player returns to it.
        final navigator = Navigator.of(context);
        navigator.push<void>(
          MaterialPageRoute<void>(
            builder: (_) => SeriesDetailScreen(
              series: show,
              onReady: () => navigator.push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => PlayerScreen(target: target),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
