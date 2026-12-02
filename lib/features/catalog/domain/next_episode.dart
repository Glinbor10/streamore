import 'package:streamora/features/catalog/domain/media.dart';

/// The episode a "play" button on the series page should start.
///
/// The one in progress, otherwise the first not watched; when everything is
/// watched it starts over from the first. Null when there are no episodes.
Episode? nextEpisodeToPlay(
  List<Episode> episodes, {
  required bool Function(Episode) isWatched,
  required bool Function(Episode) inProgress,
}) {
  if (episodes.isEmpty) return null;
  return episodes.where(inProgress).firstOrNull ??
      episodes.where((e) => !isWatched(e)).firstOrNull ??
      episodes.first;
}
