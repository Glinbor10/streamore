/// Where a seek by [delta] lands, clamped to the media bounds.
Duration seekBy(
  Duration position,
  Duration delta, [
  Duration duration = Duration.zero,
]) {
  final target = position + delta;
  if (target < Duration.zero) return Duration.zero;
  if (duration > Duration.zero && target > duration) return duration;
  return target;
}
