# 08-performance-wave-1: design

## Baseline instrumentation

New `lib/shared/perf/perf_metrics.dart` with:

- `const bool perfInstrumentationEnabled = bool.fromEnvironment('streamora.perf', defaultValue: false);`
- `void perfMark(String name)` that calls `Timeline.startSync(name)` followed by `Timeline.finishSync()` only when the flag is true, so release builds have no instrumentation cost.
- Stable mark names: `streamora.process.start`, `streamora.mediacit.ready`, `streamora.first.frame`, `streamora.home.ready`.

Call sites:

- `main.dart`: after `WidgetsFlutterBinding.ensureInitialized()`, after `MediaKit.ensureInitialized()`, and in a `WidgetsBinding.addPostFrameCallback` registered right after `runApp` so it fires on the first frame only.
- `app/router.dart`: when the redirect first allows `/` after `authControllerProvider` leaves the loading state.

The protocol is documented in `docs/PERFORMANCE.md`: profile mode, `--dart-define=streamora.perf=true`, five repetitions, median and p95, network disabled for the local-only scenario, and aggregated numbers only. No URL, credential, `license.json` content or provider metadata is written to logs or artifacts.

## Artwork decoding and cache manager

`lib/shared/widgets/artwork.dart`:

- Wrap only the `CachedNetworkImage` branch in a `LayoutBuilder`.
- When `constraints.hasBoundedWidth` and `constraints.hasBoundedHeight`, compute `scale = MediaQuery.devicePixelRatioOf(context)` and pass:
  - `memCacheWidth = (constraints.maxWidth * scale).round().clamp(1, 1024)`
  - `memCacheHeight = (constraints.maxHeight * scale).round().clamp(1, 1024)`
  - `maxWidthDiskCache` and `maxHeightDiskCache` with the same values.
- When either dimension is unbounded, leave all four parameters null so current behavior is preserved.
- Keep the existing deterministic gradient as `placeholder` and `errorWidget`; do not add blurhash, shimmer or fade changes.

New `lib/shared/widgets/artwork_cache.dart` exposes a single `CacheManager` created with `Config('streamora-artwork', stalePeriod: const Duration(days: 30), maxNrOfCacheObjects: 200)`. These values match the installed `flutter_cache_manager` 3.5.0 IO defaults, verified in its `_config_io.dart:14-15`, so this phase makes the policy explicit without changing it. `Artwork` passes this manager to `CachedNetworkImage`.

`app/session_cleanup.dart` changes `imageCacheClearerProvider` to call the same manager's `emptyCache()`. The injectable provider shape and its test overrides stay unchanged, so logout still fails closed and remains best effort after credentials are removed.

## EpisodeCard layout

`lib/shared/widgets/cards.dart:195`: replace `IntrinsicHeight` with a `Stack` whose non-positioned child is the existing `Row` (with a 160 px placeholder for the thumbnail) and whose positioned child is the 160 px thumbnail filling top to bottom. The row's explicit `crossAxisAlignment: stretch` is removed so it uses the default `center`: with `stretch`, a flex row inside the loose `Stack` fills the entire available height (592 px in the test viewport) instead of hugging its children. With `center`, the row height is driven only by the text column, which is exactly the height `IntrinsicHeight` resolved today, so no magic constant is introduced.

A widget test with representative content (number, title, 45 min duration, two-line plot and watched toggle) records a body height of 127 px and asserts that value stays unchanged. Generated screenshots under `test/screenshots` must be byte-identical.

## Risks

- A custom `CacheManager` key would leave logout unable to clear cache if the provider is not updated; the shared manager and its test cover this.
- Bounded decode sizes depend on parent constraints; unbounded callers keep the current path and are verified by existing screenshot tests.
- Restructuring the episode card can change row height; the 127 px regression test and screenshot parity gate the change.
- Dev-only marks must not become telemetry; the flag is compile-time and no transport code is added.
