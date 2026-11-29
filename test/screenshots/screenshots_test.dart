// Renders the real app screens with the demo catalog to PNG files.
//
// Skipped unless SCREENSHOTS_DIR is set (see .github/workflows/screenshots.yml).
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/library.dart';
import 'package:streamora/features/auth/data/xtream_auth_repository.dart';
import 'package:streamora/features/auth/presentation/auth_providers.dart';
import 'package:streamora/features/catalog/data/demo_catalog_repository.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/features/library/data/prefs_library_repository.dart';
import 'package:streamora/features/player/data/prefs_progress_repository.dart';
import 'package:streamora/features/player/presentation/player_providers.dart';
import 'package:streamora/main.dart';
import 'package:streamora/shared/widgets/cards.dart';
import 'package:streamora/shared/widgets/layout.dart';

import '../features/auth/fakes.dart';

final String? _outDir = Platform.environment['SCREENSHOTS_DIR'];
final GlobalKey _boundary = GlobalKey();

Directory _fontsDir() {
  // .../flutter/bin/cache/dart-sdk/bin/dart -> .../flutter
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 6; i++) {
    final candidate = Directory('${dir.path}/cache/artifacts/material_fonts');
    if (candidate.existsSync()) return candidate;
    dir = dir.parent;
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  return Directory('$root/bin/cache/artifacts/material_fonts');
}

