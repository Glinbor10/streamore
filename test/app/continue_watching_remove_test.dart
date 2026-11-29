import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/continue_watching.dart';
import 'package:streamora/features/catalog/data/demo_catalog_repository.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/features/player/data/prefs_progress_repository.dart';
import 'package:streamora/features/player/domain/playback.dart';
import 'package:streamora/features/player/presentation/player_providers.dart';

void main() {
  testWidgets('the X on a card deletes its saved progress', (tester) async {
    final progress = WatchProgress(
      key: 'movie:1',
      kind: PlaybackKind.movie,
      id: 1,
      title: 'Big Buck Bunny',
      positionMs: 60000,
      durationMs: 600000,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    var blob = jsonEncode([progress.toJson()]);
    final repository = PrefsProgressRepository(
      reader: () async => blob,
      writer: (value) async => blob = value,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          progressRepositoryProvider.overrideWithValue(repository),
          catalogRepositoryProvider.overrideWithValue(
            DemoCatalogRepository(
              () async => File('assets/demo/demo.json').readAsStringSync(),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ContinueWatchingSection(kind: PlaybackKind.movie),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continue watching'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
    expect(find.byKey(const Key('continue-remove')), findsOneWidget);
    expect(await repository.all(), hasLength(1));

    await tester.tap(find.byKey(const Key('continue-remove')));
    await tester.pumpAndSettle();

    expect(await repository.all(), isEmpty);
    expect(find.text('Resume'), findsNothing);
    expect(find.byKey(const Key('continue-remove')), findsNothing);
  });
}
