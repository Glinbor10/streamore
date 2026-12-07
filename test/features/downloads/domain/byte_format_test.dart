import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/downloads/domain/byte_format.dart';

void main() {
  test('formats sizes with the unit that reads best', () {
    expect(formatBytes(0), '0 B');
    expect(formatBytes(512), '512 B');
    expect(formatBytes(1536), '1,5 KB');
    expect(formatBytes(5 * 1024 * 1024), '5,0 MB');
    expect(formatBytes(1610612736), '1,5 GB');
  });

  test('negative sizes read as zero', () {
    expect(formatBytes(-5), '0 B');
  });
}
