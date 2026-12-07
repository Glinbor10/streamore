# Design

- The download keeps running in the app's own Dart code (`DownloadManager` + HTTP engine). Nothing is moved to another isolate: the foreground service only stops Android from killing the process while the app is in the background.
- Domain port `DownloadProgressNotifier` in `lib/features/downloads/domain`. The manager calls it when a download starts, progresses and ends, and when the queue empties. It never gets a URL, only the title and the numbers.
- Android implementation uses `flutter_foreground_task` (service type `dataSync`). Its task handler does nothing but forward the notification button press to the app, where the manager cancels the item.
- Other platforms use a no-op notifier.
- Progress updates are throttled so the notification does not refresh on every chunk.
- Notification permission is requested once, before the first download; a refusal only disables the notification.
