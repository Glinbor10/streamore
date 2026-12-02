import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/features/catalog/domain/media.dart';
import 'package:streamora/features/catalog/domain/media_labels.dart';
import 'package:streamora/features/catalog/presentation/catalog_providers.dart';
import 'package:streamora/features/catalog/presentation/movie_detail_screen.dart';
import 'package:streamora/shared/theme/app_theme.dart';

void main() {
  group('durationLabel', () {
    test('turns a clock into minutes', () {
      expect(durationLabel('00:27:00'), '27 min');
      expect(durationLabel('00:05:30'), '6 min');
    });

    test('keeps hours when there are some', () {
      expect(durationLabel('01:30:05'), '1 h 30 min');
      expect(durationLabel('02:00:00'), '2 h');
    });

    test('leaves anything else untouched', () {
      expect(durationLabel('95 min'), '95 min');
      expect(durationLabel(null), isNull);
      expect(durationLabel('  '), isNull);
    });
  });

  group('spacedList', () {
    test('adds the missing space after commas', () {
      expect(
        spacedList('Bret Iwan,Kaitlyn Robrock'),
        'Bret Iwan, Kaitlyn Robrock',
      );
      expect(spacedList('A , B,  C'), 'A, B, C');
    });

    test('keeps null and blanks', () {
      expect(spacedList(null), isNull);
      expect(spacedList(' '), isNull);
    });
  });

  group('genreList', () {
    test('splits on slashes and commas', () {
      expect(genreList('Animación / Familia, Comedia'), [
        'Animación',
        'Familia',
        'Comedia',
      ]);
      expect(genreList(null), isEmpty);
    });
  });

  group('MovieDetailScreen', () {
    final movie = Movie(id: 1, title: 'Mickey', year: '2025', rating: 8);

    Future<void> pump(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            movieDetailProvider(movie).overrideWith(
              (ref) async => const MovieDetail(
                genre: 'Animación / Familia / Comedia',
                duration: '27 min',
                cast: 'Bret Iwan, Tony Anselmo',
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: MovieDetailScreen(movie: movie),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows genres as chips instead of a slash line', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('Animación'), findsOneWidget);
      expect(find.text('Familia'), findsOneWidget);
      expect(find.textContaining(' / '), findsNothing);
      expect(find.textContaining('27 min'), findsOneWidget);
    });

    testWidgets('the back button has a scrim and a 48 px target', (
      tester,
    ) async {
      await pump(tester);

      final back = find.byKey(const Key('detail-back'));
      expect(back, findsOneWidget);
      final size = tester.getSize(back);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });
  });
}
