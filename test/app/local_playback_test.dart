import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/app/composition.dart';
import 'package:streamora/app/download_button.dart';
import 'package:streamora/app/downloads.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/player/domain/playback.dart';
import 'package:streamora/features/player/presentation/player_providers.dart';

import 'download_fakes.dart';

void main() {
  test('the player finds files saved by the downloads feature', () async {
    final fake = FakeDownloads();
    await fake.manager.init();
    final container = ProviderContainer(
      overrides: [
        ...appOverrides,
        downloadManagerProvider.overrideWithValue(fake.manager),
      ],
    );
    addTearDown(container.dispose);
    final lookup = container.read(localFileLookupProvider);

    expect(await lookup('movie:1'), isNull);

    await fake.manager.enqueue(
      const DownloadItem(
        kind: PlaybackKind.movie,
        id: 1,
        title: 'Sintel',
        extension: 'mp4',
      ),
    );
    await Future<void>.delayed(Duration.zero);
    fake.engine.gates.single.complete();
    await Future<void>.delayed(Duration.zero);

    expect(await lookup('movie:1'), '/dl/movie_1.mp4');
  });

  test('the player gets a download button for movies, none for live TV', () {
    final container = ProviderContainer(overrides: [...appOverrides]);
    addTearDown(container.dispose);
    final build = container.read(downloadButtonBuilderProvider)!;

    expect(
      build(
        const PlaybackTarget(
          kind: PlaybackKind.movie,
          id: 1,
          title: 'Sintel',
          url: 'http://h/1.mp4',
        ),
      ),
      isA<DownloadButton>(),
    );
    expect(
      build(
        const PlaybackTarget(
          kind: PlaybackKind.live,
          id: 1,
          title: 'TV',
          url: 'http://h/1.ts',
        ),
      ),
      isA<SizedBox>(),
    );
  });
}
