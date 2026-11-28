import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';
import 'package:streamora/shared/widgets/artwork.dart';

/// 2:3 poster card used for movies and series.
class PosterCard extends StatelessWidget {
  /// Creates a poster card.
  const new({
    required this.title,
    required this.onTap,
    this.imageUrl,
    this.subtitle,
    this.width = 140,
    this.progress,
    super.key,
  });

  /// Item title.
  final String title;

  /// Poster URL, if any.
  final String? imageUrl;

  /// Small line under the poster (year, rating...).
  final String? subtitle;

  /// Card width; height follows the 2:3 ratio.
  final double width;

  /// Watched fraction (0 to 1) shown as a bar, or null for none.
  final double? progress;

  /// Called when the card is tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Artwork(title: title, imageUrl: imageUrl),
                    if (progress != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 4,
                          backgroundColor: Colors.black54,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 16:9 episode card.
class EpisodeCard extends StatelessWidget {
  /// Creates an episode card.
  const new({
    required this.number,
    required this.title,
    required this.onTap,
    this.imageUrl,
    this.duration,
    this.plot,
    this.watched = false,
    this.onToggleWatched,
    super.key,
  });

  /// Episode number.
  final int number;

  /// Episode title.
  final String title;

  /// Still image URL, if any.
  final String? imageUrl;

  /// Human readable duration.
  final String? duration;

  /// Short synopsis.
  final String? plot;

  /// Whether this episode has been watched.
  final bool watched;

  /// Called when the watched marker is toggled.
  final VoidCallback? onToggleWatched;

  /// Called when tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            SizedBox(
              width: 160,
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (watched)
                      Artwork(
                        title: title,
                        imageUrl: imageUrl,
                        showTitle: false,
                      )
                    else
                      ImageFiltered(
                        imageFilter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: ExcludeSemantics(
                          child: Artwork(
                            title: title,
                            imageUrl: imageUrl,
                            showTitle: false,
                          ),
                        ),
                      ),
                    if (!watched)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Tooltip(
                          message: 'Hidden until watched',
                          child: Icon(
                            Icons.visibility_off,
                            color: AppColors.text.withValues(alpha: 0.7),
                            size: 20,
                          ),
                        ),
                      ),
                    Center(
                      child: Icon(
                        Icons.play_circle_outline,
                        color: Colors.white.withValues(alpha: 0.7),
                        size: 36,
                      ),
                    ),
                    if (watched)
                      const Positioned(
                        top: 6,
                        left: 6,
                        child: Icon(
                          Icons.check_circle,
                          color: AppColors.accent,
                          size: 22,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$number. $title',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (duration != null)
                      Text(
                        duration!,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    if (plot != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        watched ? plot! : 'Synopsis hidden to avoid spoilers',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (onToggleWatched != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          key: Key('episode-watched-$number'),
                          tooltip: watched
                              ? 'Mark as unwatched'
                              : 'Mark as watched',
                          icon: Icon(
                            watched
                                ? Icons.check_circle
                                : Icons.check_circle_outline,
                            color: watched ? AppColors.accent : null,
                          ),
                          onPressed: onToggleWatched,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Square-ish live channel tile with a LIVE badge.
class ChannelCard extends StatelessWidget {
  /// Creates a channel card.
  const new({
    required this.title,
    required this.onTap,
    this.logoUrl,
    super.key,
  });

  /// Channel name.
  final String title;

  /// Logo URL, if any.
  final String? logoUrl;

  /// Called when tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Artwork(title: title, imageUrl: logoUrl, showTitle: false),
                  const Positioned(top: 8, left: 8, child: LiveBadge()),
                  Center(
                    child: Icon(
                      Icons.live_tv,
                      color: AppColors.text.withValues(alpha: 0.7),
                      size: 32,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Red "LIVE" pill.
class LiveBadge extends StatelessWidget {
  /// Creates the badge.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.live,
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          'LIVE',
          style: TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }
}
