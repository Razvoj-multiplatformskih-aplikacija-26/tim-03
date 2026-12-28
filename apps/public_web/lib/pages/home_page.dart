import 'package:domain/domain.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/opening_hours_table.dart';

class HomePage extends StatelessComponent {
  const HomePage({required this.openingHours, super.key});

  final OpeningHours openingHours;

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(
      meta: {
        'description':
            'Šapa je centar za brigu o kućnim ljubimcima: pansion, kupanje i šišanje, veterinarski pregled i šetnja. '
            'Cene, radno vreme i slobodni boksovi.',
      },
    ),
    h1([.text('Šapa, centar za brigu o kućnim ljubimcima')]),
    p([
      .text(
        'Čuvamo, kupamo, šišamo i pregledamo Vašeg ljubimca u centru, a u šetnju ga vodi naš šetač, koji po njega '
        'dolazi na Vašu adresu. Uslugu zakazujete u aplikaciji Šapa.',
      ),
    ]),
    ul([
      li([
        a(href: '/usluge', [.text('Usluge i cene')]),
      ]),
      li([
        a(href: '/pansion', [.text('Slobodni boksovi u pansionu')]),
      ]),
    ]),
    section([
      h2([.text('Radno vreme')]),
      OpeningHoursTable(openingHours: openingHours),
    ]),
  ]);
}
