import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../data/contact.dart';

typedef _Field = ({String name, String purpose, String kept, String afterDeletion});

const _untilDeletion = 'Dok ne obrišete nalog.';
const _erased = 'Briše se.';

/// Every personal field the server keeps. The comments name the columns, so a new column is easy to compare with
/// this page.
const _ownerFields = <_Field>[
  // users.name
  (
    name: 'Ime i prezime',
    purpose: 'Osoblje po njemu zna čiji je ljubimac i ko je poslao nalog za uslugu.',
    kept: _untilDeletion,
    afterDeletion: _erased,
  ),
  // users.login, users.password_hash
  (
    name: 'Korisničko ime i lozinka',
    purpose: 'Služe za prijavu. Lozinku čuvamo samo kao heš, iz kog ne može da se pročita.',
    kept: _untilDeletion,
    afterDeletion: 'Brišu se, pa prijava više nije moguća.',
  ),
  // users.id, users.role, users.deleted_at
  (
    name: 'Interna oznaka i uloga naloga',
    purpose: 'Oznaka povezuje nalog sa ljubimcima i uslugama, a uloga određuje šta nalog sme da vidi.',
    kept: 'Trajno.',
    afterDeletion: 'Ostaju bez Vašeg imena, uz vreme brisanja.',
  ),
  // pets.name
  (
    name: 'Ime ljubimca',
    purpose: 'Osoblje po njemu prepoznaje ljubimca.',
    kept: _untilDeletion,
    afterDeletion: _erased,
  ),
  // pets.id, pets.owner_id, pets.species, pets.size
  (
    name: 'Vrsta i veličina ljubimca',
    purpose: 'Od njih zavisi koji boks odgovara ljubimcu.',
    kept: 'Trajno.',
    afterDeletion: 'Ostaju u evidenciji centra, bez imena ljubimca i vlasnika.',
  ),
  // orders.note
  (
    name: 'Napomena uz nalog za uslugu',
    purpose: 'Njom osoblju javljate na šta da obrati pažnju.',
    kept: _untilDeletion,
    afterDeletion: _erased,
  ),
  // orders.status_reason
  (
    name: 'Razlog odbijanja ili otkazivanja',
    purpose: 'Objašnjava zašto usluga nije obavljena.',
    kept: _untilDeletion,
    afterDeletion: 'Briše se. Uz usluge koje brisanje otkaže piše samo da je vlasnik obrisao nalog.',
  ),
  // orders: service, starts_at, ends_at, busy_until, kennel_id, assignee_id, status, status_by, status_at, created_at
  (
    name: 'Usluge i termini',
    purpose:
        'Vrsta usluge, termin, boks, izvršilac, stanje, vreme slanja, i ko je i kada poslednji promenio stanje. '
        'Po njima centar radi i izbegava dva naloga u isto vreme.',
    kept: 'Trajno.',
    afterDeletion: 'Ostaju u evidenciji centra bez Vašeg imena. Usluge koje nisu počele se otkazuju.',
  ),
  // idempotency_keys
  (
    name: 'Kopija odgovora na poslat zahtev',
    purpose:
        'Kada se veza prekine, aplikacija ponovi zahtev, a po kopiji server zna da ga ne izvrši dvaput. Kopija može '
        'da sadrži podatke o usluzi, zajedno sa napomenom.',
    kept: '24 sata. Istekle kopije se uklanjaju jednom na sat.',
    afterDeletion: _erased,
  ),
];

class PrivacyPage extends StatelessComponent {
  const PrivacyPage({super.key});

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(
      meta: {
        'description':
            'Koje lične podatke čuva centar Šapa, zašto i koliko dugo, i šta se uklanja kada obrišete nalog.',
      },
    ),
    h1([.text('Politika privatnosti')]),
    p([
      .text(
        'Ovde piše koje lične podatke čuva Šapa, čemu služi svaki od njih, koliko ga čuvamo i šta se sa njim desi '
        'kada obrišete nalog. Podatke koriste samo osoblje centra i Vi, i ne služe za reklame.',
      ),
    ]),
    section([
      h2([.text('Podaci vlasnika na serveru')]),
      for (final field in _ownerFields) ...[
        h3([.text(field.name)]),
        dl([
          dt([.text('Čemu služi')]),
          dd([.text(field.purpose)]),
          dt([.text('Koliko se čuva')]),
          dd([.text(field.kept)]),
          dt([.text('Kada obrišete nalog')]),
          dd([.text(field.afterDeletion)]),
        ]),
      ],
      p([.text('Adresu, broj telefona i podatke o plaćanju ne tražimo i ne čuvamo.')]),
    ]),
    section([
      h2([.text('Podaci na Vašem telefonu')]),
      ul([
        li([
          .text(
            'Aplikacija čuva kopiju Vašeg imena, ljubimaca i naloga za usluge, da biste ih videli i bez interneta. '
            'Kopija se briše kada se odjavite, kada prijava istekne i kada obrišete nalog.',
          ),
        ]),
        li([
          .text(
            'Otkazivanje koje još nije poslato čeka na telefonu i posle odjave, da bi se poslalo posle sledeće '
            'prijave. Brisanje naloga u aplikaciji uklanja i njega.',
          ),
        ]),
        li([.text('Prijava važi najviše 8 sati. Njena potvrda je u zaštićenom skladištu telefona.')]),
        li([
          .text(
            'Termin koji dodate u kalendar nosi ime ljubimca i napomenu. Ostaje u kalendaru dok ga sami ne obrišete.',
          ),
        ]),
        li([
          .text(
            'Ako telefon pravi rezervne kopije aplikacija, one mogu da sadrže i ove podatke. Njima upravljate u '
            'podešavanjima telefona.',
          ),
        ]),
      ]),
    ]),
    section([
      h2([.text('Podaci osoblja')]),
      p([
        .text(
          'Za zaposlene čuvamo ime i prezime, ulogu, korisničko ime i heš lozinke, kao i koje su usluge obavili i '
          'kojim su nalozima promenili stanje. Podaci služe za prijavu i raspored, i čuvaju se dok nalog zaposlenog '
          'postoji. Zaposleni ne može sam da obriše nalog, već to traži e-poštom.',
        ),
      ]),
    ]),
    section([
      h2([.text('Ovaj sajt')]),
      p([.text('Sajt ne koristi kolačiće, ne prati posetioce i ne beleži njihove IP adrese.')]),
    ]),
    section([
      h2([.text('Pitanja i brisanje')]),
      p([
        .text('Za pitanja o svojim podacima pišite na '),
        a(href: 'mailto:$privacyEmail', [.text(privacyEmail)]),
        .text('. Vašu adresu i poruku koristimo samo da odgovorimo na zahtev.'),
      ]),
      p([
        a(href: '/brisanje-naloga', [.text('Kako da obrišete nalog')]),
      ]),
    ]),
  ]);

  @css
  static List<StyleRule> get styles => [
    css('dt').styles(raw: {'font': 'var(--font-strong)'}),
    css('dd').styles(margin: .only(bottom: const Unit.variable('--space-sm'))),
  ];
}
