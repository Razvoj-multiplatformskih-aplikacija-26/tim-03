/// Colors as 0xAARRGGBB numbers, so Flutter reads them as `Color` and the web as CSS variables.
///
/// The values were computed once from the brand green 0xFF2A7F74 with `ColorScheme.fromSeed`.
final class ColorTokens {
  const ColorTokens({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.surface,
    required this.onSurface,
    required this.surfaceDim,
    required this.surfaceBright,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.inversePrimary,
    required this.shadow,
    required this.scrim,
  });

  final int primary;
  final int onPrimary;
  final int primaryContainer;
  final int onPrimaryContainer;
  final int secondary;
  final int onSecondary;
  final int secondaryContainer;
  final int onSecondaryContainer;
  final int tertiary;
  final int onTertiary;
  final int tertiaryContainer;
  final int onTertiaryContainer;
  final int error;
  final int onError;
  final int errorContainer;
  final int onErrorContainer;
  final int surface;
  final int onSurface;
  final int surfaceDim;
  final int surfaceBright;
  final int surfaceContainerLowest;
  final int surfaceContainerLow;
  final int surfaceContainer;
  final int surfaceContainerHigh;
  final int surfaceContainerHighest;
  final int onSurfaceVariant;
  final int outline;
  final int outlineVariant;
  final int inverseSurface;
  final int onInverseSurface;
  final int inversePrimary;
  final int shadow;
  final int scrim;

  static const light = ColorTokens(
    primary: 0xFF006A60,
    onPrimary: 0xFFFFFFFF,
    primaryContainer: 0xFF9EF2E4,
    onPrimaryContainer: 0xFF005048,
    secondary: 0xFF4A635F,
    onSecondary: 0xFFFFFFFF,
    secondaryContainer: 0xFFCCE8E2,
    onSecondaryContainer: 0xFF334B47,
    tertiary: 0xFFB8621B,
    onTertiary: 0xFFFFFFFF,
    tertiaryContainer: 0xFFFFDCC2,
    onTertiaryContainer: 0xFF4A2800,
    error: 0xFFBA1A1A,
    onError: 0xFFFFFFFF,
    errorContainer: 0xFFFFDAD6,
    onErrorContainer: 0xFF93000A,
    surface: 0xFFF4FBF8,
    onSurface: 0xFF161D1C,
    surfaceDim: 0xFFD5DBD9,
    surfaceBright: 0xFFF4FBF8,
    surfaceContainerLowest: 0xFFFFFFFF,
    surfaceContainerLow: 0xFFEFF5F2,
    surfaceContainer: 0xFFE9EFED,
    surfaceContainerHigh: 0xFFE3EAE7,
    surfaceContainerHighest: 0xFFDDE4E1,
    onSurfaceVariant: 0xFF3F4947,
    outline: 0xFF6F7977,
    outlineVariant: 0xFFBEC9C6,
    inverseSurface: 0xFF2B3230,
    onInverseSurface: 0xFFECF2EF,
    inversePrimary: 0xFF82D5C8,
    shadow: 0xFF000000,
    scrim: 0xFF000000,
  );

  static const dark = ColorTokens(
    primary: 0xFF82D5C8,
    onPrimary: 0xFF003731,
    primaryContainer: 0xFF005048,
    onPrimaryContainer: 0xFF9EF2E4,
    secondary: 0xFFB1CCC6,
    onSecondary: 0xFF1C3531,
    secondaryContainer: 0xFF334B47,
    onSecondaryContainer: 0xFFCCE8E2,
    tertiary: 0xFFF4A261,
    onTertiary: 0xFF153349,
    tertiaryContainer: 0xFF6B3A10,
    onTertiaryContainer: 0xFFFFDCC2,
    error: 0xFFFFB4AB,
    onError: 0xFF690005,
    errorContainer: 0xFF93000A,
    onErrorContainer: 0xFFFFDAD6,
    surface: 0xFF0E1513,
    onSurface: 0xFFDDE4E1,
    surfaceDim: 0xFF0E1513,
    surfaceBright: 0xFF343B39,
    surfaceContainerLowest: 0xFF090F0E,
    surfaceContainerLow: 0xFF161D1C,
    surfaceContainer: 0xFF1A211F,
    surfaceContainerHigh: 0xFF252B2A,
    surfaceContainerHighest: 0xFF303635,
    onSurfaceVariant: 0xFFBEC9C6,
    outline: 0xFF899390,
    outlineVariant: 0xFF3F4947,
    inverseSurface: 0xFFDDE4E1,
    onInverseSurface: 0xFF2B3230,
    inversePrimary: 0xFF006A60,
    shadow: 0xFF000000,
    scrim: 0xFF000000,
  );
}

final class StatusToneTokens {
  const StatusToneTokens(this.background, this.foreground);

  final int background;
  final int foreground;
}

final class StatusColorTokens {
  const StatusColorTokens({
    required this.pending,
    required this.confirmed,
    required this.inProgress,
    required this.readyForPickup,
    required this.completed,
    required this.rejected,
    required this.cancelled,
  });

  final StatusToneTokens pending;
  final StatusToneTokens confirmed;
  final StatusToneTokens inProgress;
  final StatusToneTokens readyForPickup;
  final StatusToneTokens completed;
  final StatusToneTokens rejected;
  final StatusToneTokens cancelled;

  static const light = StatusColorTokens(
    pending: StatusToneTokens(0xFFFBE7C6, 0xFF7A4E00),
    confirmed: StatusToneTokens(0xFFD4EDDA, 0xFF1E6B3A),
    inProgress: StatusToneTokens(0xFFD3E5F5, 0xFF1F5A8C),
    readyForPickup: StatusToneTokens(0xFFE6DDF5, 0xFF5B3C99),
    completed: StatusToneTokens(0xFFE3E6E8, 0xFF45505A),
    rejected: StatusToneTokens(0xFFF6D6D3, 0xFF9A2A1F),
    cancelled: StatusToneTokens(0xFFEFE0DC, 0xFF7D4A3E),
  );

  static const dark = StatusColorTokens(
    pending: StatusToneTokens(0xFF4D3A12, 0xFFF5CF87),
    confirmed: StatusToneTokens(0xFF1E4A2D, 0xFF9FDDB3),
    inProgress: StatusToneTokens(0xFF1D3F5E, 0xFFA6CDF0),
    readyForPickup: StatusToneTokens(0xFF3D2D63, 0xFFCDB8F2),
    completed: StatusToneTokens(0xFF353B40, 0xFFC5CCD2),
    rejected: StatusToneTokens(0xFF5A2420, 0xFFF2B4AC),
    cancelled: StatusToneTokens(0xFF4A332D, 0xFFE3BFB5),
  );
}
