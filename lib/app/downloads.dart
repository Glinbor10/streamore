import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:streamora/features/catalog/domain/catalog_repository.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/features/downloads/data/file_download_storage.dart';
import 'package:streamora/features/downloads/data/http_download_engine.dart';
import 'package:streamora/features/downloads/data/prefs_download_repository.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/downloads/domain/download_manager.dart';
import 'package:streamora/features/player/domain/playback.dart';

final _extensionRe = RegExp(r'^[a-z0-9]{2,5}$');

/// File extension to save [url] with, `mp4` when it does not say.
String downloadExtension(String url) {
  final path = Uri.tryParse(url)?.path ?? '';
  final name = path.split('/').last;
  final dot = name.lastIndexOf('.');
  if (dot < 0) return 'mp4';
  final ext = name.substring(dot + 1).toLowerCase();
  // Streams behind a script (`.php`) or without a real container extension
  // are saved as mp4 so the player can still recognise the file.
  return _extensionRe.hasMatch(ext) && ext != 'php' ? ext : 'mp4';
}

/// The item to download for [target], or null for live TV.
DownloadItem? downloadItemOf(PlaybackTarget target) {
  if (target.kind == PlaybackKind.live) return null;
  return DownloadItem(
    kind: target.kind,
    id: target.id,
    title: target.title,
    subtitle: target.subtitle,
    seriesId: target.seriesId,
    extension: downloadExtension(target.url),
  );
}

/// The item to download for [movie].
DownloadItem downloadItemOfMovie(Movie movie) => DownloadItem(
  kind: PlaybackKind.movie,
  id: movie.id,
  title: movie.title,
  subtitle: movie.year,
  extension: movie.extension,
);

/// The item to download for [episode] of [series].
DownloadItem downloadItemOfEpisode(Series series, Episode episode) =>
    DownloadItem(
      kind: PlaybackKind.episode,
      id: episode.id,
      title: series.title,
      subtitle: 'T${episode.season} E${episode.number} · ${episode.title}',
      seriesId: series.id,
      extension: episode.extension,
    );

/// Asks [repo] for the source URL of [item], or null if it is not there any
/// more. Never log the result: it can embed credentials.
Future<String?> resolveDownloadUrl(
  CatalogRepository repo,
  DownloadItem item,
) async {
  switch (item.kind) {
    case PlaybackKind.movie:
      for (final movie in await repo.movies()) {
        if (movie.id == item.id) return repo.movieUrl(movie);
      }
    case PlaybackKind.episode:
      final seriesId = item.seriesId;
      if (seriesId == null) return null;
      for (final series in await repo.series()) {
        if (series.id != seriesId) continue;
        final detail = await repo.seriesDetail(series);
        for (final episodes in detail.episodesBySeason.values) {
          for (final episode in episodes) {
            if (episode.id == item.id) return repo.episodeUrl(episode);
          }
        }
      }
    case PlaybackKind.live:
      break;
  }
  return null;
}

/// Runs the downloads and keeps their records. Override in tests.
///
/// Lives in the app layer because the catalog screens start downloads, the
/// player plays the files and the Downloads screen lists them.
final downloadManagerProvider = Provider<DownloadManager>((ref) {
  final manager = DownloadManager(
    repository: PrefsDownloadRepository(),
    engine: HttpDownloadEngine(),
    storage: FileDownloadStorage(),
    resolveUrl: (item) =>
        resolveDownloadUrl(ref.read(catalogRepositoryProvider), item),
  );
  ref.onDispose(() => unawaited(manager.dispose()));
  unawaited(
    manager.init().onError<Object>((_, _) {
      // Unreadable records leave the list empty rather than break the app.
    }),
  );
  return manager;
});

/// Every download, updated as they progress.
final downloadsProvider = StreamProvider<List<DownloadItem>>((ref) async* {
  final manager = ref.watch(downloadManagerProvider);
  yield manager.items;
  yield* manager.changes;
});
