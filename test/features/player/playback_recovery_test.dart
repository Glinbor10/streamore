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

    test('waits longer before each further retry', () {
      final recovery = PlaybackRecovery();
      expect(recovery.retryDelay, Duration.zero);

      recovery.tryRecover(Duration.zero);
      final first = recovery.retryDelay;
      recovery.tryRecover(Duration.zero);

      expect(first, greaterThan(Duration.zero));
      expect(recovery.retryDelay, greaterThan(first));
    });

    test('reset gives the full budget back', () {
      final recovery = PlaybackRecovery(maxAttempts: 1)
        ..tryRecover(const Duration(seconds: 5));
      expect(recovery.tryRecover(const Duration(seconds: 5)), isFalse);

      recovery.reset();

      expect(recovery.tryRecover(const Duration(seconds: 5)), isTrue);
      expect(recovery.retryDelay, greaterThan(Duration.zero));
    });
  });
}
