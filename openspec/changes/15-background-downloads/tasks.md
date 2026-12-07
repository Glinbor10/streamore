# Tasks
1. [x] Document the change in `openspec/changes/15-background-downloads`
2. [x] Domain: `DownloadProgressNotifier` port; the manager reports start, progress, end and empty queue
3. [x] Android: foreground service, notification with Cancel, permission, manifest
4. [x] Wire the notifier in `lib/app/downloads.dart`; stop the service on sign out (the manager hides it on `clear`)
5. [x] Verify in the emulator: leave the app and cancel from the notification (locking the screen and a full download not tried)
   - Found on a real provider: it needs the `okhttp` User-Agent and answers 206 for the whole file; both fixed in the HTTP engine
6. [x] Verify `flutter analyze --fatal-infos` and `flutter test`: 446 passed, 2 skipped
7. [ ] Open PR and merge after owner confirmation
