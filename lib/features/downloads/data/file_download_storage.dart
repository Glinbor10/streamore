import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:streamora/features/downloads/domain/download_storage.dart';

/// Gives the folder that holds the app's private files.
typedef FolderProvider = Future<Directory> Function();

/// [DownloadStorage] backed by a `downloads` folder in the app's private
/// storage. Nothing here needs a storage permission on Android.
class FileDownloadStorage implements DownloadStorage {
  /// Creates the storage. The folder defaults to the app support directory.
  new({this._folder = getApplicationSupportDirectory});

  final FolderProvider _folder;

  Future<Directory> _dir() async {
    final root = await _folder();
    final dir = Directory('${root.path}${Platform.pathSeparator}downloads');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<String> pathFor(String fileName) async {
    if (fileName.contains('/') || fileName.contains(r'\') || fileName == '..') {
      throw ArgumentError.value(fileName, 'fileName', 'must be a plain name');
    }
    final dir = await _dir();
    return '${dir.path}${Platform.pathSeparator}$fileName';
  }

  @override
  Future<bool> exists(String fileName) async =>
      File(await pathFor(fileName)).existsSync();

  @override
  Future<void> delete(String fileName) async {
    final path = await pathFor(fileName);
    for (final file in [File(path), File('$path.part')]) {
      if (file.existsSync()) await file.delete();
    }
  }

  @override
  Future<void> clear() async {
    final dir = await _dir();
    for (final entity in dir.listSync()) {
      await entity.delete(recursive: true);
    }
  }
}
