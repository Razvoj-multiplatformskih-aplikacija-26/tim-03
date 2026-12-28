import 'dart:convert';

import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:texts/texts.dart';

import '../components/boarding_picker.dart';
import 'offer_page.dart';

class BoardingPage extends StatelessComponent {
  const BoardingPage({required this.openingHours, required this.offers, required this.serverAddress, super.key});

  final OpeningHours openingHours;
  final List<Offer> offers;
  final String serverAddress;

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(
      meta: {'description': 'Pansion centra Šapa: cene po noći, pravila boravka i trenutno slobodni boksovi po danu.'},
    ),
    h1([.text('Pansion za kućne ljubimce')]),
    section([
      h2([.text('Cene')]),
      ul([
        for (final offer in offersByService(offers)[ServiceType.boarding] ?? const <Offer>[])
          li([
            a(href: offerPath(offer), [.text(offer.name)]),
            .text(': ${offerPriceLabel(offer)}'),
          ]),
      ]),
    ]),
    section([
      h2([.text('Pravila boravka')]),
      ul([
        li([.text(stayLengthLabel)]),
        li([.text('Ljubimca dovodite i preuzimate u radno vreme centra.')]),
        li([.text('Ljubimac je sam u boksu, koji odgovara njegovoj veličini ili je veći.')]),
        li([.text(cancellationNoticeLabel)]),
      ]),
    ]),
    section([
      h2([.text('Slobodni boksovi')]),
      BoardingPicker(serverAddress: serverAddress, openingHoursJson: jsonEncode(openingHours.toDto().toJson())),
      p([
        .text(
          'Broj važi u trenutku provere i ne rezerviše mesto. Boks dodeljuje osoblje kada potvrdi nalog koji '
          'pošaljete iz aplikacije Šapa.',
        ),
      ]),
    ]),
  ]);
}
