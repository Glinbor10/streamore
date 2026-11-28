import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/player/domain/playback.dart';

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
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (previous != null)
                      Flexible(
                        child: FilledButton.tonal(
                          key: const Key('prev-episode'),
                          onPressed: onPrevious,
                          style: _style,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.skip_previous, size: 20),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Prev: '
                                  '${previous!.subtitle ?? previous!.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (next != null)
                      Flexible(
                        child: FilledButton.tonal(
                          key: const Key('next-episode'),
                          onPressed: onNext,
                          style: _style,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.skip_next, size: 20),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Next: '
                                  '${next!.subtitle ?? next!.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
