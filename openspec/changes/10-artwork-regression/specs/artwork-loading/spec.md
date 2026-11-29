# Artwork loading

Scenario: bounded artwork decodes at display size without disk resizing
- Given an image inside a constrained 140x210 box at 2x device pixel ratio
- When `Artwork` builds
- Then `CachedNetworkImage` receives `memCacheWidth` 280 and `memCacheHeight` 420
- And `maxWidthDiskCache` and `maxHeightDiskCache` are null

Scenario: Xtream image requests use the API user agent
- Given `Artwork` with a non-empty remote `imageUrl`
- When `CachedNetworkImage` builds
- Then `httpHeaders` contains `User-Agent` equal to `xtreamUserAgent`
- And the shared `artworkCacheManager` is still used

Scenario: unbounded artwork keeps current behavior
- Given artwork whose parent supplies an unbounded width or height
- When `Artwork` builds
- Then no cache size parameters are passed
- And the gradient fallback is unchanged

Scenario: logout still clears the same cache
- Given a cached remote image
- When the user signs out
- Then `imageCacheClearerProvider` empties the `CacheManager` used by `Artwork`

Scenario: no visual regression
- Given the screenshot suite generated from this branch
- When compared byte by byte with the `main` baseline
- Then every existing PNG is identical
