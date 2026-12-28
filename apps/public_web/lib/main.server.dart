import 'package:design_tokens/design_tokens.dart';
import 'package:domain/domain.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';

import 'app.dart';
import 'data/center.dart';
import 'main.server.options.dart';
import 'styles/brand.dart';

/// Runs during `jaspr build`, which asks for every route once and saves the HTML.
Future<void> main() async {
  initializeDomainTimeZones();
  final center = await loadCenter();
  Jaspr.initializeApp(options: defaultServerOptions);
  runApp(
    Document(
      lang: 'sr-Latn',
      title: 'Šapa',
      meta: {'theme-color': cssColor(ColorTokens.light.primary)},
      head: [
        link(rel: 'icon', href: '/favicon.svg', type: 'image/svg+xml'),
        link(rel: 'stylesheet', href: '/fonts/fonts.css'),
      ],
      styles: brandStyles,
      body: App(center: center),
    ),
  );
}
