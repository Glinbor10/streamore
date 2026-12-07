import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:streamora/features/downloads/domain/download_engine.dart';
import 'package:streamora/shared/user_agent_client.dart';

final _contentRange = RegExp(r'^bytes 0-(\d+)/(\d+)$');

/// [DownloadEngine] that streams a GET response into a file.
///
/// Writes to `<path>.part` and renames it when done, so a half-written file
/// is never taken for a finished one.
class HttpDownloadEngine implements DownloadEngine {
  /// Creates the engine. [client] is injectable for tests.
  new({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Some providers answer 206 even when no range was asked for. That is the
  /// whole file only when the range runs from the first byte to the last.
  bool _isWholeFile(http.StreamedResponse response) {
    if (response.statusCode == 200) return true;
    if (response.statusCode != 206) return false;
    final range = _contentRange.firstMatch(
      response.headers['content-range'] ?? '',
    );
    if (range == null) return false;
    final end = int.parse(range.group(1)!);
    final total = int.parse(range.group(2)!);
    return end + 1 == total;
  }

  @override
  Future<void> download({
    required String url,
    required String path,
    required void Function(int received, int? total) onProgress,
    required DownloadCancelToken cancel,
  }) async {
    final partial = File('$path.part');
    IOSink? sink;
    try {
      // Providers block the default Dart User-Agent, as they do for the API.
      final request = http.Request('GET', Uri.parse(url))
        ..headers['User-Agent'] = xtreamUserAgent;
      final response = await _client.send(request);
      if (!_isWholeFile(response)) {
        // The message must not carry the URL: it can embed credentials.
        throw HttpException('The server answered ${response.statusCode}');
      }
      final total = response.contentLength;
      sink = partial.openWrite();
      var received = 0;
      await for (final chunk in response.stream) {
        if (cancel.isCancelled) throw const DownloadCancelled();
        sink.add(chunk);
        received += chunk.length;
        onProgress(received, total);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (cancel.isCancelled) throw const DownloadCancelled();
      final target = File(path);
      if (target.existsSync()) await target.delete();
      await partial.rename(path);
    } on Object {
      await sink?.close();
      if (partial.existsSync()) await partial.delete();
      rethrow;
    }
  }
}
