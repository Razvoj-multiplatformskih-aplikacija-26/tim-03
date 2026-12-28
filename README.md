# tim-03
# Centar za brigu o kućnim ljubimcima
Centar za brigu o kućnim ljubimcima - Aplikacija koja pruža usluge za kućne ljubimce: čuvanje (pansion), kupanje i šišanje i veterinarski pregled u centru, kao i šetnju – šetač dolazi na adresu vlasnika, preuzima ljubimca i vraća ga posle šetnje. Vlasnici preko mobilne aplikacije vode profile svojih ljubimaca, zakazuju usluge i prate boravak ljubimca u centru, a osoblje u backoffice aplikaciji upravlja kapacitetima, rasporedom i tokom svake usluge.

## Tim

| Ime i prezime | Broj indeksa | Grupa | GitHub nalog |
|---|---|---|---|
| Matej Lalić | SI 113/24 | 413 | [LalicMatej](https://github.com/LalicMatej) |
| Mladen Đošić | SI 91/24 | 413 | [mldndjsc](https://github.com/mldndjsc) |

## Zahtevi za temu

1.Uloge

Sistem ima četiri uloge: vlasnik (upravlja svojim ljubimcima i nalozima), negovatelj/veterinar (vidi svoj raspored, prima ljubimce, menja stanje naloga i piše dnevnik), šetač (u mobilnoj aplikaciji vidi samo svoje dodeljene šetnje, preuzima i vraća ljubimca na adresi) i menadžer (upravlja uslugama, cenama, smeštajem i osobljem i može da odbije ili otkaže bilo koji nalog). Vlasnik vidi samo svoje podatke, a osoblje vidi sve naloge centra.

2.Stanja

Nalog za uslugu prolazi kroz stanja: na čekanju → potvrđen → u toku (ljubimac primljen u centar ili preuzet od šetača) → spreman za preuzimanje (kod šetnje: vraćen vlasniku) → završen, uz bočna stanja odbijen (osoblje ne prihvata nalog) i otkazan (vlasnik ili centar otkazuje pre prijema).

3.Pravila

Smeštaj ne može biti popunjen preko kapaciteta u istom periodu, jedan negovatelj ili veterinar ne može imati dva termina koja se preklapaju, šetač ne može imati dve šetnje koje se preklapaju, računajući i vreme potrebno da stigne sa jedne adrese na drugu, isti ljubimac ne može imati dva naloga koja se vremenski preklapaju.

4.Rad bez mreže

Vlasnik bez signala može da otkaže nalog i da izmeni profil ljubimca (napomene o ishrani, alergijama, fotografija); izmene se čuvaju lokalno i šalju serveru kada se veza vrati, uz razrešavanje sukoba (npr. otkazivanje odbijeno jer je ljubimac u međuvremenu primljen). Pregled zakazanih naloga i kartona vakcinacije dostupan je i bez mreže. Šetač u parku bez signala označava preuzimanje i vraćanje ljubimca, a ruta se beleži lokalno i šalje kada se veza vrati.

5.Posao za osoblje

Osoblje radi sa dnevnim i nedeljnim rasporedom svih termina po članu osoblja (uključujući raspodelu šetnji šetačima po delovima grada) i sa mapom smeštaja (zauzetost svih boksova po danima, slično rezervaciji hotelskih soba), uz filtriranje, prevlačenje naloga i potvrdu zahteva na čekanju.

6.Javni sadržaj

Bez prijave su dostupni: ponuda usluga sa cenovnikom, radno vreme, slobodni kapaciteti pansiona po veličini ljubimca za izabrani period, profili osoblja i saveti za negu ljubimaca.

## Delovi sistema

| Deo | Korisnici | Tehnologija | Platforme |
|---|---|---|---|
| Mobilna aplikacija | vlasnici ljubimaca, šetači | Flutter | Android, iOS, Windows |
| Backoffice | negovatelji, veterinari, menadžeri | Flutter | Windows, veb |
| Javni veb | svi posetioci | Jaspr | pregledač |
| Server | ostali delovi sistema | Relic, PostgreSQL | Linux, Windows |
| Domenski paket | svi delovi sistema | Dart | sve |

## Pravila

Sva pravila su u `packages/domain/lib/src` i vraćaju uspeh ili grešku kao tip. Tekst poruke bira klijent, na jednom mestu: `packages/texts/lib/src/domain_errors.dart`. Brojevi u porukama dolaze iz konstanti domena, pa izmena konstante menja i poruku. Testovi su u `packages/domain/test`, grupisani po pravilu.

| Pravilo | Šta kaže | Vrednost | U domenu | Gde se proverava |
|---|---|---|---|---|
| R1 | Napomena uz nalog ima najviše 300 znakova. Emoji se broji kao jedan znak, a razmaci na početku i kraju se ne broje. | `OrderNote.maxLength = 300` | `order/order_note.dart` | mobilna, forma „Zakaži uslugu”, dok se kuca |
| R2 | Pansion traje od 1 do 30 noći. | `StayLength.min = 1`, `StayLength.max = 30` | `order/stay_length.dart` | mobilna, forma, broj noći |
| R3 | Termin je u budućnosti, počinje na pun sat ili pola sata i ceo je u radnom vremenu centra. Kod pansiona su predaja i preuzimanje ljubimca u radnom vremenu. | `ServicePeriod.step = 30 min` | `order/service_period.dart` | mobilna, forma, datum i vreme |
| R4 | Vlasnik otkazuje nalog najkasnije 24 sata pre početka. Menadžer može i kasnije, ali pre prijema ljubimca. | `cancellationNotice = 24 h` | `order/order_actions.dart` (`cancelOrder`) | mobilna, detalj naloga, „Otkaži nalog” |
| R5 | Dozvoljeni prelazi: na čekanju → potvrđen, odbijen ili otkazan; potvrđen → u toku ili otkazan; u toku → spreman za preuzimanje; spreman za preuzimanje → završen. Ostali prelazi nisu dozvoljeni. | 7 od 49 prelaza | `order/order_status.dart` (`canTransition`) | svaka akcija u obe aplikacije |
| R6 | Isti ljubimac nema dva aktivna naloga koja se vremenski preklapaju. | — | `availability.dart` (`petIsFree`) | mobilna, slanje forme |
| R7 | U boksu je jedan ljubimac, a boks mora da odgovara veličini ljubimca. Pansion dobija najmanji slobodan boks koji odgovara. | — | `availability.dart` (`assignKennel`) | backoffice, „Potvrdi” |
| R8 | Izvršilac (negovatelj za kupanje i šišanje, veterinar za pregled, šetač za šetnju) nema dva termina koja se preklapaju. Šetaču između dve šetnje treba 30 minuta da stigne na sledeću adresu. | `walkTravelTime = 30 min` | `availability.dart` (`assignStaff`) | backoffice, „Potvrdi” |

R6, R7 i R8 zavise od naloga drugih korisnika, pa su u domenu napisani kao izračunavanja nad listama. U KT1 se računaju nad lažnim podacima u memoriji, a od KT2 konačnu odluku donosi server.

## Rad bez mreže

### Izabrani klijent: mobilna aplikacija, vlasnik

Bez mreže radi **mobilna aplikacija vlasnika**. Vlasnik je često bez signala baš kad mu ustreba nalog: u prevozu dok vozi ljubimca u centar, u čekaonici kod veterinara, na putu dok mu je ljubimac u pansionu. Takav prekid traje od nekoliko minuta do nekoliko sati. Za to vreme vlasnik mora da vidi svoje naloge i njihovo stanje (kada je predaja, da li je nalog potvrđen) i da otkaže termin koji mu više ne odgovara, i to pre roka od 24 sata (R4).

Isti nalog menjaju dva uređaja: vlasnikov telefon (otkazivanje) i backoffice osoblja (potvrda, odbijanje, prijem ljubimca). Zato su pravilo sukoba i odbijanje opisani niže.

Backoffice nismo izabrali. Centar ima stalnu vezu na recepciji, a potvrda naloga svakako čeka server, jer server bira boks (R7) i izvršioca (R8) nad nalozima svih vlasnika. Bez mreže bi u backoffice-u ostalo samo odbijanje, a to nije posao koji staje kad nestane signala.

Bez mreže rade ekrani **Moji nalozi**, **detalj naloga** i **Moji ljubimci**. Oni čitaju samo lokalnu bazu; osvežavanje upisuje odgovor servera u bazu, a ekran promenu dobija kroz tok iz baze. Forma **Zakaži uslugu** namerno radi samo uz mrežu: R6 (ljubimac je zauzet) konačno proverava server nad nalozima koje telefon ne vidi, pa bi telefon obećao termin koji server može da odbije. Bez mreže forma kaže „Nema veze sa serverom.“

### Šta se čuva na uređaju

Lokalna baza je SQLite preko drift-a (`apps/mobile/lib/data/local/local_database.dart`), u folderu podataka aplikacije.

| Tabela | Šta je u njoj | Kada se briše |
|---|---|---|
| `StoredOrders` | svi nalozi prijavljenog vlasnika, svaki kao JSON ugovora (`OrderDto`) | pri odjavi, isteku prijave i prijavi drugog vlasnika |
| `StoredPets` | ljubimci vlasnika, kao `PetDto` | isto |
| `Refreshes` | kada je server poslednji put odgovorio | isto |
| `SignedInUsers` | prijavljeni vlasnik (`UserDto`), da se aplikacija bez mreže otvori prijavljena | isto |
| `Outbox` | red otkazivanja: ključ, vlasnik, nalog, namera i razlog odbijanja | **ne briše se**: otkazivanje koje je vlasnik napravio ne sme tiho da nestane |

Lozinka se ne čuva, a token ostaje u bezbednom skladištu platforme. Bez mreže aplikacija vraća zapamćenog vlasnika samo kad server ne odgovara ili vrati 5xx; kad server kaže da prijave nema, keš se briše.

Ispod naslova „Moji nalozi“ i „Moji ljubimci“ je red sa stanjem veze: „Na mreži“, „Van mreže · poslednja veza HH:MM“, „Greška na serveru · …“ ili „Osvežavanje nije uspelo · …“. Neuspelo osvežavanje ne briše podatke sa ekrana. Aplikacija osvežava pri prijavi, na povlačenje nadole, posle otkazivanja i na svakih 30 sekundi.

### Pravilo ponavljanja

Otkazivanje se prvo upiše u bazu, zajedno sa nalogom u stanju „otkazan“, u jednoj transakciji, i to sa novim ključem (UUID v4). Ključ ide uz svaki pokušaj u zaglavlju `Idempotency-Key`. Red šalje operacije prijavljenog vlasnika, najstariju prvu i jednu po jednu: odmah posle otkazivanja i posle svakog uspešnog osvežavanja (pri pokretanju, posle prijave i na tajmer od 30 sekundi). Dok čeka, nalog ima oznaku „Otkazivanje čeka slanje na server.“

| Odgovor na prvu operaciju u redu | Šta red radi |
|---|---|
| nema veze, istek od 10 s, 5xx, 409 `idempotency-key-in-use` | operacija ostaje prva i šalje se ponovo pri sledećoj prilici |
| 401 `session-expired` (prijava istekla) | red staje dok se **isti** vlasnik ponovo ne prijavi |
| 401 `account-deleted` (nalog obrisan, a odgovor na brisanje izgubljen) | red se briše sa ostalim podacima vlasnika |
| 2xx | operacija izlazi iz reda, a nalog iz odgovora ide u lokalnu bazu |
| 2xx sa `Idempotent-Replayed: true` | operacija izlazi iz reda, a nalog se **ponovo čita** sa servera, jer sačuvan odgovor opisuje stanje iz prve obrade |
| 409 `invalid-transition`, 422 (`cancellation-too-late`), 403, 404 | operacija se više ne šalje; razlog se upisuje u red, nalog se vraća na stanje sa servera, a vlasnik vidi traku dok ne pritisne „U redu“ |
| ostali 4xx koje domen ne poznaje (npr. 400, 422 `idempotency-key-reused`) | isto kao odbijanje, sa kodom `refused` |

Server pamti ključ 24 sata (`apps/server/lib/src/idempotency.dart`). Isti ključ sa istim telom vraća prvi odgovor uz `Idempotent-Replayed: true` i nema novog efekta; isti ključ sa drugim telom daje 422 `idempotency-key-reused`.

Važi **vreme servera**: rok od 24 sata server računa kada otkazivanje stigne. Pomeranjem sata na telefonu vlasnik ne može da zaobiđe rok. Posledica: otkazivanje napravljeno na vreme, a poslato posle roka, server odbija (`cancellation-too-late`), i vlasnik vidi razlog.

Pri odjavi sa neposlatim otkazivanjima aplikacija pita: „Neposlata otkazivanja: N. Ostaju na telefonu i šalju se kada se ponovo prijavite. Ne šalju se u ime drugog vlasnika.“ Bez veze dodaje i da ponovna prijava traži vezu sa serverom.

### Pravilo sukoba i odbijanja

Važi izmena koja **prva stigne na server**, ako je prelaz sa stanja na serveru još dozvoljen (R5). Server proverava nameru nad svojim trenutnim stanjem i upisuje samo ako se stanje u međuvremenu nije promenilo (`WHERE status = @previous` u `center_store.dart`). Dva otkazivanja istog naloga su **ista namera** (`sameIntent` u `order_status.dart`, grana u `change_status.dart`): drugo dobija uspeh sa stanjem koje je zapisalo prvo.

| Na serveru je prvo stiglo | Vlasnikovo otkazivanje iz reda |
|---|---|
| potvrda osoblja | **prolazi** (potvrđen → otkazan), ako je rok od 24 h još ispunjen po vremenu servera |
| odbijanje menadžera | **odbijeno**: 409 `invalid-transition`; traka „… Nalog je u međuvremenu odbijen. Prikazano je stanje sa servera.“ |
| prijem ljubimca (u toku) | **odbijeno**: 409 `invalid-transition`; traka „… Usluga je u međuvremenu počela. …“ |
| otkazivanje (menadžer ili drugi telefon) | **ista namera**: uspeh, sa stanjem koje je zapisalo prvo |
| ništa (nalog i dalje na čekanju) | prolazi ako je rok ispunjen; inače 422 `cancellation-too-late` |

Traka odbijanja stoji na vrhu „Moji nalozi“, kaže koja usluga i koji dan („Server nije prihvatio otkazivanje (Pansion, 26. 11.).“) i zašto. Ostaje i posle gašenja aplikacije, dok vlasnik ne pritisne „U redu“. Vlasnik ne vidi ime člana osoblja (pravilo iz KT1), pa traka kaže šta se desilo, ali ne i ko.

Pravilo je zapisano u `packages/use_cases/lib/src/change_status.dart`, `apps/server/lib/src/center_store.dart` i u serverskom testu `apps/server/test/server_test.dart`.

### Kako se proverava

Pre provere podignite bazu od nule, da nalozi iz početnih podataka budu u budućnosti: `docker compose down -v`, pa `docker compose up -d`. Mrežu prekidate sa `docker compose stop server` (ili avionskim režimom na emulatoru), a vraćate sa `docker compose start server`.

1. **Prekid veze.** Prijavite se kao `vlasnik1`; red ispod naslova kaže „Na mreži“. Zaustavite server: najkasnije za 30 sekundi red kaže „Van mreže · poslednja veza HH:MM“, a lista i detalj naloga ostaju.
2. **Pokretanje bez mreže.** Ugasite aplikaciju i pokrenite je dok server ne radi: vlasnik je prijavljen, a nalozi i ljubimci su tu.
3. **Otkazivanje bez mreže.** Bez servera otkažite nalog na čekanju: nalog je otkazan, uz oznaku „Otkazivanje čeka slanje na server.“ Ugasite aplikaciju, pokrenite server, pa aplikaciju: oznaka nestaje, a u bazi je jedno otkazivanje (`docker compose exec db psql -U sapa -d sapa`).
4. **Isti zahtev dvaput.** Pošaljite isto otkazivanje dvaput sa istim `Idempotency-Key` (primer u „Pozivi mimo aplikacije“): drugi odgovor je isti, uz `Idempotent-Replayed: true`, i nema drugog otkazivanja.
5. **Sukob.** Bez servera vlasnik otkaže nalog na čekanju. Pokrenite server; pre nego što telefon pošalje red, menadžer u backoffice-u odbije isti nalog. Kada telefon pošalje: na oba je „Odbijen“, a telefon ima traku sa razlogom dok se ne pritisne „U redu“.
6. **Prekid usred slanja.** Uključite avionski režim dok red šalje: operacija ostaje prva i šalje se ponovo, sa istim ključem.
7. **Odjava i drugi vlasnik.** Sa neposlatim otkazivanjem se odjavite: dijalog kaže koliko ih ima. Prijavite se kao `vlasnik2`: nema Jeleninih naloga, ljubimaca ni njenog reda. Ponovo se prijavite kao `vlasnik1`: otkazivanje odlazi.
8. **Zakaži uslugu bez mreže.** Forma kaže „Nema veze sa serverom.“ i ne ostaje u učitavanju.

## Kalendar

Mogućnost uređaja je **termin u kalendaru telefona**. U detalju aktivnog naloga koji se još nije završio je dugme „Dodaj u kalendar“. Ono otvara aplikaciju za kalendar sa popunjenim događajem: naslov (npr. „Pansion · Mica“), opis, početak i kraj. Vlasnik događaj čuva u kalendaru; aplikaciji za to ne treba nikakva dozvola.

| Deo | Gde je |
|---|---|
| plugin, član workspace-a | `plugins/calendar_event` |
| veza Dart – Kotlin (Pigeon) | `plugins/calendar_event/pigeons/calendar_api.dart`, generisani `calendar_api.g.dart` i `CalendarApi.g.kt` |
| nativni kod (Kotlin) | `CalendarEventPlugin.kt`: `Intent(ACTION_INSERT, CalendarContract.Events.CONTENT_URI)` |
| port u zajedničkom paketu | `packages/use_cases/lib/src/ports/order_calendar.dart`, use case `add_order_to_calendar.dart` |
| adapter, jedini fajl koji uvozi plugin | `apps/mobile/lib/data/calendar_order_events.dart` |

Šta korisnik vidi:

| Platforma | Šta se desi |
|---|---|
| Android sa aplikacijom za kalendar | otvara se novi događaj u kalendaru, bez poruke |
| Android bez aplikacije za kalendar | „Kalendar nije dostupan na ovom uređaju.“ |
| Windows (i ostale platforme bez nativnog koda) | „Kalendar nije dostupan na ovom uređaju.“: plugin tamo ima samo rezervnu Dart klasu `UnknownCalendar` |
| greška pri pozivu | „Termin nije dodat. Pokušajte ponovo.“ |

Emulator bez Google naloga prvo otvara prijavu u Kalendar. Da li na emulatoru postoji aplikacija koja prima događaj, proverava se sa `adb shell cmd package query-activities -a android.intent.action.INSERT -t vnd.android.cursor.dir/event`.

## Pokretanje

Potrebni su Docker Desktop (na Windows-u sa WSL 2) i Flutter 3.47.6. Za backoffice na Windows-u treba Visual Studio 2022 sa „Desktop development with C++“ i C++ ATL (zbog `flutter_secure_storage`), a za mobilnu Android emulator.

### Baza i server

Iz korena repozitorijuma, posle čistog kloniranja:

```sh
dart tool/create_env.dart
docker compose up -d --build
```

Skripta pravi `.env` od `.env.example` i upisuje nasumičnu lozinku baze i ključ za tokene. Ako `.env` već postoji, menja samo stari, objavljeni ključ za tokene, sa kojim server odbija da se pokrene. Baza pamti lozinku sa kojom je napravljena: ako obrišete `.env`, a baza ostane, pokrenite `docker compose down -v`.

`compose.yaml` podiže tri servisa:

| Servis | Šta radi | Adresa |
| --- | --- | --- |
| `db` | PostgreSQL 17 | `localhost:5435` |
| `migrate` | dbmate primeni migracije iz `apps/server/migrations`, pa izlazi | — |
| `server` | server u Dartu na Relic-u, slika iz `apps/server/Dockerfile` | http://localhost:8080 |

Kada je baza prazna, server upisuje početne podatke: korisnike sa heširanim lozinkama (Argon2id), ljubimce, boksove, radno vreme i naloge u svih sedam stanja.

Provera: `docker compose ps -a` (servis `migrate` je `Exited (0)`) i `curl localhost:8080/health` (odgovor `ok`; u PowerShell-u `curl.exe`).

| Komanda | Šta radi |
| --- | --- |
| `docker compose logs server` | ispis servera; `logs migrate` za migracije |
| `docker compose up -d --build server` | nova slika servera posle izmene u `apps/server` ili u paketima |
| `docker compose stop server` / `start server` | zaustavlja i vraća server (provera „server ne radi“ u aplikacijama) |
| `docker compose down` | gasi sistem, podaci ostaju |
| `docker compose down -v` | gasi sistem i briše bazu; sledeći `up -d` kreće od nule |

Lozinka baze, `DEMO_PASSWORD`, `JWT_SECRET`, trajanje prijave (`SESSION_TTL_MINUTES`, 480) i portovi su u `.env`, koji nije u git-u. Za proveru isteka prijave postavite `SESSION_TTL_MINUTES=1`, pa `docker compose up -d server`; posle vratite 480. SQL iz terminala: `docker compose exec db psql -U sapa -d sapa`.

### Aplikacije

Aplikacije rade nad serverom i nalaze ga bez izmene koda: Android emulator na `10.0.2.2:8080`, desktop i pregledač na `localhost:8080`. Telefon na istoj mreži se pokreće uz `--dart-define=SERVER_URL=http://<IP računara>:8080`. Pregledač sme da zove server samo sa adrese iz `CORS_ORIGINS` u `.env`; `.env.example` dozvoljava backoffice na `http://localhost:8081`.

Svaka aplikacija u svom terminalu, iz korena repozitorijuma:

```sh
cd apps/mobile
flutter run
```

```sh
cd apps/backoffice
flutter run -d windows    # ili -d chrome --web-port 8081
```

Mobilna se pokreće i na Windows-u, gde kalendar nije dostupan (platforma bez nativnog koda):

```sh
cd apps/mobile
flutter run -d windows
```

Lokalna baza mobilne (drift) i plugin za kalendar (`plugins/calendar_event`) ne traže ništa posebno: `sqlite3` se ugrađuje pri gradnji, a plugin je član workspace-a i dolazi uz `flutter pub get`. Generisani fajlovi (`local_database.g.dart`, Pigeon) su u git-u; posle izmene tabela: `dart run build_runner build` u `apps/mobile`.

### Testovi

| Deo | Komanda | Napomena |
|---|---|---|
| zajednički paketi | `dart test -p vm,chrome` u `packages/domain`, `packages/use_cases`, `packages/api_contract`, `packages/api_mapping`, `packages/api_client`, `packages/blocs`, `packages/texts` | VM i Chrome |
| zajednički prikaz | `flutter test` u `packages/ui` | zajednički widgeti |
| mobilna | `flutter test` u `apps/mobile` | lažni podaci, bez servera |
| server | `docker compose up -d db`, pa `dart test` u `apps/server` | traži pokrenutu bazu; test pravi svoju bazu `sapa_test` i migracije pokreće kroz `docker compose run migrate` |

Serverski test proverava ključ, sukob i istu nameru: isti ključ dvaput, isti ključ sa drugim telom, otkazivanje posle odbijanja, otkazivanje posle potvrde i dva otkazivanja istog naloga.

Prijava ostaje posle ponovnog pokretanja: token je u bezbednom skladištu platforme (Keystore, Keychain, Credential Manager), a u pregledaču u HttpOnly kolačiću. Lozinka se na uređaju ne čuva.

### Demo nalozi

Lozinka za sve naloge je vrednost `DEMO_PASSWORD` iz `.env` (podrazumevano `sapa-demo`).

| Nalog | Ime | Uloga | Aplikacija |
| --- | --- | --- | --- |
| `vlasnik1` | Jelena Marković | vlasnik | mobilna |
| `vlasnik2` | Petar Nikolić | vlasnik | mobilna |
| `negovatelj1` | Marija Ilić | negovatelj | backoffice |
| `veterinar1` | dr Stefan Kovač | veterinar | backoffice |
| `setac1` | Nikola Jović | šetač | backoffice |
| `menadzer1` | Ivana Simić | menadžer | backoffice |

Vlasnik se ne može prijaviti u backoffice, a osoblje u mobilnu aplikaciju; aplikacija tada kaže zašto.

### Pozivi mimo aplikacije

Server isto pravilo proverava i kada poziv ne dolazi iz aplikacije. Primeri su za Git Bash (PowerShell drugačije prosleđuje navodnike u JSON-u), a token se uzima iz polja `token` odgovora na prijavu:

```sh
curl -X POST localhost:8080/api/v1/sessions -H "Content-Type: application/json" -d "{\"username\":\"vlasnik1\",\"password\":\"sapa-demo\"}"
curl localhost:8080/api/v1/board                                                      # 401 sign-in-required
curl -X POST localhost:8080/api/v1/orders/<id>/confirmation -H "Authorization: Bearer <token>"   # vlasnik: 403 not-allowed
```

Isto otkazivanje dvaput, sa istim ključem (`-i` prikazuje zaglavlja odgovora). Drugi odgovor je isti kao prvi, uz `Idempotent-Replayed: true`, a u bazi je jedno otkazivanje. Isti ključ sa drugim razlogom daje 422 `idempotency-key-reused`:

```sh
curl -i -X POST localhost:8080/api/v1/orders/<id>/cancellation -H "Authorization: Bearer <token>" -H "Idempotency-Key: 6f1c2a3e-1b2c-4d5e-8f90-123456789abc" -H "Content-Type: application/json" -d "{\"reason\":\"Promena plana.\"}"
```
