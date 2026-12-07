import 'package:meta/meta.dart';
import 'package:streamora/features/player/domain/playback.dart';

/// Where a download stands.
enum DownloadStatus {
  /// Waiting for its turn.
  queued,

  /// Being downloaded now.
  downloading,

  /// Saved on the device.
  completed,

  /// Stopped by an error; can be retried.
  failed,
}

/// A movie or episode saved, or being saved, for offline viewing.
///
/// Never holds the source URL: it can embed credentials and is asked from the
/// catalog each time it is needed.
@immutable
class DownloadItem {
  /// Creates an item.
  const new({
    required this.kind,
    required this.id,
    required this.title,
    required this.extension,
    this.subtitle,
    this.seriesId,
    this.status = DownloadStatus.queued,
    this.receivedBytes = 0,
    this.totalBytes,
    this.coverUrl,
    this.hasCover = false,
  });

  /// Restores an item from [json].
  factory fromJson(Map<String, dynamic> json) => DownloadItem(
    kind: PlaybackKind.values.byName(json['kind'] as String),
    id: json['id'] as int,
    title: json['title'] as String,
    subtitle: json['subtitle'] as String?,
    seriesId: json['seriesId'] as int?,
    extension: json['extension'] as String,
    status: DownloadStatus.values.byName(json['status'] as String),
    receivedBytes: json['receivedBytes'] as int? ?? 0,
    totalBytes: json['totalBytes'] as int?,
    hasCover: json['hasCover'] as bool? ?? false,
  );

  /// Movie or episode.
  final PlaybackKind kind;

  /// Identifier inside its kind.
  final int id;

  /// Title shown in the list.
  final String title;

  /// Secondary line, such as "T1 E3 · Piloto".
  final String? subtitle;

  /// Series the episode belongs to.
  final int? seriesId;

  /// Container extension of the file, such as `mkv`.
  final String extension;

  /// Current state.
  final DownloadStatus status;

  /// Bytes saved so far.
  final int receivedBytes;

  /// Size of the file when the server told it.
  final int? totalBytes;

  /// Remote image to save next to the video. Only lives in memory until the
  /// cover is saved: like the video URL, it is never written to the records.
  final String? coverUrl;

  /// Whether the cover is saved on the device.
  final bool hasCover;

  /// Storage key, `kind:id`, the same as progress and watched marks use.
  String get key => '${kind.name}:$id';

  /// Name of the file inside the downloads folder.
  String get fileName => '${kind.name}_$id.$extension';

  /// Name of the saved cover inside the downloads folder.
  String get coverFileName => '${kind.name}_$id.cover';

  /// Fraction saved from 0 to 1, or null when the size is unknown.
  double? get fraction {
    final total = totalBytes;
    if (total == null || total <= 0) return null;
    return (receivedBytes / total).clamp(0, 1);
  }

  /// Copy with some fields changed.
  DownloadItem copyWith({
    DownloadStatus? status,
    int? receivedBytes,
    int? totalBytes,
    bool? hasCover,
  }) => DownloadItem(
    kind: kind,
    id: id,
    title: title,
    subtitle: subtitle,
    seriesId: seriesId,
    extension: extension,
    status: status ?? this.status,
    receivedBytes: receivedBytes ?? this.receivedBytes,
    totalBytes: totalBytes ?? this.totalBytes,
    coverUrl: coverUrl,
    hasCover: hasCover ?? this.hasCover,
  );

  /// Serializes the item. Never contains a URL.
  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'seriesId': seriesId,
    'extension': extension,
    'status': status.name,
    'receivedBytes': receivedBytes,
    'totalBytes': totalBytes,
    'hasCover': hasCover,
  };
}
