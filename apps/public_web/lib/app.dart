import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_router/jaspr_router.dart';

import 'components/site_header.dart';
import 'data/center.dart';
import 'pages/account_deletion_page.dart';
import 'pages/boarding_page.dart';
import 'pages/home_page.dart';
import 'pages/not_found_page.dart';
import 'pages/offer_page.dart';
import 'pages/offers_page.dart';
import 'pages/privacy_page.dart';

/// Every route becomes one HTML file in the build; an offer added later gets its page with the next build.
class App extends StatelessComponent {
  const App({required this.center, super.key});

  final Center center;

  @override
  Component build(BuildContext context) => .fragment([
    const SiteHeader(),
    main_(
      id: mainContentId,
      attributes: {'tabindex': '-1'},
      [
        Router(
          routes: [
            Route(
              path: '/',
              title: 'Šapa, centar za brigu o kućnim ljubimcima',
              builder: (context, state) => HomePage(openingHours: center.openingHours),
            ),
            Route(
              path: '/usluge',
              title: 'Usluge i cene · Šapa',
              builder: (context, state) => OffersPage(offers: center.offers),
            ),
            for (final offer in center.offers)
              Route(
                path: offerPath(offer),
                title: '${offer.name} · Šapa',
                builder: (context, state) => OfferPage(offer: offer),
              ),
            Route(
              path: '/pansion',
              title: 'Pansion i slobodni boksovi · Šapa',
              builder: (context, state) =>
                  BoardingPage(openingHours: center.openingHours, offers: center.offers, serverAddress: serverAddress),
            ),
            Route(
              path: '/privatnost',
              title: 'Politika privatnosti · Šapa',
              builder: (context, state) => const PrivacyPage(),
            ),
            Route(
              path: '/brisanje-naloga',
              title: 'Brisanje naloga · Šapa',
              builder: (context, state) => const AccountDeletionPage(),
            ),
            Route(
              path: '/404',
              title: 'Stranica nije pronađena · Šapa',
              builder: (context, state) => const NotFoundPage(),
            ),
          ],
        ),
      ],
    ),
    footer(classes: 'site-footer', [
      nav(
        attributes: {'aria-label': 'Privatnost'},
        [
          a(href: '/privatnost', [.text('Politika privatnosti')]),
          a(href: '/brisanje-naloga', [.text('Brisanje naloga')]),
        ],
      ),
      p([.text('Šapa, centar za brigu o kućnim ljubimcima')]),
    ]),
  ]);

  @css
  static List<StyleRule> get styles => [
    css('main:focus').styles(raw: {'outline': 'none'}),
    css('.site-footer').styles(
      padding: .all(const Unit.variable('--space-lg')),
      margin: .only(top: const Unit.variable('--space-xxl')),
      textAlign: .center,
      color: const Color.variable('--color-on-surface-variant'),
      raw: {'font': 'var(--font-small)'},
    ),
    css('.site-footer a').styles(
      display: .inlineFlex,
      minHeight: 3.rem,
      padding: .symmetric(horizontal: const Unit.variable('--space-sm')),
      alignItems: .center,
    ),
  ];
}
