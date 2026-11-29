# Image loading/caching and UI rendering performance for Streamora (2026)

Research note for issue #37. Research method limitation: `websearch` failed consistently with HTTP 402, so all external facts below were verified by direct `webfetch` of official pages (pub.dev, docs.flutter.dev, api.flutter.dev, kodi.wiki, GitHub) on 2026-11-29. Flutter docs currently state they reflect Flutter 3.50. Local code claims cite repository-relative paths. No project code was modified.

## 1. What cached_network_image 4.x and flutter_cache_manager 3.x can do today

### Takeaway
`cached_network_image` 4.0.7 is a thin widget layer over `flutter_cache_manager` 3.5.0: it offers placeholder/error/progress builders, custom cache manager, cache key, HTTP headers, in-memory decode resizing and disk-cache resizing, plus static cache eviction. It has **no dedicated "prefetch N posters" API**; prefetch must be done with Flutter's `precacheImage` + `CachedNetworkImageProvider`, or with cache-manager methods that warm the disk cache. No official "membrane placeholder" API exists in these packages; the built-in alternatives are OctoImage's blurhash/circleAvatar/placeholder and custom `placeholder` builders.

### Cited Findings
- `cached_network_image` 4.0.7 was published 2026-11-11, is MIT-licensed, verified publisher `baseflow.com`, supports Android and Windows, and depends on `flutter_cache_manager ^3.5.0`, `octo_image ^2.1.1`, `material_ui ^1.3.0` and platform interface/web packages. Version 4.0.0 (2026-08-25) was breaking: requires Flutter >=3.44 / Dart ^3.12 and replaced `flutter/material.dart` with `material_ui` for Wasm compatibility. — [Source](https://pub.dev/packages/cached_network_image); [Source](https://pub.dev/packages/cached_network_image/changelog)
- Version 4.0.4 updated the package example to `flutter_blurhash ^0.9.1`; 4.0.5/4.0.6 fixed decoded-frame/codec leaks and stale-refresh image replacement, which matters for long-lived grids. — [Source](https://pub.dev/packages/cached_network_image/changelog)
- `flutter_cache_manager` 3.5.0 was published 2026-11-04, is MIT-licensed, supports Android and Windows, stores web files in the app cache/temp directory, stores metadata in `sqflite` on Android/iOS/macOS and in a **plain JSON file on other platforms (including Windows)**, and explicitly uses HTTP `Cache-Control` plus ETag to revalidate. — [Source](https://pub.dev/packages/flutter_cache_manager)
- Cache-manager API: `getSingleFile(url)`, `getFileStream(url)` (emits cached file first, then optionally a refreshed download), `getFileStream(url, withProgress: true)`, `downloadFile(url)`, `getFileFromCache(url)` (cache only), `putFile`, `removeFile`, `emptyCache`. A cached file is returned immediately, then validity is checked in the background; obsolete files are re-fetched. — [Source](https://pub.dev/packages/flutter_cache_manager)
- `ImageCacheManager` (mixed into `DefaultCacheManager`) adds `getImageFile(url, {key, headers, withProgress, maxHeight, maxWidth})`: the image is resized within those bounds, the **resized** image is cached, aspect ratio is preserved, and the **original** is also cached so different dimensions can be requested later. — [Source](https://pub.dev/packages/flutter_cache_manager)
- Customization is a singleton `CacheManager(Config(cacheKey, stalePeriod: ..., maxNrOfCacheObjects: ..., repo: ..., fileSystem: ..., fileService: ...))`. Official warning: do **not** create more than one manager with the same key, because they "bite each other"; keys also name the metadata database/file. Cleanup uses `maxNrOfCacheObjects` and `stalePeriod`, deleting least-recently-used files and files unused beyond the stale period; the OS may also delete temp cache files. — [Source](https://pub.dev/packages/flutter_cache_manager); [Source](https://pub.dev/documentation/flutter_cache_manager/latest/flutter_cache_manager/Config-class.html)
- `CachedNetworkImage` supports `httpHeaders`, `cacheManager`, `cacheKey`, `memCacheWidth`/`memCacheHeight` (decode-time `ResizeImage`), `maxWidthDiskCache`/`maxHeightDiskCache` (resize and store in disk cache), `placeholder`, `progressIndicatorBuilder`, `errorWidget`, `imageBuilder`, fade durations/curves, `filterQuality`, `useOldImageOnUrlChange`, `errorListener`; static `evictFromCache(url, {cacheKey, cacheManager, scale})` clears both disk and memory entries, and `CachedNetworkImage.logLevel` controls cache logging. — [Source](https://pub.dev/documentation/cached_network_image/latest/cached_network_image/CachedNetworkImage-class.html)
- `CachedNetworkImageProvider` is a const `ImageProvider` accepting `url`, `headers`, `maxWidth`, `maxHeight`, `cacheKey`, `cacheManager`, `scale`; it exposes a mutable static `defaultCacheManager`. — [Source](https://pub.dev/documentation/cached_network_image/latest/cached_network_image/CachedNetworkImageProvider-class.html)
- Prefetch: the 4.x library API surface lists only classes/enums/typedefs/properties (`CachedNetworkImage`, `CachedNetworkImageProvider`, `DownloadProgress`, `MultiImageStreamCompleter`, `timeDilation`, log level) — no package-level prefetch helper. Flutter's `precacheImage(provider, context, {size, onError})` prefetches into `ImageCache`, completes on first image or failure, never errors its future (use `onError`), and keeps a listener until end of frame so the image is retained; it warns that the cache may refuse very large images and that pinning many images can cause OOM. — [Source](https://pub.dev/documentation/cached_network_image/latest/cached_network_image/cached_network_image-library.html); [Source](https://api.flutter.dev/flutter/widgets/precacheImage.html)
- Placeholder semantics: `placeholder` is built once while loading; `progressIndicatorBuilder` is rebuilt on every downloaded chunk — OctoImage's docs recommend choosing one, not both, and using a static placeholder for static images. — [Source](https://pub.dev/packages/octo_image)
- Blurhash support comes from `octo_image` (`OctoPlaceholder.blurHash`, `OctoError.blurHash`) backed by `flutter_blurhash`, a pure-Dart MIT package that stores a blurred image in <30 characters, **does not encode** hashes, and offers standard/approximation decode modes. — [Source](https://pub.dev/packages/octo_image); [Source](https://pub.dev/packages/flutter_blurhash)
- Streamora already declares `cached_network_image ^4.0.7`, `flutter_cache_manager ^3.5.0` and `skeletonizer ^3.0.0`; its `Artwork` widget uses default `CachedNetworkImage` with a generated gradient fallback as both `placeholder` and `errorWidget` and a 200 ms fade, with no cache-manager, header, mem-cache or disk-resize options set. — [Source](../../pubspec.yaml); [Source](../../lib/shared/widgets/artwork.dart)
- Streamora's `UserAgentClient` forces `okhttp/4.12.0` for `http` requests to the Xtream API; there is no evidence that image requests automatically reuse this client. `CachedNetworkImage`/provider `httpHeaders` and a custom `Config.fileService` are the documented hooks for image request headers. — [Source](../../lib/shared/user_agent_client.dart); [Source](https://pub.dev/documentation/cached_network_image/latest/cached_network_image/CachedNetworkImage-class.html); [Source](https://pub.dev/packages/flutter_cache_manager)

### Inferences
- A low-risk prefetch implementation is: after catalog data resolves, call `precacheImage(CachedNetworkImageProvider(url, headers: ..., maxWidth: ..., cacheManager: ...), context, size: ...)` for the first visible row and a small lookahead; use the **same provider parameters** as the widget so keys match. Restrict N (do not pin thousands of decoded posters).
- `memCacheWidth`/`memCacheHeight` + `maxWidthDiskCache`/`maxHeightDiskCache` are the two knobs that actually reduce decoded and downloaded bytes; `Cache-Control`/ETag handling is automatic only if the origin sends those headers.
- A single app-level singleton `CacheManager` passed to every `Artwork` is preferable to relying on `DefaultCacheManager` if we want a larger, predictable poster budget on Windows; never construct a second manager with the same key.
- If a provider blocks the default Dart User-Agent for artwork, use `httpHeaders` (or a custom `FileService`) rather than adding an HTTP-stack dependency.

### Gaps
- No dedicated package-level poster-prefetch API and no official `memCacheWidth` sizing recipe for grids were found.
- No official documentation for a "membrane" placeholder was found in `cached_network_image`, `flutter_cache_manager` or `octo_image`; only blurhash/circleAvatar/frame placeholders and custom builders are documented.
- Exact default values of `Config.stalePeriod` and `Config.maxNrOfCacheObjects` were not present in the fetched pages; only example values (7 days / 20 objects) were shown. Do not quote defaults without checking source.
- Unknown whether Streamora's target Xtream servers send `Cache-Control`/ETag for posters; this determines whether revalidation saves bytes.
- No measured baseline exists for Streamora TTI, re-decode count or bytes downloaded.

## 2. Tuning imageCache (memory) and disk cache for thousands of posters

### Takeaway
Flutter's in-memory `ImageCache` is a **decoded-image LRU** with defaults of 1000 entries / 100 MB; it is not a substitute for a large disk cache. For a catalog of thousands of posters, keep decoded posters small (`ResizeImage`/`memCacheWidth`), raise `imageCache` limits conservatively on Android and more generously on Windows, and use a long-lived singleton disk cache bounded by object count and stale period.

### Cited Findings
- `ImageCache` is an LRU of up to **1000 images and 100 MB**, adjustable via `maximumSize` and `maximumSizeBytes`; `putIfAbsent` moves keys to most-recently-used; "live" images (completer listener count never dropped to zero) are tracked separately. Observable state: `currentSize`, `currentSizeBytes`, `liveImageCount`, `pendingImageCount`, `statusForKey`; controls: `evict`, `clear`, `clearLiveImages`. A shared instance is exposed as top-level `imageCache` from `PaintingBinding`. — [Source](https://api.flutter.dev/flutter/painting/ImageCache-class.html)
- `precacheImage` warns the cache may refuse to hold an image if it is too large or custom policy rejects it, and that pinning large images or many images can cause OS kills/OOM; `ImageProvider.obtainCacheStatus` tells whether an image ended up in the cache. — [Source](https://api.flutter.dev/flutter/widgets/precacheImage.html)
- `memCacheWidth`/`memCacheHeight` decode using `ResizeImage`; `maxWidthDiskCache`/`maxHeightDiskCache` resize and store resized files on disk. — [Source](https://pub.dev/documentation/cached_network_image/latest/cached_network_image/CachedNetworkImage-class.html)
- Disk-cache eviction is governed only by `maxNrOfCacheObjects` (count, not bytes) and `stalePeriod` (unused duration), with least-recently-used deletion; files live in a temp/cache directory that the OS (e.g., Android on app update) may clear. — [Source](https://pub.dev/packages/flutter_cache_manager); [Source](https://pub.dev/documentation/flutter_cache_manager/latest/flutter_cache_manager/Config-class.html)
- Kodi's analogous texture cache hashes the artwork URL, stores an optimized local copy plus SQL metadata, caps non-16:9 images at 1280x720 and 16:9 fanart at 1920x1080 by default, re-encodes for fast decoding, and explicitly notes that lowering these caps reduces slow image loading and laggy navigation on low-power/low-storage devices. — [Source](https://kodi.wiki/view/Artwork/Cache); [Source](https://kodi.wiki/view/Advancedsettings.xml)
- Streamora currently does not configure `imageCache`, does not provide a custom `CacheManager`, and does not set resize limits in `Artwork`; `main()` only initializes bindings/media_kit and runs the app. — [Source](../../lib/main.dart); [Source](../../lib/shared/widgets/artwork.dart)

### Inferences
- A 140 px-wide `PosterCard` at 2x DPR decodes to roughly 280x420 px; decoded RGBA pixels alone are ~470 KB per poster (280 x 420 x 4), so ~1000 posters would exceed the 100 MB default even before other images. This is a calculation from local card width and the documented cache semantics, **not** a measured Streamora number. — [Source](../../lib/shared/widgets/cards.dart); [Source](https://api.flutter.dev/flutter/painting/ImageCache-class.html)
- Therefore: prefer `memCacheWidth`/`memCacheHeight` sized to actual rendered width x devicePixelRatio (capped) over simply raising `maximumSize`; otherwise fast scrolling will continuously evict and re-decode posters.
- Desktop/Windows has more RAM and a persistent JSON metadata store, so larger `maximumSizeBytes` (hundreds of MB) and a larger `maxNrOfCacheObjects` are reasonable starting points; Android should stay conservative because OOM kills are explicitly warned about and temp files can be cleared. All values must be validated in profile mode with `imageCache.currentSizeBytes`, DevTools Memory and frame timings.
- Disk cache cannot be capped by bytes via `Config`; approximate a byte budget with `maxNrOfCacheObjects` x resized-poster size and a generous `stalePeriod`, then measure the cache directory size.
- Measure before/after with `imageCache.currentSize`/`currentSizeBytes`, DevTools Network (bytes downloaded on 2nd run), and DevTools Performance (jank) — Flutter recommends profiling in profile mode, not debug. — [Source](https://docs.flutter.dev/perf/rendering-performance)

### Gaps
- No official recommended `imageCache` values for poster grids, and no Streamora-specific measurements exist yet.
- No API for a byte-based disk-cache cap in the fetched docs; only object count and stale period.
- Unknown how often Windows/MSIX updates clear the app cache directory; the docs only state temp-dir files can be removed by the OS/Android.

## 3. Placeholder strategies: Skeletonizer vs Shimmer vs blurhash/static gradients

### Takeaway
Streamora already has the lightest viable stack: `skeletonizer` 3.0.0 (MIT, Flutter-only dependency) with its built-in `ShimmerEffect`, plus a deterministic generated-gradient fallback in `Artwork`. Adding `shimmer` or `flutter_blurhash` would add dependencies without solving a problem the current design already covers, and blurhash requires hash data that Streamora's media model does not carry.

### Cited Findings
- `skeletonizer` 3.0.0 is MIT-licensed, depends only on Flutter, converts already-built widgets into skeletons, supports `Skeletonizer.sliver`/`SliverSkeletonizer`, configurable `ShimmerEffect` (base/highlight/duration), annotations (`Skeleton.replace` for widgets that cannot render with fake data), and manual `Bone` widgets; `enableSwitchAnimation` is not supported for slivers. — [Source](https://pub.dev/packages/skeletonizer)
- Streamora uses `Skeletonizer(effect: ShimmerEffect(...))` over 12 fake `PosterCard`/`ChannelCard` items while catalog data loads, in movies, series and live screens. — [Source](../../lib/features/catalog/presentation/movies_screen.dart); [Source](../../lib/features/catalog/presentation/series_screen.dart); [Source](../../lib/features/catalog/presentation/live_screen.dart)
- `Artwork` shows a deterministic HSL gradient derived from the title as both placeholder and error widget; this requires no network, no extra bytes, and no animation. — [Source](../../lib/shared/widgets/artwork.dart)
- `shimmer` 4.0.0 is a separate BSD-3-Clause package whose docs advise wrapping a **list** of placeholders in one `Shimmer`, keeping children static, and setting `enabled: false` when loading finishes to stop the ticker; it paints via `ShaderMaskLayer`. — [Source](https://pub.dev/packages/shimmer)
- `flutter_blurhash` 0.9.1 is MIT and Flutter-only, decodes <30-character hashes in pure Dart, but does not encode hashes; `octo_image` supplies blurhash placeholders. — [Source](https://pub.dev/packages/flutter_blurhash); [Source](https://pub.dev/packages/octo_image)
- Streamora's `Media` model exposes `logoUrl`, `posterUrl` and `imageUrl`, but no blurhash/placeholder-hash field was found in it. — [Source](../../lib/features/catalog/domain/media.dart)
- Screenshot tests render the real app with `DemoCatalogRepository` reading `assets/demo/demo.json`, wrap the app in a `RepaintBoundary` and use `pumpAndSettle`; visual stability is an explicit existing workflow. — [Source](../../test/screenshots/screenshots_test.dart); [Source](../../pubspec.yaml)
- Flutter's performance docs warn that `Opacity` and `ShaderMask`/`saveLayer` are costly and recommend static/semitransparent colors or `FadeInImage` where possible; skeleton shimmer is an animation running only during loading. — [Source](https://docs.flutter.dev/perf/best-practices)

### Inferences
- Least dependency weight and best screenshot determinism: keep Skeletonizer for the *data-loading* phase only, and keep the static gradient for *per-image* loading/error. Do not add `shimmer` (duplicate effect) or `flutter_blurhash` (requires server-side hashes not present in Streamora data) for this issue.
- If a blur-like effect is desired later, it can be approximated with the existing deterministic gradient colors (no new package), or with `ImageFiltered` blur on the fallback — but blurred layers cost GPU time in large grids, so keep them out of the default poster path.
- Avoid animating per-poster placeholders: hundreds of shimmering cells would keep tickers/layers alive during scrolling and make golden screenshots phase-dependent.
- `Skeletonizer`'s `Skeleton.replace` is relevant if future skeletons render real `CachedNetworkImage` widgets with fake URLs.

### Gaps
- No "membrane" placeholder was found in the official docs; its meaning/API could not be established.
- No data source for blurhash strings in Xtream catalogs was found; blurhash would require generating/storing hashes ourselves.
- No measured FPS/CPU comparison between static gradient and shimmer in Streamora.

## 4. Grid/list rendering performance: which Flutter techniques apply here

### Takeaway
Streamora is already using the most important win — lazy `SliverGrid.builder` with `itemCount` — plus lazy tab mounting through `IndexedStack` and a visited-screen set. Remaining worthwhile items are: use the new `scrollCacheExtent` API deliberately, remove the intrinsic pass in `EpisodeCard`, avoid recomputing expensive maps/arrays during builds, and keep repaint boundaries implicit rather than adding more of them.

### Cited Findings
- `SliverGrid.builder` creates children **on demand** and is appropriate for large/infinite grids; `itemCount` improves maximum-scroll-extent estimation; `addRepaintBoundaries` defaults to `true`; `findChildIndexCallback` is needed if child order can change. — [Source](https://api.flutter.dev/flutter/widgets/SliverGrid/SliverGrid.builder.html)
- Streamora's movies, series, live and library screens already use `SliverGrid.builder` with `itemCount` and a `const` grid delegate; movie/series/live skeletons use `GridView.builder` with 12 items. — [Source](../../lib/features/catalog/presentation/movies_screen.dart); [Source](../../lib/features/catalog/presentation/series_screen.dart); [Source](../../lib/features/catalog/presentation/live_screen.dart); [Source](../../lib/app/library_screen.dart); [Source](../../lib/features/catalog/presentation/catalog_widgets.dart)
- Flutter performance best practices: build lazily, avoid repetitive/costly work in `build()`, localize `setState`, prefer `StatelessWidget` over helper functions, avoid intrinsic layout passes, avoid large eager child lists, profile in profile mode, target <=16 ms per frame (<=8 ms on 120 Hz), and avoid unnecessary `Opacity`/clipping/`saveLayer`. — [Source](https://docs.flutter.dev/perf/best-practices); [Source](https://docs.flutter.dev/perf/rendering-performance)
- `prototypeItem` / `itemExtent` / `itemExtentBuilder` are documented for `ListView`-style lists with known item extents and are more efficient than letting children determine extent; they are **not** the grid mechanism (grids use a `SliverGridDelegate`). — [Source](https://docs.flutter.dev/cookbook/lists/long-lists)
- `ScrollView.cacheExtent` is deprecated after Flutter v3.41 in favor of `scrollCacheExtent`; the cache area lays out children before/after the visible viewport even though they are not visible yet. — [Source](https://api.flutter.dev/flutter/widgets/ScrollView/cacheExtent.html); [Source](https://api.flutter.dev/flutter/widgets/ScrollView/scrollCacheExtent.html)
- `RepaintBoundary` creates a separate display list and contains repaints to the changing subtree; the engine may rasterize/cache a sufficiently complex static subtree behind one. `SliverGrid.builder` already adds repaint boundaries per child by default. — [Source](https://api.flutter.dev/flutter/widgets/RepaintBoundary-class.html); [Source](https://api.flutter.dev/flutter/widgets/SliverGrid/SliverGrid.builder.html)
- `IndexedStack` displays one child but sizes itself to the largest child and keeps children's state; Streamora only inserts visited tabs into it (`_visited` set), so tabs are lazy on first visit and then kept warm. — [Source](https://api.flutter.dev/flutter/widgets/IndexedStack-class.html); [Source](../../lib/app/shell.dart)
- Streamora's `EpisodeCard` uses `IntrinsicHeight`; Flutter docs explicitly call intrinsic passes expensive for grids/lists and recommend fixed cell sizes or an anchor cell instead. — [Source](../../lib/shared/widgets/cards.dart); [Source](https://docs.flutter.dev/perf/best-practices)
- Filtered lists and category maps are computed in Riverpod providers (`filteredMoviesProvider`, `filteredSeriesProvider`, `moviesByCategoryProvider`), i.e. cached until dependencies change; `DomainCategoryChips` still rebuilds a tuple list on every build, and search typing re-evaluates filtered providers. — [Source](../../lib/features/catalog/presentation/catalog_providers.dart); [Source](../../lib/features/catalog/presentation/catalog_widgets.dart)
- Flutter's docs advise against overriding `operator ==` on Widgets (O(N^2) rebuild comparisons), and Streamora's cards are `const` `StatelessWidget`s. — [Source](https://docs.flutter.dev/perf/best-practices); [Source](../../lib/shared/widgets/cards.dart)

### Inferences
- Apply now: keep `SliverGrid.builder` and `const` delegates; replace `IntrinsicHeight` in `EpisodeCard` with a fixed thumbnail height/aspect-based layout; avoid building the category tuple list in `build()` if search typing becomes janky; leave `IndexedStack` + `_visited` as-is.
- `prototypeItem`/`itemExtent` provide no benefit to the current poster grids (the delegate already fixes sizes); they could help a future episode *list* with uniform row heights.
- A modest `scrollCacheExtent` (e.g., around one viewport of extra layout) can smooth fast scrolling by building upcoming posters earlier, but it increases layout/decode work and memory; measure rather than guessing. Use the new name because `cacheExtent` is deprecated in current Flutter.
- Do not blanket-wrap every card in a new `RepaintBoundary`: the grid already adds them, and extra boundaries/layers cost memory. Consider one boundary around a complex static hero or the whole grid only if profiling shows repaint spillover.
- Keep shimmer confined to the loading skeleton (see section 3) so scrolling a loaded grid does not repaint animated layers.

### Gaps
- No Streamora profile-mode traces or frame-time numbers are available; no evidence of which specific widget causes jank yet.
- No official recommendation for an optimal `scrollCacheExtent` value on Android vs Windows.
- The fetched `IndexedStack` docs describe state retention but do not quantify memory cost of keeping multiple visited catalog grids mounted.

## 5. What Stremio, Kodi and Plex clients do for poster prefetch/thumbnails/fast scrolling

### Takeaway
Only Kodi has strong, directly citable documentation: it uses a URL-hash keyed, optimized local texture cache with lazy population, selective pre-generation, resize caps and automatic cleanup. Stremio's public docs confirm architecture but not poster prefetch details; a Plex support page URL returned 404, so no Plex-specific claims can be made reliably here.

### Cited Findings
- Kodi maintains a texture cache for **all** GUI artwork (online or local); the cache cannot be disabled. Original artwork URLs are stored in library DBs, and each device keeps a local thumbnail cache. — [Source](https://kodi.wiki/view/Artwork/Cache)
- Kodi hashes the artwork URL (CRC, e.g. `6a643bff`), saves an optimized copy in `userdata/Thumbnails` (PNG if transparency needed, JPG otherwise), and records details plus last-access time in `Textures.db`. — [Source](https://kodi.wiki/view/Artwork/Cache)
- Population is mostly "as and when needed" (first display), with exceptions such as thumbnails generated from video files; on load, Kodi swaps the URL for the cached version, updates access time, and re-checks local-file hashes after 24 hours. — [Source](https://kodi.wiki/view/Artwork/Cache)
- Cache images are capped to a 16:9 box (defaults 1280x720 for other art, 1920x1080 for fanart) and re-encoded in a decoder-friendly way; lowering caps is documented as a remedy for slow image loading/laggy navigation on low-powered devices. Kodi 22 adds automatic cleanup of images unused for 30 days; the Texture Cache Maintenance utility can pre-generate thumbnails and clean old ones. — [Source](https://kodi.wiki/view/Artwork/Cache); [Source](https://kodi.wiki/view/Advancedsettings.xml)
- Kodi's `advancedsettings.xml` exposes `imageres`, `fanartres`, `imagescalingalgorithm` and `imagequalityjpeg` (default quality 4; higher value = smaller thumbnails) as explicit tuning knobs. — [Source](https://kodi.wiki/view/Advancedsettings.xml)
- Stremio Web's official README describes a React UI with a Rust `stremio-core` engine compiled to WASM in a Web Worker, a PWA installable client, and sync of library/Continue Watching; it is GPL-2.0. No poster caching/prefetch behavior is documented there. — [Source](https://github.com/Stremio/stremio-web)
- A direct fetch of a Plex support article on optimized versions returned HTTP 404; no reliable Plex source was retrievable in this session. — [Source](https://support.plex.tv/articles/201251523-optimized-versions-of-my-media/)

### Inferences
- Kodi's pattern maps well to Streamora: stable URL key -> bounded, optimized local copy -> lazy population plus small lookahead prefetch -> periodic pruning; `cached_network_image` + a singleton `CacheManager` already provide most of this.
- `maxWidthDiskCache`/`maxHeightDiskCache` and `memCacheWidth`/`memCacheHeight` are Flutter's equivalents of Kodi's resize/re-encode strategy; `stalePeriod`/`maxNrOfCacheObjects` are its equivalent of cache cleaning.
- Stremio's GPL-2.0 license is incompatible with Streamora's stated MIT/Apache-2.0/BSD constraint for code reuse; only architectural ideas should be borrowed. — [Source](https://github.com/Stremio/stremio-web)

### Gaps
- No reliable source for Stremio's poster prefetch/thumbnail strategy was found (README only).
- No Plex source retrievable (404; websearch unavailable), so no Plex comparison is offered.
- No documented evidence of the exact Kodi-equivalent settings used by Flutter OTT apps in production.

## 6. Top low-risk wins, measurable effects, and Streamora code touched

### Takeaway
Prioritize resize limits, a singleton disk cache, bounded prefetch, and removal of intrinsic layout work. All are local changes to existing files, add no dependencies, introduce no telemetry, and can be verified with Flutter DevTools plus the existing screenshot test.

### Cited Findings
- Wins and the official mechanism supporting each:
  1. **Decode-size limits on posters**: add `memCacheWidth`/`memCacheHeight` (and optionally `maxWidthDiskCache`/`maxHeightDiskCache`) to `Artwork`; reduces decoded bytes and disk bytes. — [Source](https://pub.dev/documentation/cached_network_image/latest/cached_network_image/CachedNetworkImage-class.html); local touch: [Source](../../lib/shared/widgets/artwork.dart), [Source](../../lib/shared/widgets/cards.dart)
  2. **Singleton configured disk cache**: create one `CacheManager(Config(...))` with a generous poster `stalePeriod` and `maxNrOfCacheObjects`, pass it via `CachedNetworkImage.cacheManager`; do not create duplicates with the same key. — [Source](https://pub.dev/packages/flutter_cache_manager); local touch: [Source](../../lib/main.dart), [Source](../../lib/app/composition.dart), [Source](../../lib/shared/widgets/artwork.dart)
  3. **Bounded prefetch of the first rows**: `precacheImage(CachedNetworkImageProvider(...))` after catalog data loads, with matching provider keys; complete/failed futures handled via `onError`; keep N small to avoid OOM. — [Source](https://api.flutter.dev/flutter/widgets/precacheImage.html); local touch: [Source](../../lib/features/catalog/presentation/movies_screen.dart), [Source](../../lib/features/catalog/presentation/series_screen.dart), [Source](../../lib/app/shell.dart)
  4. **Platform-aware `imageCache`** in `main()` before `runApp`, measured with `currentSize`/`currentSizeBytes`; caution about OOM and cache refusal. — [Source](https://api.flutter.dev/flutter/painting/ImageCache-class.html); [Source](https://api.flutter.dev/flutter/widgets/precacheImage.html); local touch: [Source](../../lib/main.dart)
  5. **Correct image headers** via `httpHeaders`/custom `FileService` if some Xtream origins reject the default Dart UA; Streamora already has an okhttp UA for API traffic but images do not inherit it automatically. — [Source](https://pub.dev/documentation/cached_network_image/latest/cached_network_image/CachedNetworkImage-class.html); [Source](../../lib/shared/user_agent_client.dart)
  6. **Use `scrollCacheExtent` (not deprecated `cacheExtent`)** on the custom scroll views if fast scrolling still shows placeholder flashes; cache area lays out offscreen children. — [Source](https://api.flutter.dev/flutter/widgets/ScrollView/scrollCacheExtent.html); [Source](https://api.flutter.dev/flutter/widgets/ScrollView/cacheExtent.html); local touch: movies/series/live screens
  7. **Remove `IntrinsicHeight`** from `EpisodeCard` and avoid other intrinsic passes; verify with DevTools "Track layouts". — [Source](https://docs.flutter.dev/perf/best-practices); [Source](../../lib/shared/widgets/cards.dart)
  8. **Keep placeholders static and deterministic**: Skeletonizer only during data loading, gradient fallback per image; no new `shimmer`/`flutter_blurhash` dependencies, preserving screenshot runs. — [Source](https://pub.dev/packages/skeletonizer); [Source](../../lib/shared/widgets/artwork.dart); [Source](../../test/screenshots/screenshots_test.dart)
  9. **Keep lazy tab mounting and cached filters**: `IndexedStack` + `_visited` and Riverpod providers already avoid eager rebuilds; avoid moving filter/map computation back into `build()`. — [Source](https://api.flutter.dev/flutter/widgets/IndexedStack-class.html); [Source](../../lib/app/shell.dart); [Source](../../lib/features/catalog/presentation/catalog_providers.dart); [Source](https://docs.flutter.dev/perf/best-practices)
- Measurement guidance from official docs: use DevTools Performance/Network and profile mode; Flutter explicitly warns debug-mode timings are not representative. — [Source](https://docs.flutter.dev/perf/rendering-performance); [Source](https://docs.flutter.dev/perf/best-practices)

### Inferences
- Metrics to record per build before/after (locally only, no telemetry SDK): (a) time from catalog data ready to first fully painted poster row (DevTools timeline), (b) `imageCache.currentSizeBytes`/`currentSize` during a scripted scroll, (c) downloaded bytes on a cold run and a warm run of the same catalog (DevTools Network), (d) number of frames >16 ms during a scripted fast scroll in profile mode, (e) count of gradient fallbacks visible after warm cache, and (f) screenshot diff from `test/screenshots/screenshots_test.dart`. Expected directions: warm-run bytes fall toward zero when revalidation is honored; decode-cache size and re-decode count fall with resize limits; first-row latency falls with bounded prefetch.
- Lowest-risk ordering: (1) resize limits + singleton cache manager, (2) imageCache tuning + measurement, (3) bounded prefetch, (4) `IntrinsicHeight` removal, (5) optional `scrollCacheExtent` and headers. Items 1-3 touch the shared `Artwork` path, so verify Demo Mode and golden screenshots after each step.
- All proposed dependencies are already present or are Flutter SDK APIs; no new packages, no analytics, no M3U/EPG/debrid behavior, and no credentials/URLs in code are introduced.

### Gaps
- No baseline numbers exist, so "measurable effects" above are metrics and expected directions, **not** claimed measured percentages.
- The exact cache sizes/stale periods and prefetch count should be chosen after measuring on one low-end Android device and one Windows/MSIX build; official docs do not provide presets.
- Need to confirm whether changing `Artwork` fade/placeholder behavior affects existing screenshot goldens before enabling any animation-related change.
