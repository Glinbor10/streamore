import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/player/domain/seek.dart';

void main() {
  const ten = Duration(seconds: 10);
  const minute = Duration(minutes: 1);

  test('clamps at the beginning and the end of the media', () {
    expect(seekBy(Duration.zero, -ten), Duration.zero);
    expect(
      seekBy(const Duration(seconds: 55), ten, minute),
      minute,
    );
  });

  test('moves by the requested amount inside the bounds', () {
    expect(
      seekBy(const Duration(seconds: 30), -ten, minute),
      const Duration(seconds: 20),
    );
    expect(
      seekBy(const Duration(seconds: 30), ten, minute),
      const Duration(seconds: 40),
    );
  });

  test('allows seeking forward when duration is not known yet', () {
    expect(
      seekBy(const Duration(seconds: 5), ten),
      const Duration(seconds: 15),
    );
  });
}
