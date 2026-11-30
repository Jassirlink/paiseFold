import 'package:flutter/material.dart';

abstract final class FoldTheme {
  static const forest = Color(0xFF173F35);
  static const cream = Color(0xFFF7F4EA);
  static const lime = Color(0xFFD7F171);

  static final light = _build(Brightness.light);
  static final dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final colors =
        ColorScheme.fromSeed(
          seedColor: forest,
          brightness: brightness,
        ).copyWith(
          primary: dark ? const Color(0xFFCCE888) : forest,
          onPrimary: dark ? const Color(0xFF152915) : Colors.white,
          primaryContainer: dark
              ? const Color(0xFF334D37)
              : const Color(0xFFE7EDDA),
          onPrimaryContainer: dark ? const Color(0xFFE3F2D1) : forest,
          surface: dark ? const Color(0xFF151D19) : cream,
          surfaceContainerLow: dark
              ? const Color(0xFF1D2922)
              : const Color(0xFFFFFCF4),
          surfaceContainerHigh: dark
              ? const Color(0xFF2C3A30)
              : const Color(0xFFEFEFE2),
          onSurface: dark ? const Color(0xFFF3F2E5) : const Color(0xFF1C2B22),
          onSurfaceVariant: dark
              ? const Color(0xFFB6C4B8)
              : const Color(0xFF526155),
          outline: dark ? const Color(0xFF86968A) : const Color(0xFF758578),
          outlineVariant: dark
              ? const Color(0xFF3B4A3E)
              : const Color(0xFFD9DFCF),
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: 'Manrope',
      scaffoldBackgroundColor: colors.surface,
    );
    final text = base.textTheme;
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return base.copyWith(
      textTheme: text.copyWith(
        headlineMedium: foldWeight(
          text.headlineMedium!,
          800,
        ).copyWith(letterSpacing: -0.7),
        headlineSmall: foldWeight(
          text.headlineSmall!,
          800,
        ).copyWith(letterSpacing: -0.5),
        titleLarge: foldWeight(
          text.titleLarge!,
          800,
        ).copyWith(letterSpacing: -0.4),
        titleMedium: foldWeight(text.titleMedium!, 750),
        titleSmall: foldWeight(text.titleSmall!, 700),
        labelLarge: foldWeight(text.labelLarge!, 750),
        labelMedium: foldWeight(text.labelMedium!, 750),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: BorderSide(color: colors.outlineVariant),
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: fieldBorder,
        enabledBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
        errorMaxLines: 3,
      ),
      dividerTheme: DividerThemeData(color: colors.outlineVariant),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}

TextStyle foldWeight(TextStyle style, double weight) =>
    style.copyWith(fontVariations: [FontVariation.weight(weight)]);
