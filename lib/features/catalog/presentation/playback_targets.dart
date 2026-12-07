import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/catalog/domain/catalog_repository.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/player/domain/playback.dart';

/// Opens the player for [target].
void play(BuildContext context, PlaybackTarget target) =>
    context.push('/player', extra: target);

/// Target for a live channel.
PlaybackTarget liveTarget(CatalogRepository repo, LiveChannel channel) =>
    PlaybackTarget(
      kind: PlaybackKind.live,
      id: channel.id,
      title: channel.title,
      url: repo.liveUrl(channel),
    );

/// Target for a movie.
PlaybackTarget movieTarget(CatalogRepository repo, Movie movie) =>
    PlaybackTarget(
      kind: PlaybackKind.movie,
      id: movie.id,
      title: movie.title,
      subtitle: movie.year,
      imageUrl: movie.posterUrl,
      url: repo.movieUrl(movie),
    );

/// Target for [episode] of [detail], with its neighbours in playback order.
PlaybackTarget episodeTarget(
  CatalogRepository repo,
  SeriesDetail detail,
  Episode episode,
) {
  final ordered = [
    for (final season in detail.seasons) ...?detail.episodesBySeason[season],
  ];
  // Build neighbours on demand so every episode keeps the full queue. Without
  // this, skipping once would lose both skip buttons.
  PlaybackTarget buildAt(int i) => PlaybackTarget(
    kind: PlaybackKind.episode,
    id: ordered[i].id,
    title: detail.series.title,
    subtitle:
        'T${ordered[i].season} E${ordered[i].number} · ${ordered[i].title}',
    seriesId: detail.series.id,
    imageUrl: detail.series.coverUrl,
    url: repo.episodeUrl(ordered[i]),
    previousBuilder: i > 0 ? () => buildAt(i - 1) : null,
    upNextBuilder: () => [
      for (var j = i + 1; j < ordered.length; j++) buildAt(j),
    ],
  );

  final index = ordered.indexWhere((e) => e.id == episode.id);
  if (index < 0) {
    return PlaybackTarget(
      kind: PlaybackKind.episode,
      id: episode.id,
      title: detail.series.title,
      subtitle: 'T${episode.season} E${episode.number} · ${episode.title}',
      seriesId: detail.series.id,
      imageUrl: detail.series.coverUrl,
      url: repo.episodeUrl(episode),
    );
  }
  return buildAt(index);
}
