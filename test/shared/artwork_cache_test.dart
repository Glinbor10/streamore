import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/app/session_cleanup.dart';
import 'package:streamora/shared/widgets/artwork_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final tempDir = Directory.systemTemp.createTempSync('streamora-cache-test');
  tearDownAll(() => tempDir.deleteSync(recursive: true));

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tempDir.path,
    );
  });

  test('artwork cache uses the explicit shared policy', () {
    final config = artworkCacheManager.config;

    expect(config.cacheKey, 'streamora-artwork');
    expect(config.stalePeriod, const Duration(days: 30));
    expect(config.maxNrOfCacheObjects, 200);
  });

  test('logout clearer empties the shared artwork cache', () async {
    const key = 'https://example.test/poster.jpg';
    final file = await artworkCacheManager.putFile(
      key,
      Uint8List.fromList([1, 2, 3]),
    );
    expect(file.existsSync(), isTrue);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(imageCacheClearerProvider)();

    expect(file.existsSync(), isFalse);
    expect(await artworkCacheManager.getFileFromCache(key), isNull);
  });
}
