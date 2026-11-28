import 'dart:io';

import 'package:flutter/services.dart';

/// Rotates the phone to landscape while a video is open.
///
/// Windows is intentionally untouched: it already shows the player in the
/// existing window and the user can use the full-screen button of the video
/// widget.
abstract final class PlayerOrientation {
  /// Locks a phone to landscape and hides the system bars.
  static Future<void> enter() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  /// Restores portrait and the normal system bars when leaving the player.
  static Future<void> exit() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
}
