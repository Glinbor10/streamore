import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/app/library_widgets.dart';
import 'package:streamora/shared/widgets/artwork.dart';

void main() {
  Future<void> pump(WidgetTester tester, int count) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 100,
          height: 100,
          child: FolderMosaic(
            covers: [
              for (var i = 0; i < count; i++) (title: 'T$i', imageUrl: null),
            ],
          ),
        ),
      ),
    ),
  );

  testWidgets('an empty folder shows a folder icon', (tester) async {
    await pump(tester, 0);
    expect(find.byIcon(Icons.folder_outlined), findsOneWidget);
    expect(find.byType(Artwork), findsNothing);
  });

  testWidgets('one title fills the whole cover', (tester) async {
    await pump(tester, 1);
    expect(find.byType(Artwork), findsOneWidget);
    expect(find.byKey(const Key('mosaic-empty-slot')), findsNothing);
  });

  testWidgets('two or three titles keep the 2x2 grid with empty slots', (
    tester,
  ) async {
    await pump(tester, 2);
    expect(find.byType(Artwork), findsNWidgets(2));
    expect(find.byKey(const Key('mosaic-empty-slot')), findsNWidgets(2));

    await pump(tester, 3);
    expect(find.byType(Artwork), findsNWidgets(3));
    expect(find.byKey(const Key('mosaic-empty-slot')), findsOneWidget);
  });

  testWidgets('four titles fill the grid', (tester) async {
    await pump(tester, 4);
    expect(find.byType(Artwork), findsNWidgets(4));
    expect(find.byKey(const Key('mosaic-empty-slot')), findsNothing);
  });
}
