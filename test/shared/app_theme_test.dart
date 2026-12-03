import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';

/// WCAG 2.x contrast ratio between two opaque colors.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('dark palette uses a near-black background and a deep blue accent', () {
    expect(AppColors.background, const Color(0xFF05070C));
    expect(AppColors.accent, const Color(0xFF3F7FD1));
    expect(AppColors.onAccent, const Color(0xFFFFFFFF));
    expect(AppColors.background.computeLuminance(), lessThan(0.02));
    expect(
      AppColors.accent.computeLuminance(),
      lessThan(AppColors.text.computeLuminance()),
    );
  });

  test('text on the filled accent reaches WCAG AA (4.5:1)', () {
    expect(
      _contrast(AppColors.onAccent, AppColors.accentFill),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('filled accent stays visible against the surface (3:1)', () {
    expect(
      _contrast(AppColors.accentFill, AppColors.surface),
      greaterThanOrEqualTo(3),
    );
  });

  test('filled buttons and selected chips use the filled accent', () {
    final theme = AppTheme.dark();
    final button = theme.filledButtonTheme.style!.backgroundColor!;
    expect(button.resolve(<WidgetState>{}), AppColors.accentFill);
    expect(theme.chipTheme.selectedColor, AppColors.accentFill);
  });
}
