/// Decides how many times playback may be reopened silently after an error.
///
/// Streams often drop while the app is in the background; reopening at the
/// last position hides that from the user. The budget refills once playback
/// has clearly moved on, so only a stream that keeps failing shows an error.
class PlaybackRecovery {
  /// Creates a policy that allows [maxAttempts] retries in a row.
  new({this.maxAttempts = 2});

  /// How many consecutive silent retries are allowed.
  final int maxAttempts;

  /// How far playback must advance after a retry to count as healthy.
  static const Duration healthyAfter = Duration(seconds: 2);

  int _attempts = 0;
  Duration _from = Duration.zero;

  /// Registers a failure at [position]; true when a silent retry is allowed.
  bool tryRecover(Duration position) {
    if (_attempts >= maxAttempts) return false;
    _attempts++;
    _from = position;
    return true;
  }

  /// How long to wait before the retry that [tryRecover] just allowed.
  ///
  /// Grows with every consecutive attempt so a network that is still down
  /// gets time to come back.
  Duration get retryDelay => Duration(seconds: 2 * _attempts);

  /// Gives the full budget back, e.g. when the app returns to the foreground.
  void reset() => _attempts = 0;

  /// Feeds the playback position to refill the budget once it is healthy.
  void onPosition(Duration position) {
    if (_attempts > 0 && position >= _from + healthyAfter) _attempts = 0;
  }
}
