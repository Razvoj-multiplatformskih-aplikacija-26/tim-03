import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// nginx sends this page with status 404 for every address the build did not make.
class NotFoundPage extends StatelessComponent {
  const NotFoundPage({super.key});

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(meta: {'description': 'Na ovoj adresi nema stranice centra Šapa.', 'robots': 'noindex'}),
    h1([.text('Stranica nije pronađena')]),
    p([.text('Na ovoj adresi nema stranice. Usluga je možda uklonjena iz ponude.')]),
    p([
      a(href: '/usluge', [.text('Sve usluge i cene')]),
    ]),
  ]);
}
