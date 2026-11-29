# Caching and data-storage options for Streamora (2026)

## 1. What caching already exists in Streamora and its current packages, and what can be tuned without new dependencies

### Takeaway
Streamora already has three layers of caching, but all catalog data is either in-memory only or scoped to a Riverpod provider's lifetime: `CachedCatalogRepository` memoizes futures, `FutureProvider`s hold results in memory, and artwork is cached by `cached_network_image`/`flutter_cache_manager`. The biggest no-new-dependency wins are tuning `xtream_code_client` 2.x parser options, adding TTL/invalidation semantics to the existing memoizer, composing `RetryClient` into the existing `http.BaseClient`, and moving heavy sorting/parsing off the UI isolate.

### Cited Findings
**Current Streamora code**
- `CachedCatalogRepository` memoizes each `CatalogRepository` call in a `Map<String, Object>` of `Future`s, caches failures by removing them so a retry reloads, and exposes `clear()`; there is no TTL, no disk persistence, and no stale-data path ([cached_catalog_repository.dart](../../lib/features/catalog/domain/cached_catalog_repository.dart)).
- The wrapper is reconstructed inside `buildCatalogRepository(Ref)` from the active auth session (`XtreamSession` → `XtreamCatalogRepository`, `DemoSession` → `DemoCatalogRepository`), so its memoization map does not survive a session rebuild or process restart ([composition.dart](../../lib/app/composition.dart)).
- Catalog providers are plain `FutureProvider`s (`liveChannelsProvider`, `moviesProvider`, `seriesListProvider`, `movieDetailProvider.family`, `seriesDetailProvider.family`); `moviesProvider` and `seriesListProvider` sort the full lists on the calling isolate and the `filtered*Provider`s filter them synchronously in a `Provider` ([catalog_providers.dart](../../lib/features/catalog/presentation/catalog_providers.dart)).
- `XtreamCatalogRepository` passes `httpClient: UserAgentClient()` to `XtreamClient` and keeps `_vodById`/`_seriesById` maps populated only when `movies()`/`series()` have run; detail calls made before a full list load return empty detail objects ([xtream_catalog_repository.dart](../../lib/features/catalog/data/xtream_catalog_repository.dart)).
- `UserAgentClient` is a thin `http.BaseClient` that injects `User-Agent: okhttp/4.12.0` and delegates to an inner `http.Client`; this is the natural injection point for conditional headers, retries and timeouts without changing `xtream_code_client` ([user_agent_client.dart](../../lib/shared/user_agent_client.dart)).
- Demo Mode is fully local: `DemoCatalogRepository` loads `assets/demo/demo.json` via `rootBundle`, memoizes the decoded JSON and the per-item detail maps in memory, and needs no network or persistence ([demo_catalog_repository.dart](../../lib/features/catalog/data/demo_catalog_repository.dart), [pubspec.yaml](../../pubspec.yaml)).
- Artwork uses `CachedNetworkImage`; on session cleanup the app calls `DefaultCacheManager().emptyCache()`, i.e. image/file cache is already used and already cleared for privacy ([artwork.dart](../../lib/shared/widgets/artwork.dart), [session_cleanup.dart](../../lib/app/session_cleanup.dart)).
- Library, watch progress and watched flags are small JSON blobs in `SharedPreferencesAsync`: one `local_library_v1` string capped at 2000 items/100 folders, `watch_progress` capped by `ResumePolicy.maxEntries`, and `watched_items` capped at 5000 keys; they store local IDs only, not titles/URLs/credentials ([prefs_library_repository.dart](../../lib/features/library/data/prefs_library_repository.dart), [prefs_progress_repository.dart](../../lib/features/player/data/prefs_progress_repository.dart), [prefs_watched_repository.dart](../../lib/features/player/data/prefs_watched_repository.dart)).

