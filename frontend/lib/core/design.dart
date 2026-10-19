import 'package:flutter/material.dart';

abstract final class Design {
  static ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xff51dfc3),
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: dark
          ? scheme.copyWith(
              primary: const Color(0xff51dfc3),
              secondary: const Color(0xff69b9ff),
              tertiary: const Color(0xffb6a4ff),
              surface: const Color(0xff1b222a),
            )
          : scheme,
      scaffoldBackgroundColor: dark ? const Color(0xff101419) : null,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      cardTheme: CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );
  }
}
