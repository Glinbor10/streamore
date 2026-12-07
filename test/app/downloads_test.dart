import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/app/downloads.dart';
import 'package:streamora/features/catalog/domain/catalog_repository.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/player/domain/playback.dart';

class _Catalog implements CatalogRepository {
  @override
  Future<List<Movie>> movies() async => [Movie(id: 7, title: 'Seven')];

  @override
  Future<List<Series>> series() async => [Series(id: 3, title: 'Three')];

  @override
  Future<SeriesDetail> seriesDetail(Series series) async => SeriesDetail(
    series: series,
    episodesBySeason: const {
      1: [
        Episode(id: 30, season: 1, number: 1, title: 'One'),
        Episode(id: 31, season: 1, number: 2, title: 'Two'),
      ],
    },
  );

  @override
  String movieUrl(Movie movie) => 'http://h/movie/u/p/${movie.id}.mkv';

  @override
  String episodeUrl(Episode episode) => 'http://h/series/u/p/${episode.id}.mp4';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  _itemBuilders();
  group('downloadExtension', () {
    test('reads the extension of the URL path', () {
      expect(downloadExtension('http://h/movie/u/p/1.mkv'), 'mkv');
      expect(downloadExtension('http://h/a/b.MP4?token=1'), 'mp4');
    });

    test('falls back to mp4 when there is none or it looks odd', () {
      expect(downloadExtension('http://h/stream/1'), 'mp4');
      expect(downloadExtension('http://h/a.php?x=1'), 'mp4');
      expect(downloadExtension('not a url'), 'mp4');
      expect(downloadExtension('http://h/a.verylongextension'), 'mp4');
    });
  });

  group('downloadItemOf', () {
    test('builds an item from a movie target', () {
      final item = downloadItemOf(
        const PlaybackTarget(
          kind: PlaybackKind.movie,
          id: 7,
          title: 'Seven',
          subtitle: '2020',
          url: 'http://h/movie/u/p/7.mkv',
        ),
      )!;
      expect(item.key, 'movie:7');
      expect(item.title, 'Seven');
      expect(item.extension, 'mkv');
      expect(item.status, DownloadStatus.queued);
    });

    test('keeps the series id of an episode', () {
      final item = downloadItemOf(
        const PlaybackTarget(
          kind: PlaybackKind.episode,
          id: 30,
          title: 'Three',
          subtitle: 'T1 E1 · One',
          seriesId: 3,
          url: 'http://h/series/u/p/30.mp4',
        ),
      )!;
      expect(item.seriesId, 3);
      expect(item.subtitle, 'T1 E1 · One');
    });

    test('live channels cannot be downloaded', () {
      expect(
        downloadItemOf(
          const PlaybackTarget(
            kind: PlaybackKind.live,
            id: 1,
            title: 'TV',
            url: 'http://h/live/1.ts',
          ),
        ),
        isNull,
      );
    });

    test('the item holds no URL', () {
      final item = downloadItemOf(
        const PlaybackTarget(
          kind: PlaybackKind.movie,
          id: 7,
          title: 'Seven',
          url: 'http://h/movie/user/secret/7.mkv',
        ),
      )!;
      expect(item.toJson().toString(), isNot(contains('secret')));
    });
  });

  group('resolveDownloadUrl', () {
    test('finds a movie', () async {
      const item = DownloadItem(
        kind: PlaybackKind.movie,
        id: 7,
        title: 'Seven',
        extension: 'mkv',
      );
      expect(
        await resolveDownloadUrl(_Catalog(), item),
        'http://h/movie/u/p/7.mkv',
      );
    });

    test('finds an episode through its series', () async {
      const item = DownloadItem(
        kind: PlaybackKind.episode,
        id: 31,
        title: 'Three',
        seriesId: 3,
        extension: 'mp4',
      );
      expect(
        await resolveDownloadUrl(_Catalog(), item),
        'http://h/series/u/p/31.mp4',
      );
    });

    test('returns null when the catalog no longer has it', () async {
      const gone = DownloadItem(
        kind: PlaybackKind.movie,
        id: 99,
        title: 'Gone',
        extension: 'mp4',
      );
      const noSeries = DownloadItem(
        kind: PlaybackKind.episode,
        id: 31,
        title: 'X',
        extension: 'mp4',
      );
      expect(await resolveDownloadUrl(_Catalog(), gone), isNull);
      expect(await resolveDownloadUrl(_Catalog(), noSeries), isNull);
    });
  });
}

void _itemBuilders() {
  group('item builders', () {
    test('movie', () {
      final item = downloadItemOfMovie(
        Movie(id: 7, title: 'Seven', year: '2020', extension: 'mkv'),
      );
      expect(item.key, 'movie:7');
      expect(item.subtitle, '2020');
      expect(item.extension, 'mkv');
    });

    test('movie keeps its poster to save as the cover', () {
      final item = downloadItemOfMovie(
        Movie(id: 7, title: 'Seven', posterUrl: 'https://img/7.jpg'),
      );
      expect(item.coverUrl, 'https://img/7.jpg');
    });

    test('episode uses the cover of its series', () {
      final item = downloadItemOfEpisode(
        Series(id: 3, title: 'Three', coverUrl: 'https://img/3.jpg'),
        const Episode(id: 31, season: 1, number: 1, title: 'One'),
      );
      expect(item.coverUrl, 'https://img/3.jpg');
    });

    test('a playback target passes its image on', () {
      final item = downloadItemOf(
        const PlaybackTarget(
          kind: PlaybackKind.movie,
          id: 7,
          title: 'Seven',
          url: 'http://h/movie/u/p/7.mkv',
          imageUrl: 'https://img/7.jpg',
        ),
      )!;
      expect(item.coverUrl, 'https://img/7.jpg');
    });

    test('episode takes the series title and its own label', () {
      final item = downloadItemOfEpisode(
        Series(id: 3, title: 'Three'),
        const Episode(id: 31, season: 2, number: 4, title: 'Two'),
      );
      expect(item.key, 'episode:31');
      expect(item.title, 'Three');
      expect(item.subtitle, 'T2 E4 · Two');
      expect(item.seriesId, 3);
    });
  });
}
