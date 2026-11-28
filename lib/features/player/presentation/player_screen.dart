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
import 'package:streamora/features/player/presentation/episode_switch_bar.dart';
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
  final List<StreamSubscription<Object?>> _subs = [];
  Timer? _saveTimer;
  Timer? _episodeBarTimer;
  bool _episodeBarVisible = true;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _failed = false;
  bool _ended = false;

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
          if (done) unawaited(_onCompleted());
        }),
      );
    _saveTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_save()),
    );
    unawaited(_open());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _revealEpisodeBar();
    });
  }

  /// Shows the episode bar briefly, then hides it until the next interaction.
  void _revealEpisodeBar() {
    if (!mounted) return;
    setState(() => _episodeBarVisible = true);
    _episodeBarTimer?.cancel();
    _episodeBarTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _episodeBarVisible = false);
    });
  }

  Future<void> _open() async {
    if (mounted) {
      setState(() {
        _failed = false;
        _ended = false;
      });
    }
    final key = _target.progressKey;
    final saved = key == null ? null : await _repo.get(key);
    final start = ResumePolicy.resumeAt(saved);
    try {
      await _player.open(
        Media(
          _target.url,
          httpHeaders: {'User-Agent': xtreamUserAgent},
          start: start == Duration.zero ? null : start,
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

  Future<void> _onCompleted() async {
    await _save();
    if (mounted && _target.upNext.isNotEmpty) {
      setState(() => _ended = true);
    }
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

  Future<void> _switchTo(PlaybackTarget target) async {
    setState(() {
      _target = target;
      _position = Duration.zero;
      _duration = Duration.zero;
      _ended = false;
    });
    await _open();
    _revealEpisodeBar();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _episodeBarTimer?.cancel();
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
    final previous = _target.previous;
    final next = _target.upNext.isEmpty ? null : _target.upNext.first;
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
      previousEpisode:
          previous == null ? null : () => unawaited(_switchTo(previous)),
      nextEpisode: next == null ? null : () => unawaited(_switchTo(next)),
    );

    return desktopVideoControls(
      state: state,
      actions: actions,
      displaySeekBar: !isLive,
      bottomButtonBar: [
        if (previous != null)
          desktopButton(
            key: 'desktop-prev-episode',
            tooltip: 'Previous (P): ${previous.subtitle ?? previous.title}',
            icon: Icons.skip_previous,
            onPressed: () => unawaited(_switchTo(previous)),
          ),
        const Tooltip(
          message: 'Play / Pause (Space)',
          child: MaterialDesktopPlayOrPauseButton(),
        ),
        if (next != null)
          desktopButton(
            key: 'desktop-next-episode',
            tooltip: 'Next (N): ${next.subtitle ?? next.title}',
            icon: Icons.skip_next,
            onPressed: () => unawaited(_switchTo(next)),
          ),
        const Tooltip(
          message: 'Volume (up / down arrows)',
          child: MaterialDesktopVolumeButton(),
        ),
        const MaterialDesktopPositionIndicator(),
        const Spacer(),
        const Tooltip(
          message: 'Full screen (F)',
          child: MaterialDesktopFullscreenButton(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLive = _target.kind == PlaybackKind.live;
    final previous = _target.previous;
    final next = _target.upNext.isEmpty ? null : _target.upNext.first;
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
          // Translucent: native controls still receive the tap, we only use
          // it to bring the episode bar back after it auto-hides.
          if (!_isDesktop)
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => _revealEpisodeBar(),
              ),
            ),
          // On mobile the native double-tap handles +/-10 s, and on Windows
          // the arrow keys and the seek bar do. Extra buttons would duplicate
          // both, so only episode switching needs an overlay on mobile.
          if (!_failed &&
              !isLive &&
              !_isDesktop &&
              !_ended &&
              _episodeBarVisible &&
              (previous != null || next != null))
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: EpisodeSwitchBar(
                previous: previous,
                next: next,
                onPrevious: () => unawaited(_switchTo(previous!)),
                onNext: () => unawaited(_switchTo(next!)),
              ),
            ),
          if (_ended && next != null)
            Positioned(
              right: 24,
              bottom: 96,
              child: FilledButton.icon(
                key: const Key('next-prompt'),
                onPressed: () => unawaited(_switchTo(next)),
                icon: const Icon(Icons.skip_next),
                label: Text('Next ${episodeLabel(next)}'),
              ),
            ),
        ],
      ),
    );
  }
}
