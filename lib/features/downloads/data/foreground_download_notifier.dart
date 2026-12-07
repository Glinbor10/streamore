import 'dart:async';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:streamora/features/downloads/domain/download_progress_notifier.dart';

const _cancelButtonId = 'cancel';

/// Entry point of the service's task. It does nothing but pass the
/// notification button back to the app, where the download really runs.
@pragma('vm:entry-point')
void downloadServiceCallback() {
  FlutterForegroundTask.setTaskHandler(_ButtonRelayHandler());
}

class _ButtonRelayHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onNotificationButtonPressed(String id) {
    FlutterForegroundTask.sendDataToMain(id);
  }
}

/// Android notification backed by a foreground service, so the system keeps
/// the app alive while a download runs in the background.
class ForegroundDownloadNotifier implements DownloadProgressNotifier {
  /// Creates the notifier. Nothing starts until the first [show].
  new();

  @override
  void Function()? onCancel;

  bool _prepared = false;
  bool _running = false;
  Future<void> _tail = Future<void>.value();

  @override
  Future<void> show({
    required String title,
    required int? percent,
    required int waiting,
  }) => _serialize(() async {
    await _prepare();
    final text = _text(percent, waiting);
    if (_running) {
      await FlutterForegroundTask.updateService(
        notificationTitle: title,
        notificationText: text,
      );
      return;
    }
    final result = await FlutterForegroundTask.startService(
      serviceTypes: [ForegroundServiceTypes.dataSync],
      notificationTitle: title,
      notificationText: text,
      notificationButtons: const [
        NotificationButton(id: _cancelButtonId, text: 'Cancelar'),
      ],
      callback: downloadServiceCallback,
    );
    _running = result is ServiceRequestSuccess;
  });

  @override
  Future<void> hide() => _serialize(() async {
    if (!_running) return;
    _running = false;
    await FlutterForegroundTask.stopService();
  });

  /// Runs [action] after the previous one, so a quick `hide` cannot overtake
  /// the `show` before it. Errors reach the caller but never block the chain.
  Future<void> _serialize(Future<void> Function() action) {
    final next = _tail.then((_) => action());
    _tail = next.then((_) {}, onError: (_) {});
    return next;
  }

  Future<void> _prepare() async {
    if (_prepared) return;
    _prepared = true;
    FlutterForegroundTask.initCommunicationPort();
    FlutterForegroundTask.addTaskDataCallback(_onTaskData);
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'downloads',
        channelName: 'Descargas',
        channelDescription: 'Progreso de las descargas',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
      ),
    );
    // Without the permission the service still runs, only silently.
    final permission =
        await FlutterForegroundTask.checkNotificationPermission();
    if (permission != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }
  }

  void _onTaskData(Object data) {
    if (data == _cancelButtonId) onCancel?.call();
  }

  String _text(int? percent, int waiting) {
    final base = percent == null ? 'Descargando…' : 'Descargando $percent %';
    return waiting > 0 ? '$base · $waiting en cola' : base;
  }
}
