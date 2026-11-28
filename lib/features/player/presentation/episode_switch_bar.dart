import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/player/domain/playback.dart';

/// Short label for an episode, without the title that would be cut off.
String episodeLabel(PlaybackTarget target) {
  final subtitle = target.subtitle;
  if (subtitle == null || subtitle.isEmpty) return target.title;
  final match = RegExp(r'\bE(\d+)\b').firstMatch(subtitle);
  if (match != null) return 'Ep ${match.group(1)}';
  return subtitle.split(' · ').first;
}

/// Compact bar that names the episode each button jumps to.
class EpisodeSwitchBar extends StatelessWidget {
  /// Creates the bar from the neighbours of the current episode.
  const new({
    required this.previous,
    required this.next,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  /// Episode before the current one, if any.
  final PlaybackTarget? previous;

  /// Episode after the current one, if any.
  final PlaybackTarget? next;

  /// Called when the previous episode is tapped.
  final VoidCallback onPrevious;

  /// Called when the next episode is tapped.
  final VoidCallback onNext;

  static final ButtonStyle _style = FilledButton.styleFrom(
    minimumSize: const Size(0, 40),
    padding: const EdgeInsets.symmetric(horizontal: 12),
  );

  @override
  Widget build(BuildContext context) {
    if (previous == null && next == null) return const SizedBox.shrink();
    final buttons = <Widget>[
      if (previous != null)
        FilledButton.tonal(
          key: const Key('prev-episode'),
          onPressed: onPrevious,
          style: _style,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.skip_previous, size: 20),
              const SizedBox(width: 6),
              Text('Prev ${episodeLabel(previous!)}'),
            ],
          ),
        ),
      if (previous != null && next != null) const SizedBox(width: 16),
      if (next != null)
        FilledButton.tonal(
          key: const Key('next-episode'),
          onPressed: onNext,
          style: _style,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.skip_next, size: 20),
              const SizedBox(width: 6),
              Text('Next ${episodeLabel(next!)}'),
            ],
          ),
        ),
    ];

    return SafeArea(
      top: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: buttons,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
