# Performance baseline

Scenario: instrumentation is opt-in
- Given a release build without `streamora.perf`
- When the app starts
- Then no `Timeline` marks are emitted and no measurement code runs

Scenario: local marks are visible in DevTools
- Given a profile build with `--dart-define=streamora.perf=true`
- When the app starts and reaches the home shell
- Then the timeline contains `streamora.process.start`, `streamora.mediacit.ready`, `streamora.first.frame` and `streamora.home.ready` in that order

Scenario: protocol produces comparable numbers
- Given the instructions in `docs/PERFORMANCE.md`
- When an operator runs the same scenario five times on Android, the emulator and Windows
- Then median and p95 are recorded for startup, splash-to-home and first useful frame, with no provider URLs, credentials or license data in the artifact
