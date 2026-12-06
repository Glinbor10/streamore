import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:streamora/features/player/data/prefs_progress_repository.dart';
import 'package:streamora/features/player/data/prefs_video_fit_repository.dart';
import 'package:streamora/features/player/domain/media_sources.dart';
import 'package:streamora/features/player/domain/playback.dart';
import 'package:streamora/features/player/domain/progress_repository.dart';
import 'package:streamora/features/player/domain/resume_policy.dart';
import 'package:streamora/features/player/domain/video_fit.dart';

/// Where watching progress is stored. Override in tests.
final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => PrefsProgressRepository(),
);

/// Entries for the "Continue watching" row, most recent first.
final continueWatchingProvider = FutureProvider<List<WatchProgress>>((
  ref,
) async {
  final all = await ref.watch(progressRepositoryProvider).all();
  return all.where(ResumePolicy.isContinuable).toList();
});

/// Where the video fit preference is stored. Override in tests.
final videoFitRepositoryProvider = Provider<PrefsVideoFitRepository>(
  (ref) => PrefsVideoFitRepository(),
);

/// Finds the downloaded file of a movie or episode. Override in the app.
///
/// The player does not know the downloads feature; the app layer connects
/// them. By default nothing is downloaded.
final localFileLookupProvider = Provider<LocalFileLookup>(
  (ref) =>
      (_) async => null,
);

/// The saved video fit preference.
final videoFitProvider = FutureProvider<VideoFitMode>(
  (ref) => ref.watch(videoFitRepositoryProvider).get(),
);
