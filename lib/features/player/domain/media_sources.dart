import 'package:streamora/features/player/domain/playback.dart';

/// Finds the downloaded file of a movie or episode by its key, or null.
typedef LocalFileLookup = Future<String?> Function(String key);

/// What the player should open for each item of [queue].
///
/// A downloaded file wins over the network URL, so a saved episode plays
/// offline and does not use a connection of the provider. Live channels never
/// have a file.
Future<List<String>> mediaSources(
  List<PlaybackTarget> queue,
  LocalFileLookup localFile,
) => Future.wait([for (final item in queue) _sourceOf(item, localFile)]);

Future<String> _sourceOf(PlaybackTarget item, LocalFileLookup localFile) async {
  final key = item.progressKey;
  if (key == null) return item.url;
  try {
    return await localFile(key) ?? item.url;
  } on Object {
    return item.url;
  }
}
