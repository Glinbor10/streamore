import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/player/presentation/track_picker_sheet.dart';
import 'package:streamora/shared/theme/app_theme.dart';

Future<void> _open(
  WidgetTester tester,
  List<TrackPickerOption> options, {
  String? emptyMessage,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showTrackPicker(
            context,
            title: 'Audio',
            options: options,
            emptyMessage: emptyMessage,
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  group('trackLabel', () {
    test('joins title, language and id', () {
      expect(
        trackLabel(
          title: ' Main ',
          language: 'es',
          id: '2',
          fallback: 'Audio track',
        ),
        'Main · es · #2',
      );
    });

    test('uses the fallback when there is nothing to show', () {
      expect(
        trackLabel(title: ' ', language: null, id: '', fallback: 'Audio track'),
        'Audio track',
      );
    });
  });

  group('activeTrackId', () {
    test('keeps an explicit choice', () {
      expect(activeTrackId(current: '3', resolved: '1'), '3');
      expect(activeTrackId(current: 'no', resolved: '1'), 'no');
    });

    test('resolves the automatic choice to the track mpv picked', () {
      expect(activeTrackId(current: 'auto', resolved: '2'), '2');
      expect(activeTrackId(current: 'auto', resolved: 'no'), 'no');
    });

    test('has no active track when auto cannot be resolved', () {
      expect(activeTrackId(current: 'auto', resolved: null), isNull);
    });
  });

  group('showTrackPicker', () {
    testWidgets('separates the title from compact options', (tester) async {
      await _open(tester, [
        TrackPickerOption(
          label: 'One',
          selected: false,
          onSelected: () async {},
        ),
      ]);

      expect(find.byType(Divider), findsOneWidget);
      final tile = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'One'),
      );
      expect(tile.dense, isTrue);
    });

    testWidgets('marks the selected option with the accent colour', (
      tester,
    ) async {
      await _open(tester, [
        TrackPickerOption(
          label: 'One',
          selected: false,
          onSelected: () async {},
        ),
        TrackPickerOption(
          label: 'Two',
          selected: true,
          onSelected: () async {},
        ),
      ]);

      expect(find.text('Audio'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      final selected = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Two'),
      );
      expect(selected.selected, isTrue);
      expect(selected.selectedColor, AppColors.accent);
      expect(
        tester.widget<ListTile>(find.widgetWithText(ListTile, 'One')).selected,
        isFalse,
      );
    });

    testWidgets('runs the selection and closes the sheet', (tester) async {
      var chosen = '';
      await _open(tester, [
        TrackPickerOption(
          label: 'One',
          selected: false,
          onSelected: () async => chosen = 'one',
        ),
      ]);

      await tester.tap(find.text('One'));
      await tester.pumpAndSettle();

      expect(chosen, 'one');
      expect(find.text('Audio'), findsNothing);
    });

    testWidgets('shows the empty message only without options', (tester) async {
      await _open(tester, const [], emptyMessage: 'Nothing here');

      expect(find.text('Nothing here'), findsOneWidget);
    });
  });
}
