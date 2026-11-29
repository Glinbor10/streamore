# Tasks
1. [x] Document the regression and the chosen fix in `openspec/changes/10-artwork-regression`
2. [x] Remove `maxWidthDiskCache`/`maxHeightDiskCache` from `Artwork`
3. [x] Send `User-Agent: okhttp/4.12.0` in `Artwork` image requests
4. [x] Keep the shared `CacheManager`, bounded memory decode sizes and unbounded behavior
5. [x] Add widget tests for the bounded and unbounded `CachedNetworkImage` parameters
6. [x] Verify `flutter analyze --fatal-infos` and `flutter test`
7. [x] Regenerate screenshots and compare them byte by byte with the `main` baseline
8. [ ] Confirm with the owner's Xtream account that movies, series and TV logos load again
9. [ ] Merge the fix into `main` and rebase/merge the library PR #54 afterwards
