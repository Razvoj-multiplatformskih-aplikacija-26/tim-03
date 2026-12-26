import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import 'status_colors.dart';

abstract final class SapaTheme {
  static ThemeData light() => _build(SapaColorSchemes.light, OrderStatusColors.light);

  static ThemeData dark() => _build(SapaColorSchemes.dark, OrderStatusColors.dark);

  static ThemeData _build(ColorScheme scheme, OrderStatusColors statusColors) {
    final textTheme = SapaTypography.textTheme(scheme);
    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md));
    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.md),
      borderSide: BorderSide(color: color, width: width),
    );
    return ThemeData(
      colorScheme: scheme,
      textTheme: textTheme,
      fontFamily: SapaTypography.family,
      package: SapaTypography.package,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 52), shape: rounded, textStyle: textTheme.labelLarge),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: rounded,
          side: BorderSide(color: scheme.outline),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48), shape: rounded, textStyle: textTheme.labelLarge),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.tertiaryContainer,
        foregroundColor: scheme.onTertiaryContainer,
        extendedTextStyle: textTheme.labelLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.lg),
        border: border(scheme.outlineVariant),
        enabledBorder: border(scheme.outlineVariant),
        focusedBorder: border(scheme.primary, 2),
        errorBorder: border(scheme.error),
        focusedErrorBorder: border(scheme.error, 2),
        labelStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        helperStyle: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
        helperMaxLines: 2,
        errorMaxLines: 3,
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: scheme.primaryContainer,
        labelStyle: textTheme.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.sm),
        showCheckmark: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sm)),
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.onInverseSurface),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.xl)),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      extensions: [statusColors],
    );
  }
}

abstract final class SapaColorSchemes {
  static final light = _fromTokens(ColorTokens.light, Brightness.light);
  static final dark = _fromTokens(ColorTokens.dark, Brightness.dark);

  static ColorScheme _fromTokens(ColorTokens tokens, Brightness brightness) => ColorScheme(
    brightness: brightness,
    primary: Color(tokens.primary),
    onPrimary: Color(tokens.onPrimary),
    primaryContainer: Color(tokens.primaryContainer),
    onPrimaryContainer: Color(tokens.onPrimaryContainer),
    secondary: Color(tokens.secondary),
    onSecondary: Color(tokens.onSecondary),
    secondaryContainer: Color(tokens.secondaryContainer),
    onSecondaryContainer: Color(tokens.onSecondaryContainer),
    tertiary: Color(tokens.tertiary),
    onTertiary: Color(tokens.onTertiary),
    tertiaryContainer: Color(tokens.tertiaryContainer),
    onTertiaryContainer: Color(tokens.onTertiaryContainer),
    error: Color(tokens.error),
    onError: Color(tokens.onError),
    errorContainer: Color(tokens.errorContainer),
    onErrorContainer: Color(tokens.onErrorContainer),
    surface: Color(tokens.surface),
    onSurface: Color(tokens.onSurface),
    surfaceDim: Color(tokens.surfaceDim),
    surfaceBright: Color(tokens.surfaceBright),
    surfaceContainerLowest: Color(tokens.surfaceContainerLowest),
    surfaceContainerLow: Color(tokens.surfaceContainerLow),
    surfaceContainer: Color(tokens.surfaceContainer),
    surfaceContainerHigh: Color(tokens.surfaceContainerHigh),
    surfaceContainerHighest: Color(tokens.surfaceContainerHighest),
    onSurfaceVariant: Color(tokens.onSurfaceVariant),
    outline: Color(tokens.outline),
    outlineVariant: Color(tokens.outlineVariant),
    inverseSurface: Color(tokens.inverseSurface),
    onInverseSurface: Color(tokens.onInverseSurface),
    inversePrimary: Color(tokens.inversePrimary),
    shadow: Color(tokens.shadow),
    scrim: Color(tokens.scrim),
  );
}

abstract final class SapaTypography {
  static const family = fontFamily;

  static const package = 'ui';

  static TextStyle _style(TypeStyleTokens tokens) => TextStyle(
    fontFamily: family,
    package: package,
    fontSize: tokens.size,
    fontWeight: FontWeight.values[tokens.weight ~/ 100 - 1],
    height: tokens.height,
    letterSpacing: tokens.letterSpacing,
  );

  static TextTheme textTheme(ColorScheme scheme) => TextTheme(
    displayLarge: _style(TypeScale.displayLarge),
    displayMedium: _style(TypeScale.displayMedium),
    displaySmall: _style(TypeScale.displaySmall),
    headlineLarge: _style(TypeScale.headlineLarge),
    headlineMedium: _style(TypeScale.headlineMedium),
    headlineSmall: _style(TypeScale.headlineSmall),
    titleLarge: _style(TypeScale.titleLarge),
    titleMedium: _style(TypeScale.titleMedium),
    titleSmall: _style(TypeScale.titleSmall),
    bodyLarge: _style(TypeScale.bodyLarge),
    bodyMedium: _style(TypeScale.bodyMedium),
    bodySmall: _style(TypeScale.bodySmall),
    labelLarge: _style(TypeScale.labelLarge),
    labelMedium: _style(TypeScale.labelMedium),
    labelSmall: _style(TypeScale.labelSmall),
  ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
}
