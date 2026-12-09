import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:streamora/features/downloads/data/http_download_engine.dart';
import 'package:streamora/features/downloads/domain/download_engine.dart';
import 'package:streamora/shared/user_agent_client.dart';

void main() {
  late Directory dir;
  late String path;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('dl_engine');
    path = '${dir.path}/movie_1.mp4';
  });

  tearDown(() => dir.deleteSync(recursive: true));

  http.Client clientOf(List<List<int>> chunks, {int status = 200, int? len}) =>
      MockClient.streaming((request, _) async {
        return http.StreamedResponse(
          Stream.fromIterable(chunks),
          status,
          contentLength: len,
        );
      });

  test(
    'writes the file, reports progress and leaves no partial file',
    () async {
      final calls = <(int, int?)>[];
      final engine = HttpDownloadEngine(
        client: clientOf([
          [1, 2, 3],
          [4, 5],
        ], len: 5),
      );

      await engine.download(
        url: 'https://host/v.mp4',
        path: path,
        onProgress: (r, t) => calls.add((r, t)),
        cancel: DownloadCancelToken(),
      );

      expect(File(path).readAsBytesSync(), [1, 2, 3, 4, 5]);
      expect(File('$path.part').existsSync(), isFalse);
      expect(calls.last, (5, 5));
    },
  );

  test('asks for the file with the provider-friendly User-Agent', () async {
    String? agent;
    final engine = HttpDownloadEngine(
      client: MockClient.streaming((request, _) async {
        agent = request.headers['User-Agent'];
        return http.StreamedResponse(Stream.value([1]), 200, contentLength: 1);
      }),
    );

    await engine.download(
      url: 'https://host/v.mp4',
      path: path,
      onProgress: (_, _) {},
      cancel: DownloadCancelToken(),
    );

    expect(agent, xtreamUserAgent);
  });

  http.Client partialOf(String contentRange) =>
      MockClient.streaming((request, _) async {
        return http.StreamedResponse(
          Stream.value([1, 2, 3]),
          206,
          contentLength: 3,
          headers: {'content-range': contentRange},
        );
      });

  Future<void> run(http.Client client) => HttpDownloadEngine(client: client)
      .download(
        url: 'https://host/v.mp4',
        path: path,
        onProgress: (_, _) {},
        cancel: DownloadCancelToken(),
      );

  test('a provider that answers 206 with the whole file is accepted', () async {
    await run(partialOf('bytes 0-2/3'));

    expect(File(path).readAsBytesSync(), [1, 2, 3]);
  });

  test('a 206 that is only a slice of the file is a failure', () async {
    await expectLater(
      run(partialOf('bytes 0-2/10')),
      throwsA(isA<HttpException>()),
    );
    expect(File(path).existsSync(), isFalse);
    expect(File('$path.part').existsSync(), isFalse);
  });

  test('a 206 that does not start at the beginning is a failure', () async {
    await expectLater(
      run(partialOf('bytes 5-7/8')),
      throwsA(isA<HttpException>()),
    );
    expect(File(path).existsSync(), isFalse);
  });

  test('a bad status throws and leaves nothing behind', () async {
    final engine = HttpDownloadEngine(
      client: clientOf([
        [1],
      ], status: 403),
    );

    await expectLater(
      engine.download(
        url: 'https://host/v.mp4',
        path: path,
        onProgress: (_, _) {},
        cancel: DownloadCancelToken(),
      ),
      throwsA(isA<HttpException>()),
    );
    expect(File(path).existsSync(), isFalse);
    expect(File('$path.part').existsSync(), isFalse);
  });

  test('the error never contains the URL', () async {
    final engine = HttpDownloadEngine(
      client: clientOf([
        [1],
      ], status: 500),
    );
    try {
      await engine.download(
        url: 'https://host/secret-user/secret-pass/1.mp4',
        path: path,
        onProgress: (_, _) {},
        cancel: DownloadCancelToken(),
      );
      fail('should throw');
    } on HttpException catch (e) {
      expect(e.toString(), isNot(contains('secret')));
    }
  });

  test(
    'cancelling stops, throws DownloadCancelled and removes the partial',
    () async {
      final token = DownloadCancelToken();
      final controller = StreamController<List<int>>();
      final engine = HttpDownloadEngine(
        client: MockClient.streaming(
          (_, _) async => http.StreamedResponse(controller.stream, 200),
        ),
      );

      final done = engine.download(
        url: 'https://host/v.mp4',
        path: path,
        onProgress: (_, _) {},
        cancel: token,
      );
      controller.add([1, 2]);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      token.cancel();
      controller.add([3]);

      await expectLater(done, throwsA(isA<DownloadCancelled>()));
      await controller.close();
      expect(File(path).existsSync(), isFalse);
      expect(File('$path.part').existsSync(), isFalse);
    },
  );
}
