import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../data/contact.dart';

/// The steps name the buttons of `AccountScreen` in the mobile app.
class AccountDeletionPage extends StatelessComponent {
  const AccountDeletionPage({super.key});

  static final _request = Uri(
    scheme: 'mailto',
    path: privacyEmail,
    query: 'subject=${Uri.encodeComponent('Zahtev za brisanje naloga')}',
  );

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(
      meta: {
        'description': 'Kako da obrišete nalog u aplikaciji Šapa, kako da brisanje zatražite bez aplikacije i šta se tada uklanja.',
      },
    ),
    h1([.text('Brisanje naloga')]),
    section([
      h2([.text('U aplikaciji')]),
      ol([
        li([.text('Otvorite aplikaciju Šapa i prijavite se. Potrebna je veza sa internetom.')]),
        li([.text('Na vrhu ekrana „Moji nalozi“ ili „Ljubimci“ otvorite „Korisnički nalog“.')]),
        li([.text('Unesite lozinku i izaberite „Obriši nalog“.')]),
        li([.text('Potvrdite sa „Obriši zauvek“.')]),
      ]),
      p([.text('Nalog se briše odmah i ne može da se vrati.')]),
      p([.text('Dok je ljubimac u centru, nalog ne može da se obriše. Obrišite ga posle preuzimanja.')]),
    ]),
    section([
      h2([.text('Bez aplikacije')]),
      p([
        .text('Pišite na '),
        a(href: '$_request', [.text(privacyEmail)]),
        .text(' i navedite ime i prezime, korisničko ime i imena ljubimaca. Lozinku nemojte da šaljete.'),
      ]),
      p([
        .text(
          'Pre brisanja proveravamo da je nalog Vaš, pa možemo da pitamo za neku raniju uslugu. Odgovaramo najkasnije '
          'za 30 dana.',
        ),
      ]),
    ]),
    section([
      h2([.text('Šta se briše')]),
      ul([
        li([.text('Vaše ime i prezime, korisničko ime i lozinka')]),
        li([.text('imena ljubimaca')]),
        li([.text('napomene i razlozi uz naloge za usluge')]),
        li([.text('podaci u aplikaciji na telefonu na kom ste obrisali nalog')]),
      ]),
      p([.text('Zakazane usluge koje nisu počele se otkazuju.')]),
    ]),
    section([
      h2([.text('Šta ostaje')]),
      ul([
        li([.text('usluge i termini, bez Vašeg imena, sa vrstom i veličinom ljubimca')]),
        li([.text('termini koje ste dodali u kalendar telefona, dok ih sami ne obrišete')]),
      ]),
      p([
        .text('Svaki podatak, svrhu i rok čuvanja navodi '),
        a(href: '/privatnost', [.text('politika privatnosti')]),
        .text('.'),
      ]),
    ]),
  ]);
}
