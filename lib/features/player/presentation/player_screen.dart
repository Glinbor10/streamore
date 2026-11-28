import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:streamora/app/watched.dart';
import 'package:streamora/features/player/domain/playback.dart';
import 'package:streamora/features/player/domain/progress_repository.dart';
import 'package:streamora/features/player/domain/resume_policy.dart';
import 'package:streamora/features/player/domain/seek.dart';
import 'package:streamora/features/player/domain/video_fit.dart';
import 'package:streamora/features/player/domain/watched_repository.dart';
import 'package:streamora/features/player/presentation/desktop_shortcuts.dart';
import 'package:streamora/features/player/presentation/desktop_video_controls.dart';
import 'package:streamora/features/player/presentation/player_navigation.dart';
import 'package:streamora/features/player/presentation/player_orientation.dart';
import 'package:streamora/features/player/presentation/player_providers.dart';
import 'package:streamora/features/player/presentation/video_controls_theme.dart';
import 'package:streamora/shared/user_agent_client.dart';
import 'package:streamora/shared/widgets/layout.dart';

/// Full-screen video player for live TV, movies and episodes.
class PlayerScreen extends ConsumerStatefulWidget {
  /// Creates the player for [target].
  const new({required this.target, super.key});

  /// What to play.
  final PlaybackTarget target;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  late final Player _player = Player(
    configuration: const PlayerConfiguration(
      // Xtream playback only needs http(s); drop file, udp, rtp and data.
      protocolWhitelist: ['tcp', 'tls', 'http', 'https', 'crypto'],
    ),
  );
  late final VideoController _controller = VideoController(_player);
  late final ProgressRepository _repo = ref.read(progressRepositoryProvider);
  late final WatchedRepository _watched = ref.read(watchedRepositoryProvider);
  late final ProviderContainer _container = ProviderScope.containerOf(context);
  late PlaybackTarget _target = widget.target;
  List<PlaybackTarget> _queue = const [];
  int _queueIndex = 0;
  final List<StreamSubscription<Object?>> _subs = [];
  Timer? _saveTimer;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(PlayerOrientation.enter());
    _subs
      ..add(_player.stream.position.listen((p) => _position = p))
      ..add(_player.stream.duration.listen((d) => _duration = d))
      ..add(
        _player.stream.error.listen((_) {
          if (mounted) setState(() => _failed = true);
        }),
      )
      ..add(
        _player.stream.completed.listen((done) {
          if (done) unawaited(_save());
        }),
      )
      ..add(
        _player.stream.playlist.listen((playlist) {
          final i = playlist.index;
          if (!mounted || i < 0 || i >= _queue.length || i == _queueIndex) {
            return;
          }
          // Save the outgoing episode before switching target: media_kit may
          // advance on its own when a playlist item finishes.
          unawaited(_save());
          setState(() {
            _queueIndex = i;
            _target = _queue[i];
            _position = Duration.zero;
            _duration = Duration.zero;
          });
        }),
      );
    _saveTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_save()),
    );
    unawaited(_open());
  }

  Future<void> _open() async {
    final queue = playbackQueue(_target);
    final index = queue.indexWhere(
      (item) => item.kind == _target.kind && item.id == _target.id,
    );
    final queueIndex = index < 0 ? 0 : index;
    if (mounted) setState(() => _failed = false);

    final key = _target.progressKey;
    final saved = key == null ? null : await _repo.get(key);
    final start = ResumePolicy.resumeAt(saved);
    _queue = queue;
    _queueIndex = queueIndex;
    try {
      await _player.open(
        Playlist(
          [
            for (final item in queue)
              Media(
                item.url,
                httpHeaders: {'User-Agent': xtreamUserAgent},
                start:
                    item.kind == _target.kind &&
                            item.id == _target.id &&
                            start != Duration.zero
                        ? start
                        : null,
              ),
          ],
          index: queueIndex,
        ),
      );
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _markWatched() async {
    final key = _target.watchedKey;
    if (key == null) return;
    await _watched.setWatched(key, true);
    _container.invalidate(watchedKeysProvider);
  }

  Future<void> _save() async {
    final key = _target.progressKey;
    if (key == null) return;
    if (!ResumePolicy.shouldTrack(_position, _duration)) return;
    if (ResumePolicy.isFinished(_position, _duration)) {
      await _repo.remove(key);
      await _markWatched();
    } else {
      await _repo.save(
        WatchProgress(
          key: key,
          kind: _target.kind,
          id: _target.id,
          title: _target.title,
          subtitle: _target.subtitle,
          seriesId: _target.seriesId,
          positionMs: _position.inMilliseconds,
          durationMs: _duration.inMilliseconds,
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
    _container.invalidate(continueWatchingProvider);
  }

  Future<void> _seekBy(Duration delta) => _player.seek(
    seekBy(_position, delta, _duration),
  );

  Future<void> _toggleVideoFit() async {
    final repo = ref.read(videoFitRepositoryProvider);
    final current = ref.read(videoFitProvider).value ?? VideoFitMode.fill;
    await repo.save(
      current == VideoFitMode.fill ? VideoFitMode.fit : VideoFitMode.fill,
    );
    if (mounted) ref.invalidate(videoFitProvider);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    unawaited(_save());
    unawaited(_player.dispose());
    unawaited(PlayerOrientation.exit());
    super.dispose();
  }

  Widget _button({
    required String key,
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) => IconButton.filledTonal(
    key: Key(key),
    tooltip: tooltip,
    icon: Icon(icon),
    onPressed: onPressed,
  );

  /// Windows uses mouse and keyboard instead of touch gestures.
  bool get _isDesktop => defaultTargetPlatform == TargetPlatform.windows;

  Widget _desktopControls(VideoState state) {
    final isLive = _target.kind == PlaybackKind.live;
    final player = _player;

    final actions = DesktopShortcutActions(
      play: () => unawaited(player.play()),
      pause: () => unawaited(player.pause()),
      playOrPause: () => unawaited(player.playOrPause()),
      // Live streams have no seekable timeline; the seek bar is hidden too.
      seek: isLive ? (_) {} : (delta) => unawaited(_seekBy(delta)),
      volume: (delta) => unawaited(
        player.setVolume(
          (player.state.volume + delta).clamp(0.0, 100.0),
        ),
      ),
      toggleFullscreen: () => unawaited(state.toggleFullscreen()),
      exitFullscreen: () => unawaited(state.exitFullscreen()),
      isFullscreen: state.isFullscreen,
      close: () => popPlayer(context),
      // media_kit no-ops at the ends of the playlist.
      previousEpisode: () => unawaited(player.previous()),
      nextEpisode: () => unawaited(player.next()),
    );

    return desktopVideoControls(
      state: state,
      actions: actions,
      displaySeekBar: !isLive,
    );
  }

  @override
  Widget build(BuildContext context) {
    final videoFit = ref.watch(videoFitProvider).value ?? VideoFitMode.fill;
    final fit = switch (videoFit) {
      VideoFitMode.fill => BoxFit.cover,
      VideoFitMode.fit => BoxFit.contain,
    };

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_isDesktop)
            Video(
              controller: _controller,
              fit: fit,
              controls: _desktopControls,
            )
          else
            mobileVideoControlsTheme(
              Video(
                controller: _controller,
                fit: fit,
              ),
            ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _button(
                      key: 'back',
                      tooltip: 'Back',
                      icon: Icons.arrow_back,
                      onPressed: () => popPlayer(context),
                    ),
                    const SizedBox(width: 8),
                    _button(
                      key: 'video-fit',
                      tooltip: videoFit == VideoFitMode.fill
                          ? 'Show full image'
                          : 'Fill screen',
                      icon: Icons.aspect_ratio,
                      onPressed: () => unawaited(_toggleVideoFit()),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_failed)
            ColoredBox(
              color: Colors.black,
              child: ErrorView(
                message: 'This stream could not be played.',
                onRetry: _open,
              ),
            ),
        ],
      ),
    );
  }
}
