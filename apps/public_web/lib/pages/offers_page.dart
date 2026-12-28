import 'package:domain/domain.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:texts/texts.dart';

import 'offer_page.dart';

class OffersPage extends StatelessComponent {
  const OffersPage({required this.offers, super.key});

  final List<Offer> offers;

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(
      meta: {
        'description':
            'Sve usluge centra Šapa sa cenama: pansion, kupanje i šišanje, veterinarski pregled i šetnja kućnih '
            'ljubimaca.',
      },
    ),
    h1([.text('Usluge i cene')]),
    for (final MapEntry(key: service, value: ofService) in offersByService(offers).entries)
      section([
        h2([.text(service.label)]),
        ul(classes: 'offers', [
          for (final offer in ofService)
            li([
              div([
                h3([
                  a(href: offerPath(offer), [.text(offer.name)]),
                ]),
                p([.text(offer.description)]),
              ]),
              span(classes: 'price', [.text(offerPriceLabel(offer))]),
            ]),
        ]),
      ]),
  ]);

  @css
  static List<StyleRule> get styles => [
    css('.offers', [
      css('&').styles(padding: .zero, raw: {'list-style': 'none'}),
      css('li').styles(
        display: .flex,
        padding: .symmetric(vertical: const Unit.variable('--space-md')),
        flexWrap: .wrap,
        justifyContent: .spaceBetween,
        gap: Gap.all(const Unit.variable('--space-md')),
        raw: {'border-bottom': '1px solid var(--color-outline-variant)'},
      ),
      css('li > div').styles(raw: {'flex': '1 1 18rem'}),
      css(':is(h3, p)').styles(margin: .zero),
      css('p').styles(
        margin: .only(top: const Unit.variable('--space-sm')),
        color: const Color.variable('--color-on-surface-variant'),
      ),
      css('.price').styles(whiteSpace: .noWrap, raw: {'font': 'var(--font-strong)'}),
    ]),
  ];
}
