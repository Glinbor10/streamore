# 08-performance-wave-1: proposal

## What
Establish a local performance baseline and apply the three lowest-risk performance wins from the #37 research report: bounded artwork decoding with a single image cache manager, and removal of the intrinsic-size pass in `EpisodeCard`.

## Scope
1. Local, opt-in instrumentation for startup and first useful frame, recorded with the DevTools Timeline under a development flag. No analytics, no network reporting.
2. `Artwork` decodes and caches images at the size actually rendered, using one shared cache manager with the current policy made explicit.
3. Logout clears that same shared cache manager, preserving the existing privacy guarantee.
4. `EpisodeCard` uses a measured fixed height instead of `IntrinsicHeight`.
5. Document the measurement protocol and capture before/after numbers in the child issue.

## Out of scope (explicit)
- TTL, `refresh()` and stale-while-revalidate in `CachedCatalogRepository`.
- Optimistic session restore, parallel credential reads, `precacheImage`, isolate sorting or grouped progress writes.
- Any new dependency, native code or MSIX packaging change.
- Visual redesign of the library, catalog or player.
- Changing the progress cap, removing `Skeletonizer`, or adding telemetry.

## Success criteria
- Baseline recorded in profile mode on Android, the Android emulator and Windows, with median and p95 for startup, splash-to-home and first useful frame.
- `Artwork` passes bounded `memCacheWidth`/`memCacheHeight` and disk limits when the parent supplies bounded constraints; unbounded usages keep current behavior.
- One `CacheManager` instance is used by artwork and by logout; its `emptyCache()` effect is covered by a test.
- `EpisodeCard` has no `IntrinsicHeight`; generated screenshots are unchanged.
- `flutter analyze --fatal-infos` and `flutter test` stay green; Demo Mode still works.
