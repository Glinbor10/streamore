import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Single disk cache used by every remote artwork in the app.
final CacheManager artworkCacheManager = CacheManager(
  Config(
    'streamora-artwork',
    stalePeriod: const Duration(days: 30),
    maxNrOfCacheObjects: 200,
  ),
);

/// Empties the artwork cache. Used by logout and injectable in tests.
Future<void> clearArtworkCache() => artworkCacheManager.emptyCache();
