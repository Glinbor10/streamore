import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/download_button.dart';
import 'package:streamora/app/downloads.dart';
import 'package:streamora/features/downloads/domain/download_item.dart';
import 'package:streamora/features/player/domain/playback.dart';

import 'download_fakes.dart';

const _movie = DownloadItem(
  kind: PlaybackKind.movie,
  id: 1,
  title: 'Sintel',
  extension: 'mkv',
);

void main() {
  late FakeDownloads fake;

  setUp(() => fake = FakeDownloads());

  Future<void> pump(
    WidgetTester tester, {
    DownloadItem? item,
    bool compact = false,
  }) async {
    await fake.manager.init();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [downloadManagerProvider.overrideWithValue(fake.manager)],
        child: MaterialApp(
          home: Scaffold(
            body: DownloadButton(item: item ?? _movie, compact: compact),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('the dense icon button keeps a 48 dp touch target', (
    tester,
  ) async {
    await fake.manager.init();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [downloadManagerProvider.overrideWithValue(fake.manager)],
        child: const MaterialApp(
          home: Scaffold(
            body: Center(
              child: DownloadButton(item: _movie, compact: true, dense: true),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final size = tester.getSize(find.byKey(const Key('download-button')));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('the progress ring fits inside the dense button', (tester) async {
    await fake.manager.init();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [downloadManagerProvider.overrideWithValue(fake.manager)],
        child: const MaterialApp(
          home: Scaffold(
            body: Center(
              child: DownloadButton(item: _movie, compact: true, dense: true),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pump();
    await tester.pump();

    final ring = tester.getSize(find.byType(CircularProgressIndicator));
    expect(ring.width, lessThanOrEqualTo(16));
  });

  testWidgets('offers to download and starts the download on tap', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Descargar'), findsOneWidget);

    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pump();
    await tester.pump();

    expect(fake.manager.itemOf('movie:1')!.status, DownloadStatus.downloading);
    expect(find.text('En cola'), findsNothing);
  });

  testWidgets('shows the percentage while downloading', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pump();
    await tester.pump();

    fake.engine.progress.single(25, 100);
    await tester.pump();

    expect(find.text('Descargando 25%'), findsOneWidget);
  });

  testWidgets('tapping while it downloads cancels it', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pump();

    expect(fake.manager.itemOf('movie:1'), isNull);
    expect(find.text('Descargar'), findsOneWidget);
  });

  testWidgets('a finished download says so and asks before deleting', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pump();
    await tester.pump();
    fake.engine.gates.single.complete();
    await tester.pump();
    await tester.pump();

    expect(find.text('Descargado'), findsOneWidget);

    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar la descarga?'), findsOneWidget);
    expect(fake.manager.itemOf('movie:1'), isNotNull);

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(fake.manager.itemOf('movie:1'), isNull);
    expect(fake.storage.files, isEmpty);
  });

  testWidgets('keeping the download from the dialog leaves it alone', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pump();
    await tester.pump();
    fake.engine.gates.single.complete();
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conservar'));
    await tester.pumpAndSettle();

    expect(fake.manager.itemOf('movie:1')!.status, DownloadStatus.completed);
  });

  testWidgets('a failed download can be retried', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pump();
    await tester.pump();
    fake.engine.gates.single.completeError(Exception('network'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Reintentar'), findsOneWidget);

    await tester.tap(find.byKey(const Key('download-button')));
    await tester.pump();
    await tester.pump();

    expect(fake.engine.gates, hasLength(2));
    expect(fake.manager.itemOf('movie:1')!.status, DownloadStatus.downloading);
  });

  testWidgets('the compact version is an icon with a tooltip', (tester) async {
    await pump(tester, compact: true);
    expect(find.text('Descargar'), findsNothing);
    expect(find.byTooltip('Descargar'), findsOneWidget);
  });
}
