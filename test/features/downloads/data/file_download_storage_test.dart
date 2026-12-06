import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/downloads/data/file_download_storage.dart';

void main() {
  late Directory root;
  late FileDownloadStorage storage;

  setUp(() {
    root = Directory.systemTemp.createTempSync('dl_storage');
    storage = FileDownloadStorage(folder: () async => root);
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  test('paths live inside the downloads folder', () async {
    final path = await storage.pathFor('movie_1.mkv');
    expect(path.replaceAll(r'\', '/'), endsWith('/downloads/movie_1.mkv'));
    expect(Directory('${root.path}/downloads').existsSync(), isTrue);
  });

  test('exists and delete, including the partial copy', () async {
    final path = await storage.pathFor('a.mp4');
    File(path).writeAsStringSync('x');
    File('$path.part').writeAsStringSync('y');
    expect(await storage.exists('a.mp4'), isTrue);

    await storage.delete('a.mp4');
    expect(File(path).existsSync(), isFalse);
    expect(File('$path.part').existsSync(), isFalse);
    expect(await storage.exists('a.mp4'), isFalse);
  });

  test('deleting a missing file is fine', () async {
    await storage.delete('nope.mp4');
  });

  test('clear empties the folder', () async {
    final path = await storage.pathFor('a.mp4');
    File(path).writeAsStringSync('x');
    await storage.clear();
    expect(File(path).existsSync(), isFalse);
  });

  test('a file name cannot escape the folder', () async {
    expect(() => storage.pathFor('../evil.mp4'), throwsArgumentError);
  });
}
