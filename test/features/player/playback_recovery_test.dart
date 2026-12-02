import 'package:flutter_test/flutter_test.dart';
import 'package:streamora/features/player/domain/playback_recovery.dart';

void main() {
  group('PlaybackRecovery', () {
    test('allows a limited number of silent retries', () {
      final recovery = PlaybackRecovery();

      expect(recovery.tryRecover(const Duration(seconds: 30)), isTrue);
      expect(recovery.tryRecover(const Duration(seconds: 30)), isTrue);
      expect(recovery.tryRecover(const Duration(seconds: 30)), isFalse);
    });

    test('forgets past failures once playback moves on', () {
      final recovery = PlaybackRecovery(maxAttempts: 1);
      expect(recovery.tryRecover(const Duration(seconds: 30)), isTrue);

      recovery.onPosition(const Duration(seconds: 31));
      expect(recovery.tryRecover(const Duration(seconds: 31)), isFalse);

      recovery.onPosition(const Duration(seconds: 33));
      expect(recovery.tryRecover(const Duration(seconds: 33)), isTrue);
    });

    test('keeps counting while the position does not advance', () {
      final recovery = PlaybackRecovery(maxAttempts: 1);
      expect(recovery.tryRecover(const Duration(seconds: 10)), isTrue);

      recovery.onPosition(const Duration(seconds: 10));

      expect(recovery.tryRecover(const Duration(seconds: 10)), isFalse);
    });
  });
}
