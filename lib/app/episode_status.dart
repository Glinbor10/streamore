import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:streamora/features/player/domain/resume_policy.dart';
import 'package:streamora/features/player/presentation/player_providers.dart';

/// Fraction watched for each unfinished episode key, e.g. `episode:9001`.
///
/// Lives in the app layer so catalog widgets can show a "watching" state
/// without importing the player UI directly.
final episodeProgressProvider = FutureProvider<Map<String, double>>((ref) {
  return ref.watch(progressRepositoryProvider).all().then((entries) {
    return <String, double>{
      for (final p in entries)
        if (ResumePolicy.isContinuable(p))
          p.key: (p.durationMs > 0
                  ? p.positionMs / p.durationMs
                  : 0.0)
              .clamp(0.0, 1.0),
    };
  });
});
