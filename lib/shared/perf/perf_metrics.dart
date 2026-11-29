import 'dart:developer';

/// Whether local performance marks are compiled into this build.
const bool perfInstrumentationEnabled = bool.fromEnvironment('streamora.perf');

/// Emits a local DevTools Timeline mark when instrumentation is enabled.
void perfMark(String name) {
  if (!perfInstrumentationEnabled) return;
  Timeline.startSync(name);
  Timeline.finishSync();
}
