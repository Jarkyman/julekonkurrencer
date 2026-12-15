import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'dimensions.dart';

class AppColors {
  const AppColors._();

  static const pine = Color(0xFF153B32);
  static const frost = Color(0xFFDBEDC5);
  static const ink = Color(0xFF182C26);
  static const mist = Color(0xFFF2F6F0);
  static const berry = Color(0xFF832F4C);
  static const night = Color(0xFF111E1A);
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final background = dark ? AppColors.night : AppColors.mist;
    final panel = dark ? const Color(0xFF20312A) : Colors.white;
    final border = dark ? const Color(0xFF3D5146) : const Color(0xFFD6E1D6);
    final colors =
        ColorScheme.fromSeed(
          seedColor: AppColors.pine,
          brightness: brightness,
        ).copyWith(
          primary: dark ? AppColors.frost : AppColors.pine,
          onPrimary: dark ? AppColors.pine : Colors.white,
          primaryContainer: dark ? const Color(0xFF2D493B) : AppColors.frost,
          onPrimaryContainer: dark ? AppColors.frost : AppColors.pine,
          secondaryContainer: dark
              ? const Color(0xFF354C42)
              : const Color(0xFFE5EEE6),
          onSecondaryContainer: dark ? const Color(0xFFE3EEE2) : AppColors.pine,
          surface: panel,
          surfaceContainerLowest: panel,
          surfaceContainerLow: background,
          surfaceContainerHigh: dark
              ? const Color(0xFF293C32)
              : const Color(0xFFE9F0E8),
          onSurface: dark ? const Color(0xFFE9F0E7) : AppColors.ink,
          onSurfaceVariant: dark
              ? const Color(0xFFBACCC0)
              : const Color(0xFF4D6558),
          outline: dark ? const Color(0xFF768B7E) : const Color(0xFF74867A),
          outlineVariant: border,
          error: dark ? const Color(0xFFFFB0BE) : AppColors.berry,
          errorContainer: dark
              ? const Color(0xFF582B3B)
              : const Color(0xFFF7E3E9),
          onErrorContainer: dark ? const Color(0xFFFFDAE4) : AppColors.berry,
        );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: background,
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: colors.primary,
      ),
    );
    const display = 'Bricolage Grotesque';
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Dimensions.controlRadius),
      borderSide: BorderSide(color: colors.outline),
    );
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineLarge: TextStyle(
          fontFamily: display,
          fontSize: Dimensions.displayText,
          fontWeight: FontWeight.w700,
          height: 1.05,
          color: colors.onSurface,
        ),
        headlineMedium: TextStyle(
          fontFamily: display,
          fontSize: Dimensions.headingText,
          fontWeight: FontWeight.w700,
          height: 1.13,
          color: colors.onSurface,
        ),
        titleLarge: TextStyle(
          fontFamily: display,
          fontSize: Dimensions.titleText,
          fontWeight: FontWeight.w700,
          color: colors.onSurface,
        ),
        bodyLarge: TextStyle(
          fontSize: Dimensions.bodyText,
          color: colors.onSurface,
          height: 1.38,
        ),
        bodySmall: TextStyle(
          fontSize: Dimensions.captionText,
          color: colors.onSurfaceVariant,
          height: 1.3,
        ),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: background,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: display,
          fontSize: Dimensions.titleText,
          fontWeight: FontWeight.w700,
          color: colors.onSurface,
        ),
      ),
      cardColor: panel,
      dividerTheme: DividerThemeData(color: border, space: 1, thickness: 1),
      drawerTheme: DrawerThemeData(
        backgroundColor: panel,
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, Dimensions.control),
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.gutter),
          shape: const StadiumBorder(),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 2,
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: panel,
        contentPadding: const EdgeInsets.all(Dimensions.lg),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        showCheckmark: true,
        checkmarkColor: colors.onPrimaryContainer,
        side: BorderSide(color: border),
        shape: const StadiumBorder(),
        backgroundColor: panel,
        selectedColor: colors.primaryContainer,
        labelStyle: TextStyle(
          color: colors.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: panel,
        modalBackgroundColor: panel,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(Dimensions.panelRadius),
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
