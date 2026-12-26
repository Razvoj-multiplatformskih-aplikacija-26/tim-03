/// The font of every client: `ui` bundles it for Flutter, the public web serves it as a file.
const fontFamily = 'Rubik';

final class TypeStyleTokens {
  const TypeStyleTokens({required this.size, required this.weight, required this.height, this.letterSpacing});

  final double size;
  final int weight;
  final double height;

  /// Null leaves the default of the platform.
  final double? letterSpacing;
}

abstract final class TypeScale {
  static const displayLarge = TypeStyleTokens(size: 52, weight: 700, height: 1.15, letterSpacing: -1);
  static const displayMedium = TypeStyleTokens(size: 42, weight: 700, height: 1.15, letterSpacing: -0.5);
  static const displaySmall = TypeStyleTokens(size: 34, weight: 700, height: 1.15);
  static const headlineLarge = TypeStyleTokens(size: 30, weight: 500, height: 1.15);
  static const headlineMedium = TypeStyleTokens(size: 26, weight: 500, height: 1.15);
  static const headlineSmall = TypeStyleTokens(size: 22, weight: 500, height: 1.15);
  static const titleLarge = TypeStyleTokens(size: 20, weight: 500, height: 1.2);
  static const titleMedium = TypeStyleTokens(size: 16, weight: 500, height: 1.2);
  static const titleSmall = TypeStyleTokens(size: 14, weight: 500, height: 1.2);
  static const bodyLarge = TypeStyleTokens(size: 16, weight: 400, height: 1.4);
  static const bodyMedium = TypeStyleTokens(size: 14, weight: 400, height: 1.4);
  static const bodySmall = TypeStyleTokens(size: 12, weight: 400, height: 1.4);
  static const labelLarge = TypeStyleTokens(size: 14, weight: 500, height: 1.2, letterSpacing: 0.1);
  static const labelMedium = TypeStyleTokens(size: 12, weight: 500, height: 1.2, letterSpacing: 0.3);
  static const labelSmall = TypeStyleTokens(size: 11, weight: 500, height: 1.2, letterSpacing: 0.4);
}
