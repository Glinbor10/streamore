import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';
import 'package:streamora/shared/widgets/nav.dart';

const _items = [
  NavItem(
    id: 'movies',
    label: 'Películas',
    icon: Icons.movie_outlined,
    selectedIcon: Icons.movie,
  ),
  NavItem(
    id: 'series',
    label: 'Series',
    icon: Icons.tv_outlined,
    selectedIcon: Icons.tv,
  ),
];

/// WCAG 2.x contrast ratio between two opaque colors.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  testWidgets('selected nav label is readable on its pill (4.5:1)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          bottomNavigationBar: FloatingPillNavBar(
            items: _items,
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    );

    final label = tester.widget<Text>(find.text('Películas'));
    // The pill is the accent at 18% over the bar surface.
    final pill = Color.alphaBlend(
      AppColors.accent.withValues(alpha: 0.18),
      AppColors.surface,
    );

    expect(_contrast(label.style!.color!, pill), greaterThanOrEqualTo(4.5));
  });
}
