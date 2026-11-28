import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';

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
}
