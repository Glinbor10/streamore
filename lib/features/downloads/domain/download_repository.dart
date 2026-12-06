import 'package:streamora/features/downloads/domain/download_item.dart';

/// Where the records of the downloads are kept.
abstract interface class DownloadRepository {
  /// All records.
  Future<List<DownloadItem>> all();

  /// Adds or replaces a record.
  Future<void> save(DownloadItem item);

  /// Removes the record with [key].
  Future<void> remove(String key);

  /// Removes every record.
  Future<void> clear();
}
