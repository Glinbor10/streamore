/// Tells the user, outside the app, that a download is running.
///
/// Implementations may keep the process alive while it is shown. They only
/// ever receive a title and numbers, never a source URL.
abstract interface class DownloadProgressNotifier {
  /// Called when the user asks, from the notification, to stop the download
  /// that is running.
  abstract void Function()? onCancel;

  /// Shows or updates the notification. [percent] is null while the size is
  /// unknown, [waiting] counts the downloads queued behind this one.
  Future<void> show({
    required String title,
    required int? percent,
    required int waiting,
  });

  /// Removes the notification.
  Future<void> hide();
}
