# Artwork cache

> Nota: el redimensionado en disco de este escenario fue revertido por `10-artwork-regression`; se conserva el tamaño acotado de decodificación en memoria.

Scenario: bounded poster decodes at display size
- Given a poster rendered inside constrained 140x210 box at 2x device pixel ratio
- When `Artwork` builds
- Then `CachedNetworkImage` receives `memCacheWidth` 280 and `memCacheHeight` 420 and matching disk limits

Scenario: unbounded artwork keeps current behavior
- Given artwork whose parent supplies an unbounded width or height
- When `Artwork` builds
- Then no cache size parameters are passed and the gradient fallback is unchanged

Scenario: one cache manager serves artwork and logout
- Given a cached remote image
- When the user signs out
- Then `imageCacheClearerProvider` empties the same `CacheManager` instance used by `Artwork`

Scenario: cache policy is explicit
- Given the installed `flutter_cache_manager` 3.5.0 defaults
- When the shared manager is created
- Then `stalePeriod` is 30 days and `maxNrOfCacheObjects` is 200, matching those defaults