Future<void> _loadFonts(WidgetTester tester) async {
  final files = _fontsDir().listSync().whereType<File>().toList();
  File find(String name) =>
      files.firstWhere((f) => f.uri.pathSegments.last.toLowerCase() == name);

  Future<void> load(String family, List<String> names) async {
    final loader = FontLoader(family);
    for (final n in names) {
      final bytes = find(n).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await tester.runAsync(() async {
    await load('Roboto', [
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
      'roboto-black.ttf',
    ]);
    await load('MaterialIcons', ['materialicons-regular.otf']);
  });
}

String _seededProgress() => jsonEncode([
  {
    'key': 'movie:2',
    'kind': 'movie',
    'id': 2,
    'title': 'Sintel',
    'subtitle': null,
    'seriesId': null,
    'positionMs': 360000,
    'durationMs': 900000,
    'updatedAtMs': 2,
  },
  {
    'key': 'movie:3',
    'kind': 'movie',
    'id': 3,
    'title': 'Elephants Dream',
    'subtitle': null,
    'seriesId': null,
    'positionMs': 150000,
    'durationMs': 660000,
    'updatedAtMs': 1,
  },
]);

String _seededLibrary({
  List<Map<String, Object?>> folders = const [],
  List<Map<String, Object?>> items = const [],
}) => jsonEncode(<String, Object?>{'folders': folders, 'items': items});

Future<void> _pump(
  WidgetTester tester,
  Size size,
  double dpr, {
  String? libraryBlob,
}) async {
  tester.view
    ..physicalSize = size * dpr
    ..devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        libraryRepositoryProvider.overrideWithValue(
          PrefsLibraryRepository(
            reader: () => Future.value(libraryBlob),
            writer: (_) => Future.value(),
          ),
        ),
        progressRepositoryProvider.overrideWithValue(
          PrefsProgressRepository(
            reader: () => Future.value(_seededProgress()),
            writer: (_) => Future.value(),
          ),
        ),
        authRepositoryProvider.overrideWithValue(
          XtreamAuthRepository(
            store: FakeCredentialStore(),
            checker: (_) async {},
          ),
        ),
        catalogRepositoryProvider.overrideWithValue(
          DemoCatalogRepository(
            () =>
                Future.value(File('assets/demo/demo.json').readAsStringSync()),
          ),
        ),
      ],
      child: RepaintBoundary(
        key: _boundary,
        child: StreamoraApp(key: UniqueKey()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpLibrary(
  WidgetTester tester,
  Size size,
  double dpr,
  String blob,
) async {
  await _pump(tester, size, dpr, libraryBlob: blob);
  final demo = find.byKey(const Key('demo'));
  if (demo.evaluate().isNotEmpty) {
    await tester.tap(demo);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.byKey(const Key('nav-library')));
  await tester.pumpAndSettle();
}

Future<void> _scrollFolderRow(WidgetTester tester) async {
  final row = find.byWidgetPredicate(
    (w) => w is ListView && w.scrollDirection == Axis.horizontal,
  );
  if (row.evaluate().isEmpty) return;
  await tester.drag(row.first, const Offset(-200, 0));
  await tester.pumpAndSettle();
}

Future<void> _shot(WidgetTester tester, String name, double dpr) async {
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final boundary =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: dpr);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_outDir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _scrollDown(WidgetTester tester, double dy) async {
  await tester.drag(
    find.byType(CustomScrollView).hitTestable().first,
    Offset(0, -dy),
  );
  await tester.pumpAndSettle();
}

void _suite(String platform, Size size, double dpr) {
  testWidgets('$platform screenshots', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, size, dpr);
    await _shot(tester, '$platform-1-login', dpr);

    await tester.tap(find.byKey(const Key('demo')));
    await tester.pumpAndSettle();
    await _shot(tester, '$platform-2-movies', dpr);

    expect(find.byType(HeroBanner), findsNothing);
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is PosterCard && w.progress == null,
      ).hitTestable().first,
    );
    await tester.pumpAndSettle();
    await _shot(tester, '$platform-3-movie-detail', dpr);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await _scrollDown(tester, size.height * 0.8);
    await _shot(tester, '$platform-4-movies-grid', dpr);

    await tester.tap(find.byKey(const Key('nav-series')));
    await tester.pumpAndSettle();
    await _shot(tester, '$platform-5-series', dpr);

    await tester.tap(find.byKey(const Key('nav-live')));
    await tester.pumpAndSettle();
    await _shot(tester, '$platform-6-live', dpr);

    await _pumpLibrary(tester, size, dpr, _seededLibrary());
    await _shot(tester, '$platform-7-library-empty', dpr);

    await _pumpLibrary(
      tester,
      size,
      dpr,
      _seededLibrary(
        items: [
          {
            'key': 'movie:2',
            'kind': 'movie',
            'id': 2,
            'folderId': 'movies',
            'addedAtMs': 4,
          },
          {
            'key': 'movie:3',
            'kind': 'movie',
            'id': 3,
            'folderId': 'movies',
            'addedAtMs': 3,
          },
          {
            'key': 'series:500',
            'kind': 'series',
            'id': 500,
            'folderId': 'series',
            'addedAtMs': 2,
          },
        ],
      ),
    );
    await _shot(tester, '$platform-8-library-folders', dpr);

    final customBlob = _seededLibrary(
      folders: [
        {'id': 'custom-marvel', 'name': 'Marvel', 'icon': 'bolt'},
      ],
      items: [
        for (final id in [1, 2, 3, 10, 11, 12])
          {
            'key': 'movie:$id',
            'kind': 'movie',
            'id': id,
            'folderId': 'custom-marvel',
            'addedAtMs': id,
          },
        for (final id in [500, 501, 502])
          {
            'key': 'series:$id',
            'kind': 'series',
            'id': id,
            'folderId': 'custom-marvel',
            'addedAtMs': id,
          },
      ],
    );
    await _pumpLibrary(tester, size, dpr, customBlob);
    if (size.width < 600) await _scrollFolderRow(tester);
    await _shot(tester, '$platform-9-library-custom', dpr);

    await tester.ensureVisible(
      find.byKey(const Key('library-folder-custom-marvel')),
    );
    await tester.tap(find.byKey(const Key('library-folder-custom-marvel')));
    await tester.pumpAndSettle();
    await _shot(tester, '$platform-10-library-inside', dpr);

    await _pumpLibrary(tester, size, dpr, customBlob);
    await tester.tap(find.byKey(const Key('library-new-folder')));
    await tester.pumpAndSettle();
    await _shot(tester, '$platform-11-library-create', dpr);

    await _pumpLibrary(tester, size, dpr, customBlob);
    if (size.width < 600) await _scrollFolderRow(tester);
    await tester.ensureVisible(
      find.byKey(const Key('library-folder-delete-custom-marvel')),
    );
    await tester.tap(
      find.byKey(const Key('library-folder-delete-custom-marvel')),
    );
    await tester.pumpAndSettle();
    await _shot(tester, '$platform-12-library-delete', dpr);
  });
}

void main() {
  if (_outDir == null) {
    test('screenshots skipped (SCREENSHOTS_DIR not set)', () {}, skip: true);
    return;
  }
  _suite('windows', const Size(1280, 800), 1);
  _suite('android', const Size(412, 892), 2.625);
}
