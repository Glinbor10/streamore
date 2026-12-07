# Tasks
1. [x] Document the change in `openspec/changes/15-background-downloads`
2. [ ] Domain: `DownloadProgressNotifier` port; the manager reports start, progress, end and empty queue
3. [ ] Android: foreground service, notification with Cancel, permission, manifest
4. [ ] Wire the notifier in `lib/app/downloads.dart`; stop the service on sign out
5. [ ] Verify in the emulator: leave the app, lock the screen, cancel from the notification
6. [ ] Verify `flutter analyze --fatal-infos` and `flutter test`
7. [ ] Open PR and merge after owner confirmation
