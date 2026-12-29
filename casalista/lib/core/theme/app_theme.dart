import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static final light = build(false), dark = build(true);
  static ThemeData build(bool dark) {
    final primary = dark ? AppColors.sage : AppColors.forest;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.leaf,
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: primary,
          onPrimary: dark ? AppColors.ink : Colors.white,
          surface: dark ? const Color(0xff223229) : Colors.white,
          onSurface: dark ? AppColors.cream : AppColors.ink,
          onSurfaceVariant: dark
              ? const Color(0xffb4c1b5)
              : const Color(0xff68766b),
          outlineVariant: dark
              ? const Color(0xff35473a)
              : const Color(0xffe0e5dc),
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: scheme.outlineVariant),
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? const Color(0xff17231c) : AppColors.cream,
      cardTheme: CardThemeData(
        shape: shape,
        color: scheme.surface,
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 1,
        shadowColor: Colors.black12,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 50)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: AppColors.sun,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 12, color: scheme.onSurface),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.ink
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
