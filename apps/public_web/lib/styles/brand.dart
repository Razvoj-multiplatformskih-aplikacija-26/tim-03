import 'package:design_tokens/design_tokens.dart' as tokens;
import 'package:jaspr/dom.dart';

String cssColor(int argb) => '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// The tokens are pixels; `rem` keeps the same size and still follows the font size set in the browser.
String _rem(double pixels) => '${pixels / 16}rem';

String _font(tokens.TypeStyleTokens style) =>
    "${style.weight} ${_rem(style.size)}/${style.height} '${tokens.fontFamily}', system-ui, sans-serif";

Map<String, String> colorVariables(tokens.ColorTokens colors) => {
  '--color-primary': cssColor(colors.primary),
  '--color-on-primary': cssColor(colors.onPrimary),
  '--color-surface': cssColor(colors.surface),
  '--color-on-surface': cssColor(colors.onSurface),
  '--color-on-surface-variant': cssColor(colors.onSurfaceVariant),
  '--color-surface-container': cssColor(colors.surfaceContainer),
  '--color-outline': cssColor(colors.outline),
  '--color-outline-variant': cssColor(colors.outlineVariant),
};

final sizeVariables = {
  '--space-sm': _rem(tokens.Spacing.sm),
  '--space-md': _rem(tokens.Spacing.md),
  '--space-lg': _rem(tokens.Spacing.lg),
  '--space-xl': _rem(tokens.Spacing.xl),
  '--space-xxl': _rem(tokens.Spacing.xxl),
  '--radius-md': '${tokens.Radii.md}px',
  '--radius-pill': '${tokens.Radii.pill}px',
};

final fontVariables = {
  '--font-h1': _font(tokens.TypeScale.displaySmall),
  '--font-h2': _font(tokens.TypeScale.headlineSmall),
  '--font-h3': _font(tokens.TypeScale.titleLarge),
  '--font-body': _font(tokens.TypeScale.bodyLarge),
  '--font-strong': _font(tokens.TypeScale.titleMedium),
  '--font-small': _font(tokens.TypeScale.bodyMedium),
};

/// The browser picks the scheme from the setting of the system, as `ThemeMode.system` does in the Flutter apps.
final brandStyles = [
  css(':root').styles(
    raw: {
      'color-scheme': 'light dark',
      ...colorVariables(tokens.ColorTokens.light),
      ...sizeVariables,
      ...fontVariables,
    },
  ),
  css.media(MediaQuery.all(prefersColorScheme: .dark), [
    css(':root').styles(raw: colorVariables(tokens.ColorTokens.dark)),
  ]),
  css('*, *::before, *::after').styles(raw: {'box-sizing': 'border-box'}),
  css('body').styles(
    margin: .zero,
    color: const Color.variable('--color-on-surface'),
    backgroundColor: const Color.variable('--color-surface'),
    raw: {'font': 'var(--font-body)'},
  ),
  css('h1').styles(raw: {'font': 'var(--font-h1)'}),
  css('h2').styles(raw: {'font': 'var(--font-h2)'}),
  css('h3').styles(raw: {'font': 'var(--font-h3)'}),
  css('a').styles(color: const Color.variable('--color-primary')),
  css(':focus-visible').styles(raw: {'outline': '3px solid var(--color-on-surface)', 'outline-offset': '3px'}),
  css('main').styles(
    maxWidth: 46.rem,
    padding: .symmetric(vertical: const Unit.variable('--space-lg'), horizontal: const Unit.variable('--space-lg')),
    margin: .symmetric(horizontal: .auto),
  ),
];
