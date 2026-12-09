import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/downloads.dart';
import 'package:streamora/app/library.dart';
import 'package:streamora/app/watched.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/features/catalog/presentation/movie_detail_screen.dart';
import 'package:streamora/features/catalog/presentation/series_detail_screen.dart';
import 'package:streamora/features/library/data/prefs_library_repository.dart';
import 'package:streamora/features/player/data/prefs_progress_repository.dart';
import 'package:streamora/features/player/data/prefs_watched_repository.dart';
import 'package:streamora/features/player/presentation/player_providers.dart';

import '../../app/download_fakes.dart';

void main() {
  late FakeDownloads fake;

  setUp(() => fake = FakeDownloads());

  List<Override> base() => [
    downloadManagerProvider.overrideWithValue(fake.manager),
    progressRepositoryProvider.overrideWithValue(
      PrefsProgressRepository(
        reader: Future.value,
        writer: (_) => Future.value(),
      ),
    ),
    watchedRepositoryProvider.overrideWithValue(
      PrefsWatchedRepository(
        reader: Future.value,
        writer: (_) => Future.value(),
      ),
    ),
    libraryRepositoryProvider.overrideWithValue(
      PrefsLibraryRepository(
        reader: Future.value,
        writer: (_) => Future.value(),
      ),
    ),
  ];

  testWidgets('a movie page offers to download it', (tester) async {
    final movie = Movie(id: 1, title: 'Mickey', extension: 'mkv');
    await fake.manager.init();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...base(),
          movieDetailProvider(movie)
              .overrideWith((ref) async => const MovieDetail()),
        ],
        child: MaterialApp(home: MovieDetailScreen(movie: movie)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Descargar'), findsOneWidget);

    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pump();
    await tester.pump();
    expect(fake.manager.itemOf('movie:1')!.extension, 'mkv');
  });

  Future<void> pumpMovie(WidgetTester tester, Size size) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final movie = Movie(id: 1, title: 'Mickey');
    await fake.manager.init();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...base(),
          movieDetailProvider(movie)
              .overrideWith((ref) async => const MovieDetail()),
        ],
        child: MaterialApp(home: MovieDetailScreen(movie: movie)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('on a phone the download button is only an icon', (tester) async {
    await pumpMovie(tester, const Size(360, 800));

    expect(find.text('Descargar'), findsNothing);
    expect(find.byTooltip('Descargar'), findsOneWidget);
    expect(find.text('Reproducir'), findsOneWidget);
    expect(find.text('Mi lista'), findsOneWidget);
  });

  testWidgets('on a phone the download button is as big as its neighbours', (
    tester,
  ) async {
    await pumpMovie(tester, const Size(360, 800));

    // The outline is drawn by the Material inside the button.
    final size = tester.getSize(
      find
          .descendant(
            of: find.byKey(const Key('download-button')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('on a wide window the download button keeps its label', (
    tester,
  ) async {
    await pumpMovie(tester, const Size(1280, 800));

    expect(find.text('Descargar'), findsOneWidget);
  });

  testWidgets('every episode has its own download button', (tester) async {
    tester.view
      ..physicalSize = const Size(1000, 2600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final series = Series(id: 5, title: 'Trinity');
    final detail = SeriesDetail(
      series: series,
      episodesBySeason: const {
        1: [
          Episode(id: 50, season: 1, number: 1, title: 'Uno'),
          Episode(id: 51, season: 1, number: 2, title: 'Dos'),
        ],
      },
    );
    await fake.manager.init();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...base(),
          seriesDetailProvider(series).overrideWith((ref) async => detail),
        ],
        child: MaterialApp(home: SeriesDetailScreen(series: series)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('download-button')), findsNWidgets(2));
    for (final button in tester.widgetList(
      find.byKey(const Key('download-button')),
    )) {
      expect(button, isA<IconButton>());
    }
    for (final element in find.byKey(const Key('download-button')).evaluate()) {
      final size = element.size!;
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }

    await tester.tap(find.byKey(const Key('download-button')).last);
    await tester.pump();
    await tester.pump();
    final item = fake.manager.itemOf('episode:51')!;
    expect(item.seriesId, 5);
    expect(item.subtitle, 'T1 E2 · Dos');
    expect(fake.manager.itemOf('episode:50'), isNull);
  });
}
