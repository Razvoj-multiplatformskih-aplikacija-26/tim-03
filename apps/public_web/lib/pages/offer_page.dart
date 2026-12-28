import 'package:domain/domain.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:texts/texts.dart';

String offerPath(Offer offer) => '/usluge/${offer.slug}';

class OfferPage extends StatelessComponent {
  const OfferPage({required this.offer, super.key});

  final Offer offer;

  @override
  Component build(BuildContext context) => .fragment([
    Document.head(meta: {'description': '${offer.description} Cena: ${offerPriceLabel(offer)}'}),
    h1([.text(offer.name)]),
    p([.text(offer.description)]),
    dl(classes: 'facts', [
      dt([.text('Cena')]),
      dd([.text(offerPriceLabel(offer))]),
      if (offer.service.visitLength case final length?) ...[
        dt([.text('Trajanje')]),
        dd([.text(durationLabel(length))]),
      ] else ...[
        dt([.text('Boravak')]),
        dd([.text(stayLengthLabel)]),
      ],
      dt([.text('Otkazivanje')]),
      dd([.text(cancellationNoticeLabel)]),
    ]),
    p([.text('Uslugu zakazujete u aplikaciji Šapa.')]),
    if (offer.service == ServiceType.boarding)
      p([
        a(href: '/pansion', [.text('Slobodni boksovi u pansionu')]),
      ]),
    p([
      a(href: '/usluge', [.text('Sve usluge i cene')]),
    ]),
  ]);

  @css
  static List<StyleRule> get styles => [
    css('.facts', [
      css('dt').styles(raw: {'font': 'var(--font-strong)'}),
      css('dd').styles(
        margin: .only(bottom: const Unit.variable('--space-md')),
        color: const Color.variable('--color-on-surface-variant'),
      ),
    ]),
  ];
}
