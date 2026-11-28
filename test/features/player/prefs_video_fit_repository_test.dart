import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/player/data/prefs_video_fit_repository.dart';
import 'package:streamora/features/player/domain/video_fit.dart';

void main() {
  late String? blob;
  late PrefsVideoFitRepository repo;

  setUp(() {
    blob = null;
    repo = PrefsVideoFitRepository(
      reader: () async => blob,
      writer: (value) async => blob = value,
    );
  });

  test('defaults to filling the screen when nothing is stored', () async {
    expect(await repo.get(), VideoFitMode.fill);
  });

  test('saves and restores the chosen fit', () async {
    await repo.save(VideoFitMode.fit);
    expect(blob, 'fit');
    expect(await repo.get(), VideoFitMode.fit);

    await repo.save(VideoFitMode.fill);
    expect(blob, 'fill');
    expect(await repo.get(), VideoFitMode.fill);
  });

  test('unknown values fall back to fill', () async {
    blob = 'stretched';
    expect(await repo.get(), VideoFitMode.fill);
  });
}