**Package capabilities already available**
- `xtream_code_client` 2.0.1 (published 2026-02-18, MIT, unverified uploader) is a pure-Dart core depending on `http`, `json_annotation` and `xml`, with Android and Windows listed as supported platforms ([pub.dev](https://pub.dev/packages/xtream_code_client)).
- Its v2 README documents `ParseMode.lenient` as the default, structured `ParseWarning`s, `ApiResult<T>` with `data`, `warnings` and `meta` (`requestUri`, `statusCode`, headers, duration), `*Data()` convenience helpers, endpoint configurability and adaptive background parsing ([pub.dev](https://pub.dev/packages/xtream_code_client)).
- `XtreamClient` accepts `url`, optional `port`, `username`, `password`, `Client? httpClient`, `ParserOptions`, `EndpointConfig` and `ParseExecutor`; `close()` closes the underlying HTTP client ([API docs](https://pub.dev/documentation/xtream_code_client/latest/xtream_code_client/XtreamClient-class.html)).
- `ParserOptions` defaults are `ParseMode.lenient`, `BackgroundParsingMode.auto`, `jsonIsolateMinBytes = 131072` (128 KiB) and `xmlIsolateMinBytes = 98304` (96 KiB); in `auto` mode a payload is offloaded only when the response body is at least the threshold ([API docs](https://pub.dev/documentation/xtream_code_client/latest/xtream_code_client/ParserOptions-class.html)).
- The package README explicitly advises lowering thresholds when UI jank appears and raising them when isolate overhead dominates ([pub.dev](https://pub.dev/packages/xtream_code_client)).
- `http` 1.6.0 recommends injectable `Client` instances and `BaseClient` wrappers for composable behavior, ships `RetryClient` (default: retry 503 up to three times, 500 ms initial delay, ×1.5 backoff), and supports `AbortableRequest`; `IOClient` is the default native client ([pub.dev](https://pub.dev/packages/http)).
- `package:http`'s own comparison table marks `IOClient` (Android/iOS/Linux/macOS/Windows) as having no built-in HTTP caching, while platform clients such as `cronet_http` (Android) and `cupertino_http` (iOS/macOS) do cache ([pub.dev](https://pub.dev/packages/http)).
- `flutter_cache_manager` 3.5.0 (MIT) caches files using `Cache-Control`/ETag, exposes `stalePeriod`, `maxNrOfCacheObjects`, `getFileStream` (cached result first, updated result later), and stores files in the app cache/temp directory with metadata in sqflite on Android/iOS/macOS and plain JSON on other platforms including Windows ([pub.dev](https://pub.dev/packages/flutter_cache_manager)).
- `shared_preferences` 2.5.6 (BSD-3-Clause) supports only `int`, `double`, `bool`, `String` and `List<String>`, explicitly warns that disk persistence is not guaranteed when a write returns, and stores Windows data in the roaming AppData directory ([pub.dev](https://pub.dev/packages/shared_preferences)).
- Flutter's isolate guide lists parsing/decoding large data files and reading local databases as common isolate use cases, and documents `Isolate.run`/`compute` (short-lived) plus long-lived workers for repeated work ([Flutter docs](https://docs.flutter.dev/perf/isolates)).

### Inferences
- A 10k-item catalog response will exceed the 128 KiB JSON threshold, so `BackgroundParsingMode.auto` likely already offloads the largest list responses; the tunable part is whether smaller category/detail payloads still cause jank and whether isolate overhead dominates for repeated detail fetches.
- Because `ApiResult.meta` carries headers and duration but `*Data()` helpers discard it, switching a few repository calls to the `ApiResult` methods would give diagnostics (and potential access to `ETag`/`Last-Modified`) with no package change; it does not itself add cache validation.
- Wrapping `UserAgentClient` with `RetryClient` (or the reverse) and then wrapping that in `IOClient` with an explicitly configured `dart:io` `HttpClient` would add retries/timeouts while preserving the exact `http.Client` contract `XtreamClient` expects; the precise timeout wiring should be verified against the Dart `HttpClient` API during implementation.
- A TTL + stale-while-revalidate decorator can be implemented purely inside `CachedCatalogRepository`: serve the last successful `Future`/value immediately, start a background refresh, and keep failures non-destructive. This would remove repeated network waits during navigation but would not survive a restart.
- Sorting/filtering 10k entries inside `catalog_providers.dart` is a plausible UI-jank source; moving the sort into `Isolate.run` (or `compute` for compatibility) follows the Flutter guidance and does not require new packages.
- `SharedPreferences` is appropriate for the current small ID blobs but is a poor fit for a 10k-item catalog blob: it has no query support, rewrites the whole string on every change, and gives no persistence guarantee.

### Gaps
- No official guide for the `xtream_code_client` 2.x `docs/` pages was reachable: the GitHub blob/raw URLs returned 404, so parser/performance details were taken from pub.dev README and generated API docs instead.
- No direct measurement of Streamora's actual payload sizes, jank, or isolate overhead was available; threshold changes need benchmarking with a synthetic 10k-item fixture rather than a real provider.
- Riverpod 3's official cache/timing documentation URL returned 404 and web search was unavailable (HTTP 402), so claims about Riverpod provider-cache lifetime are based on the local provider code and general Riverpod behavior, not a fetched official page.

## 2. Persistent local stores suitable for a catalog cache and local library (license, maintenance, platforms, native code/CI, queries, testability, migration cost)

### Takeaway
For a 10k-item snapshot on Android + Windows/MSIX, `sembast` is the lowest-risk pure-Dart option and `Hive CE` is the best-supported actively maintained pure-Dart alternative; `Drift` is the strongest query/migration choice but adds SQLite native packaging. `ObjectBox` and `Isar 3` have native cores and code generation, with Isar 4 explicitly not production-ready in 2026.

### Cited Findings
**Isar**
- `isar` stable is 3.1.0+1 published 2023-04-25; its 4.0.0-dev.14 prerelease was published 2023-08-21, is marked "outdated" on pub.dev, and the v4 README states "ISAR V4 IS NOT READY FOR PRODUCTION USE — If you want to use Isar in production, please use the stable version 3" ([pub.dev](https://pub.dev/packages/isar), [v4 page](https://pub.dev/packages/isar/versions/4.0.0-dev.14)).
- Isar is Apache-2.0, verified publisher `isar.dev`, lists Android and Windows among supported platforms, and documents composite/multi-entry indexes, full-text search, typed queries, watchers, ACID semantics and multi-isolate support ([pub.dev](https://pub.dev/packages/isar)).
- It requires `isar_flutter_libs` (native Isar Core), `isar_generator` and `build_runner`; unit tests need `Isar.initializeIsarCore(download: true)` and `flutter test -j 1` to avoid breaking automatic binary downloads ([pub.dev](https://pub.dev/packages/isar)).

**Hive CE**
- `hive_ce` 2.24.0 was published 2026-11-19 by verified publisher `iodesignteam.com` with Apache-2.0/BSD-3-Clause licensing and Android + Windows support ([pub.dev](https://pub.dev/packages/hive_ce)).
- It is a pure-Dart key-value store with "NO native dependencies", built-in encryption, `IsolatedHive` isolate support, lazy boxes, generated adapters (including for external classes/Freezed), and a DevTools inspector extension ([pub.dev](https://pub.dev/packages/hive_ce)).
- Hive CE reports 11.8× faster batch writes and 9.2× faster reopening of large boxes than Hive v2 for 1 MiB values (package-published benchmark) ([pub.dev](https://pub.dev/packages/hive_ce)).
- The documented API is map-like `box.put()/box.get()` over boxes; the feature list advertises no secondary-index/query engine comparable to SQL ([pub.dev](https://pub.dev/packages/hive_ce)).

**Drift**
- `drift` 2.35.4 was published 2026-11-08 by verified publisher `simonbinder.eu`, is a Flutter Favorite, MIT licensed, and lists Android + Windows support ([pub.dev](https://pub.dev/packages/drift)).
- Drift is built on SQLite, supports SQL and Dart DSL queries, joins, transactions, schema migrations, batched updates, reactive query streams, DAOs, and built-in threading/isolate support ([pub.dev](https://pub.dev/packages/drift)).
- Its declared dependencies include `sqlite3` (along with `path`, `async`, `collection`), i.e. a native SQLite engine is involved on native platforms ([pub.dev](https://pub.dev/packages/drift)).

**sembast**
- `sembast` 3.10.1 was published 2026-11-09 by verified publisher `tekartik.com`, is BSD-3-Clause, pure Dart with no plugin needed, and explicitly supports Android/Windows/Linux/macOS/iOS ([pub.dev](https://pub.dev/packages/sembast)).
- A sembast database is a single append-only JSON-lines file with automatic compaction; opening loads the whole database into memory ("the slow part"), so the documented pattern is to open once at startup and keep the `Database` object ([pub.dev](https://pub.dev/packages/sembast)).
- It supports stores with `int`/`String` keys, `Finder` filters and `SortOrder`s, transactions, change listeners, triggers, encryption via a user codec, and an in-memory `databaseFactoryMemory` factory for unit tests ([pub.dev](https://pub.dev/packages/sembast)).
- The README documents JSON-compatible value types (`Map<String, Object?>`, `List`, `String`, `num`, `bool`, `Blob`, `Timestamp`) and notes that `DateTime` must be converted to `Timestamp`/int/String and custom classes must be mapped manually ([pub.dev](https://pub.dev/packages/sembast)).
- Sembast recommends `getApplicationSupportDirectory()` on Flutter (Documents is user-visible on desktop) and warns that two isolates/processes writing the same file lose data unless using `sembast_sqflite` ([pub.dev](https://pub.dev/packages/sembast)).

**ObjectBox**
- `objectbox` 5.3.2 was published 2026-05-20 by verified publisher `objectbox.io`, with a 6.0.0-rc.1 prerelease; it is Apache-2.0 for the Dart repository code, and its README points to a separate licensing page for other ObjectBox components ([pub.dev](https://pub.dev/packages/objectbox)).
- It lists Android/Windows, ACID storage, relations, queries across relations, schema migration and offline-first behavior; the README's "10× faster than SQLite" benchmark is dated 2021-09-11 and is a vendor-published benchmark ([pub.dev](https://pub.dev/packages/objectbox)).
- Flutter setup requires `objectbox_flutter_libs` (native library), `build_runner` and `objectbox_generator`; unit tests on the developer machine require downloading the native library via an `install.sh` bash script, and native/Dart deployments must ship the ObjectBox C shared library (Windows: working directory or `%WINDIR%\system32`) ([pub.dev](https://pub.dev/packages/objectbox)).
- ObjectBox Sync is advertised as a separate feature that "requires access to the Sync feature" ([pub.dev](https://pub.dev/packages/objectbox)).

### Inferences
- For a catalog snapshot that is rewritten wholesale after refresh and only filtered in memory by Streamora today, sembast's lack of indexes is acceptable; its in-memory loading and whole-DB JSON file are acceptable at ~10k items but should be measured on a low-end Android device.
- Hive CE is the more future-proof pure-Dart choice (recent releases, active publisher) but requires explicit key design (e.g. one box for catalog entries, one metadata box) and manual scans/filters because no query engine is advertised.
- Drift would pay off only if Streamora later needs SQL-style filter/sort/pagination, full-text search, or robust schema migrations; its SQLite native dependency is the main packaging/CI cost on Windows/MSIX.
- ObjectBox and Isar both add native libraries plus code generation, increasing CI and MSIX packaging complexity; ObjectBox's performance claim is old vendor data and should not be treated as a 2026 independent benchmark.
- Isar 3 is stable but its last stable publish is from 2023 while v4 remains explicitly non-production, so adopting it now carries a maintenance/upgrade risk disproportionate to Streamora's needs.
- Migrating the existing `SharedPreferences` blobs into any of these stores is a data-shape change (JSON blob → records), so each repository should keep its existing interface and injectable reader/writer to allow incremental migration and tests.

### Gaps
- No independent 2026 benchmark comparing these five stores on a 10k-item Flutter catalog was found; all performance figures here are vendor/publisher claims.
- Exact MSIX bundling requirements for `sqlite3.dll` (Drift) and the ObjectBox/Isar native binaries were not verified from official MSIX documentation; treat as a packaging risk to validate in CI, not a confirmed blocker.
- Hive CE's full transaction/durability semantics and sembast's practical memory ceiling for 10k+ items were not benchmarked.

## 3. HTTP-layer caching: conditional requests, cache-control, retries/timeouts, and `dio` vs `http` + `flutter_cache_manager`

### Takeaway
Conditional requests rely on `ETag`/`If-None-Match` or `Last-Modified`/`If-Modified-Since` and a `304` with no body; `xtream_code_client` exposes no direct cache API but does accept an injectable `http.Client`, so the current stack can gain retries, timeouts, and even a custom validation layer without switching libraries. `dio` offers richer interceptors and a built-in isolate transformer, but is not directly compatible with the package's `http.Client` injection point.

### Cited Findings
- MDN defines fresh vs stale responses by age, with `Cache-Control: max-age=<seconds>`; a stale response is not discarded but revalidated with a conditional request ([MDN HTTP caching](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Caching)).
- Validation uses `If-Modified-Since` or `If-None-Match`; the server replies `304 Not Modified` with no body when nothing changed, and the client reuses the stored response ([MDN HTTP caching](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Caching)).
- `ETag` is an arbitrary server-generated validator; when both `If-None-Match` and `If-Modified-Since` are present, `If-None-Match` takes precedence, and RFC 9110 prefers sending both `ETag` and `Last-Modified` on `200` responses ([MDN HTTP caching](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Caching)).
- `Cache-Control: no-cache` forces revalidation (allowing `304`), whereas `no-store` prevents storage; for personalized responses MDN recommends `no-cache, private` ([MDN HTTP caching](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Caching)).
- For resources whose URL cannot be changed (API endpoints), MDN recommends `no-cache` plus `ETag`/`Last-Modified` so clients can receive `304` instead of a full body ([MDN HTTP caching](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Caching)).
- `package:http`'s `IOClient` does not cache; `RetryClient` retries failing requests (default 503, 3 retries, 500 ms then ×1.5); `BaseClient` wrappers can add behavior, and `AbortableRequest` supports cancellation ([pub.dev](https://pub.dev/packages/http)).
- `flutter_cache_manager` honors `Cache-Control`/ETag for files, returns cached files before starting an update via `getFileStream`, and lets apps configure `stalePeriod` and `maxNrOfCacheObjects`; files live in the cache directory and may be deleted by the OS ([pub.dev](https://pub.dev/packages/flutter_cache_manager)).
- `dio` 5.11.1 (MIT, published 2026-09-04) supports interceptors that can short-circuit with `handler.resolve()` (e.g. serve a cached response), configurable connect/send/receive/transform timeouts, `CancelToken`, custom adapters, and a `BackgroundTransformer` that calls `jsonDecode` in an isolate when the response exceeds 50 KB ([pub.dev](https://pub.dev/packages/dio)).
- The dio README links to an official example implementing a custom cache interceptor, confirming interceptors are the intended extension point ([pub.dev](https://pub.dev/packages/dio)).
- `xtream_code_client`'s documented `XtreamClient` constructor has no cache, ETag, timeout or retry parameters; its injection points are `httpClient`, `parserOptions`, `endpointConfig` and `ParseExecutor` ([API docs](https://pub.dev/documentation/xtream_code_client/latest/xtream_code_client/XtreamClient-class.html)).
- `ApiResult.meta` exposes response headers and duration, but Streamora currently calls the `*Data()` helpers, which return only `data` ([pub.dev](https://pub.dev/packages/xtream_code_client), [xtream_catalog_repository.dart](../../lib/features/catalog/data/xtream_catalog_repository.dart)).

### Inferences
- Because the Xtream API endpoints include credentials in the URL and providers rarely emit standard `Cache-Control`/`ETag`, server-side HTTP caching cannot be assumed; unconditional freshness with a client-side TTL and a manual "refresh" action is more robust than relying on validators alone.
- If a provider does return `ETag`/`Last-Modified`, a custom `BaseClient` in `user_agent_client.dart` could store validators per request URL and add `If-None-Match`/`If-Modified-Since`, then reuse the last body on `304`; this keeps `xtream_code_client` unchanged but must avoid logging/caching credentials embedded in URLs.
- `RetryClient` is the minimal change for resilience; retries should be limited and non-idempotent endpoints avoided, and it must be combined with a timeout to avoid stalling on a slow provider.
- `flutter_cache_manager` is appropriate for posters/artwork (and Streamora already uses it transitively via `cached_network_image`), but it is a file cache keyed by URL, not a structured catalog-response cache; using it for JSON responses would add file/JSON parsing overhead and a sqflite dependency on Windows would not apply there (JSON metadata on Windows).
- Replacing `http` with `dio` would require either reimplementing the Xtream endpoints or writing a `dio`-to-`http.Client` adapter; that is a larger refactor with little benefit while `http`'s composable `BaseClient` can satisfy caching, retries and timeouts.
- Storing validators/TTL metadata alongside the cached catalog snapshot (in the Phase 1 store) is more useful than HTTP-only caching because it lets the app render stale data instantly and refresh in the background.

### Gaps
- No Xtream provider behavior data was available: it is unknown whether real Xtream endpoints emit `ETag`, `Last-Modified` or `Cache-Control` at all, so conditional-request support must be designed as opportunistic.
- The `xtream_code_client` performance-tuning and configuration guides linked from its README could not be fetched (GitHub 404), so claims about threshold presets are limited to the README and generated API docs.
- Whether `UserAgentClient` currently closes all composed clients correctly after adding wrappers needs an implementation check (`RetryClient` and `IOClient` have their own `close()`).

## 4. Patterns from mature media apps for catalog refresh, TTL/stale-while-revalidate, offline data and incremental updates

### Takeaway
The clearest documented mature-app pattern is Kodi's separation of an opt-in/manual incremental "Update library" scan from a targeted "Refresh" of existing metadata, backed by a local SQLite database; Stremio's public shell shows incremental updater behavior but no documented catalog TTL. No reliable Plex client architecture source was reachable.

### Cited Findings
- Kodi stores library, add-on, EPG, texture and PVR data in several SQLite databases ([Kodi wiki: Library](https://kodi.wiki/view/Library)).
- Kodi supports "Update library on startup" (opt-in), manual "Update Library", scheduled add-on updates, and scanning a single source to avoid the lengthy full-library scan ([Kodi wiki: Updating or removing videos](https://kodi.wiki/view/Updating_or_removing_videos)).
- Kodi distinguishes adding newly found titles from "Refresh" operations that update existing entries' metadata/artwork, and uses "Clean Library" to remove stale entries after source removal ([Kodi wiki: Updating or removing videos](https://kodi.wiki/view/Updating_or_removing_videos)).
- Kodi's Event Log records files missed during an Update Library, i.e. refresh outcomes are observable rather than silent ([Kodi wiki: Updating or removing videos](https://kodi.wiki/view/Updating_or_removing_videos)).
- Stremio's desktop shell is a Qt5 host that loads the web UI from `https://app.strem.io` and normally starts a local streaming server; its updater supports forced checks and a `--autoupdater-force-full` flag to force a full update instead of the default partial update ([Stremio/stremio-shell README](https://github.com/Stremio/stremio-shell)).
- Streamora's own Demo Mode is an offline snapshot loaded from a bundled asset and memoized in memory; it never touches a provider endpoint ([demo_catalog_repository.dart](../../lib/features/catalog/data/demo_catalog_repository.dart)).

### Inferences
- Kodi's model maps well to Streamora: (a) load a persisted catalog snapshot immediately at startup, (b) refresh incrementally/TTL-based in the background, (c) keep "refresh this item's detail" separate from "rescan everything", and (d) expose refresh failures to users.
- A per-section TTL and a manual "Refresh catalog" action mirror Kodi's automatic-vs-manual update choice and avoid hammering large Xtream lists on every launch.
- Demo Mode should remain a read-only asset-backed repository: persisting demo items into the real catalog cache would blur the privacy boundary and make demo snapshots differ across installs.
- Stremio's partial-vs-full updater is an analogy for snapshot replacement vs incremental repair, but it is application-update machinery, not evidence about catalog TTL; it should not be cited as proof of a media-catalog cache algorithm.

### Gaps
- `docs.stremio.com` failed with a transport error and the Stremio shell repository does not document catalog caching/TTL, so no reliable Stremio catalog-refresh algorithm was found.
- Plex support article URLs returned 404 and web search failed (HTTP 402), so no citable Plex client catalog-refresh pattern was obtained.
- No authoritative source was found for stale-while-revalidate as implemented in native mobile/desktop media apps (the term is primarily an HTTP/CDN pattern).

## 5. Low-risk quick wins vs larger refactors, and what Streamora code each option would replace

### Takeaway
Start with no-new-dependency changes inside `XtreamCatalogRepository`, `UserAgentClient`, `CachedCatalogRepository` and `catalog_providers.dart`; then add a pure-Dart snapshot store (sembast first, Hive CE alternative) behind the existing `CatalogRepository` interface; reserve Drift/ObjectBox and any `dio` migration for later, feature-driven work.

### Cited Findings
- Parser thresholds are configurable via `ParserOptions` (128 KiB JSON/96 KiB XML defaults) and the package explicitly recommends lowering them when jank appears ([API docs](https://pub.dev/documentation/xtream_code_client/latest/xtream_code_client/ParserOptions-class.html), [pub.dev](https://pub.dev/packages/xtream_code_client)).
- `RetryClient`, `BaseClient` composition and `AbortableRequest` are already part of `package:http`, which Streamora uses ([pub.dev](https://pub.dev/packages/http)).
- Flutter recommends `Isolate.run`/`compute` for large JSON parsing and database reads, and long-lived isolates for repeated work ([Flutter docs](https://docs.flutter.dev/perf/isolates)).
- sembast and Hive CE are pure Dart with Android/Windows support, in-memory test options/box APIs, and permissive licenses ([sembast](https://pub.dev/packages/sembast), [hive_ce](https://pub.dev/packages/hive_ce)).
- Drift provides type-safe SQL, migrations and isolate support but depends on native SQLite; ObjectBox requires a native C library and generated code ([drift](https://pub.dev/packages/drift), [objectbox](https://pub.dev/packages/objectbox)).
- `shared_preferences` supports only simple values and gives no post-return disk guarantee ([pub.dev](https://pub.dev/packages/shared_preferences)).
- `flutter_cache_manager` already handles artwork caching and is cleared on session cleanup in Streamora ([pub.dev](https://pub.dev/packages/flutter_cache_manager), [session_cleanup.dart](../../lib/app/session_cleanup.dart)).

### Inferences
**Low-risk quick wins (no new dependencies)**
- Pass explicit `parserOptions: ParserOptions(mode: ParseMode.lenient, backgroundParsingMode: BackgroundParsingMode.auto, jsonIsolateMinBytes: ...)` when constructing `XtreamClient` in `XtreamCatalogRepository`; tune with a synthetic large catalog and keep the defaults if isolate overhead dominates.
- Replace the `*Data()` calls with `ApiResult`-returning calls where diagnostics matter, logging only status/duration/validator presence — never headers containing credentials — to decide whether conditional requests are even possible for a provider.
- Compose `RetryClient` around `UserAgentClient` (or vice versa) in `user_agent_client.dart`, with bounded retries and an explicit connection timeout; this changes only the injected `http.Client`.
- Give `CachedCatalogRepository` timestamps/TTL plus `refresh()`/`invalidate()` and a stale-while-revalidate path: serve the memoized value immediately, refresh in the background, preserve last-good data on network failure, and clear the cache on account switch.
- Move the full-list sort in `moviesProvider`/`seriesListProvider` to `Isolate.run` (or `compute`) if profiling shows jank; keep the synchronous filters for small filtered subsets or move them into the same worker.
- Tune artwork caching via a single configured `CacheManager` (`stalePeriod`, `maxNrOfCacheObjects`) only if poster churn is a problem; keep `DefaultCacheManager().emptyCache()` on logout.

**Medium refactors (one pure-Dart dependency)**
- Add a `CatalogSnapshotStore` implemented with sembast (lowest native/CI risk) or Hive CE (most actively maintained) that stores normalized `Movie`/`Series`/`LiveChannel`/category records plus `fetchedAt` and an opaque account key; `CachedCatalogRepository` becomes a disk-backed decorator over `XtreamCatalogRepository`. `CatalogRepository`, `catalog_providers.dart`, `DemoCatalogRepository` and `buildCatalogRepository` keep their interfaces; Demo Mode bypasses the snapshot store.
- Optionally migrate the three `SharedPreferences` JSON blobs (library/progress/watched) to the same store for incremental writes; the repository interfaces and injectable reader/writer pattern make this incremental.
- Key cache entries by a hash of the account identity, never raw credentials, server URLs or player URLs; keep the "local IDs only" privacy property of the existing progress/watched repositories ([prefs_watched_repository.dart](../../lib/features/player/data/prefs_watched_repository.dart)).

**Larger refactors (defer)**
- Drift: adopt only if Streamora needs real indexes, pagination, full-text search or schema migrations; this replaces the snapshot store and requires validating SQLite packaging on Windows/MSIX in CI.
- ObjectBox: adopt only if measured object-query performance is critical and the team accepts native library + codegen + MSIX bundling overhead.
- Isar: avoid 4.x prerelease; 3.x is stable but unmaintained-looking since 2023 relative to alternatives.
- `dio` interceptors: do not migrate just for caching; `xtream_code_client` consumes `http.Client`, so this would replace the client/package integration, not just `user_agent_client.dart`.

**Recommendation for Android + Windows (including MSIX)**
- Phase 0: parser tuning, bounded retries/timeouts, TTL/stale-while-revalidate in the existing memoizer, isolate-based sorting, and careful diagnostics via `ApiResult.meta`.
- Phase 1: add sembast as the catalog snapshot store (pure Dart, no native binary to bundle in MSIX, in-memory factory for tests); use Hive CE instead if long-term maintenance/tooling outweighs sembast's simpler file model. Keep Demo Mode asset-only.
- Phase 2: revisit Drift only when query/migration needs justify SQLite packaging; keep ObjectBox/Isar and `dio` out of scope unless a measured bottleneck demands them.
- All options must remain telemetry-free and must not introduce analytics; none of the recommended packages imply analytics by themselves.

### Gaps
- No measured 10k-item baseline exists in the repo notes, so the ordering of Phase 0 vs Phase 1 impact is an engineering judgment, not a benchmark result.
- No source was available for whether MSIX packaging automatically includes plugin native libraries for Drift/ObjectBox/Isar; this must be validated in a Windows build pipeline before choosing those options.
- The exact Riverpod 3 API for keeping a `FutureProvider` result alive/invalidating it was not fetched, so the proposed TTL layer should be implemented at the repository level (as described) rather than relying on undocumented Riverpod behavior.
