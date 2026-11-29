# Tasks
1. [x] Create `lib/shared/perf/perf_metrics.dart` with the compile-time flag and `perfMark`
2. [x] Add marks in `main.dart` and `app/router.dart`; verify they are silent without the flag
3. [x] Write `docs/PERFORMANCE.md` with the profile-mode baseline protocol
4. [x] Create `lib/shared/widgets/artwork_cache.dart` with the single `CacheManager` and its explicit 30-day/200-object config
5. [x] Add bounded `LayoutBuilder` sizing to `Artwork`; keep gradient placeholders and unbounded behavior
6. [x] Point `imageCacheClearerProvider` to the shared manager; add a logout test for cache clearing
7. [x] Add a widget test that records the current `EpisodeCard` height with representative content
8. [x] Replace `IntrinsicHeight` with a `Stack` + positioned thumbnail in `cards.dart`, asserting the recorded 127 px height
9. [x] Regenerate `test/screenshots` and assert no visual diff
10. [ ] Record the baseline numbers in the child issue with Android, emulator and Windows results — pending execution on a device in profile mode; no numbers are invented
11. [ ] `flutter analyze --fatal-infos` (green), `flutter test` (green: 126 passed, 2 skipped), Demo Mode (green), screenshots (14/14 byte-identical); commit/PR pending owner decision
