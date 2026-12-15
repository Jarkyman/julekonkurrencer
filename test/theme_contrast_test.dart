import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:julekonkurrencer/theme/app_theme.dart';

void main() {
  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    test(
      'Calendar text and controls have contrast in ${theme.brightness.name}',
      () {
        final colors = theme.colorScheme;
        for (final (foreground, background) in [
          (colors.onSurface, theme.scaffoldBackgroundColor),
          (colors.onSurface, colors.surface),
          (colors.onSurfaceVariant, colors.surface),
          (colors.onSurfaceVariant, theme.scaffoldBackgroundColor),
          (colors.onPrimary, colors.primary),
          (colors.onSurface, colors.primaryContainer),
          (colors.onSurfaceVariant, colors.primaryContainer),
          (colors.onErrorContainer, colors.errorContainer),
          (colors.onSecondaryContainer, colors.secondaryContainer),
          (Colors.white, AppColors.pine),
          (AppColors.frost, AppColors.pine),
        ]) {
          expect(contrast(foreground, background), greaterThanOrEqualTo(4.5));
        }
        expect(
          contrast(colors.outline, colors.surface),
          greaterThanOrEqualTo(3),
        );
      },
    );
  }
}

double contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance() + 0.05;
  final b = background.computeLuminance() + 0.05;
  return a > b ? a / b : b / a;
}
