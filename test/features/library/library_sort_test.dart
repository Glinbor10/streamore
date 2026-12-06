import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/library/domain/library_sort.dart';

void main() {
  test('keys round-trip', () {
    for (final sort in LibrarySort.values) {
      expect(LibrarySort.fromKey(sort.key), sort);
    }
  });

  test('stored keys are stable', () {
    expect(LibrarySort.values.map((s) => s.key), [
      'recent',
      'title',
      'yearAsc',
      'yearDesc',
    ]);
  });

  test('unknown or missing keys fall back to recent', () {
    expect(LibrarySort.fromKey(null), LibrarySort.recent);
    expect(LibrarySort.fromKey('nope'), LibrarySort.recent);
    expect(LibrarySort.fromKey(3), LibrarySort.recent);
  });
}
