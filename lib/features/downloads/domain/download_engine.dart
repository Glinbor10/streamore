/// Lets the caller stop a download in progress.
class DownloadCancelToken {
  bool _cancelled = false;

  /// Whether [cancel] was called.
  bool get isCancelled => _cancelled;

  /// Asks the download to stop.
  void cancel() => _cancelled = true;
}

/// Thrown by an engine when its [DownloadCancelToken] was cancelled.
class DownloadCancelled implements Exception {
  /// Creates the exception.
  const new();
}

/// Saves a URL into a file.
abstract interface class DownloadEngine {
  /// Downloads [url] into [path], reporting bytes saved through [onProgress].
  ///
  /// The file must only appear at [path] when it is complete. Throws
  /// [DownloadCancelled] when [cancel] is cancelled. Never log [url].
  Future<void> download({
    required String url,
    required String path,
    required void Function(int received, int? total) onProgress,
    required DownloadCancelToken cancel,
  });
}
