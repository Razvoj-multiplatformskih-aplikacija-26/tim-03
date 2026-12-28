import 'package:domain/domain.dart';
import 'package:postgres/postgres.dart';

import 'center_store.dart';
import 'passwords.dart';

const _caretaker = User(id: UserId('u-caretaker'), name: 'Marija Ilić', role: Role.caretaker);
const _caretaker2 = User(id: UserId('u-caretaker-2'), name: 'Jovana Lukić', role: Role.caretaker);
const _vet = User(id: UserId('u-vet'), name: 'dr Stefan Kovač', role: Role.veterinarian);
const _walker = User(id: UserId('u-walker'), name: 'Nikola Jović', role: Role.walker);
const _manager = User(id: UserId('u-manager'), name: 'Ivana Simić', role: Role.manager);

const _jelena = User(id: UserId('u-jelena'), name: 'Jelena Marković', role: Role.owner);
const _petar = User(id: UserId('u-petar'), name: 'Petar Nikolić', role: Role.owner);
const _milos = User(id: UserId('u-milos'), name: 'Miloš Stojanović', role: Role.owner);
const _sara = User(id: UserId('u-sara'), name: 'Sara Đorđević', role: Role.owner);
const _ivan = User(id: UserId('u-ivan'), name: 'Ivan Pavlović', role: Role.owner);

const _users = [_caretaker, _caretaker2, _vet, _walker, _manager, _jelena, _petar, _milos, _sara, _ivan];

/// The owner for checking account deletion: no pet of theirs is in the center, so the server accepts it.
const checkAccountLogin = 'vlasnik3';

/// One demo account for every role and two for the mobile app's owner; [checkAccountLogin] is the third. All share
/// DEMO_PASSWORD from .env.
const _logins = {
  'u-jelena': 'vlasnik1',
  'u-petar': 'vlasnik2',
  'u-caretaker': 'negovatelj1',
  'u-vet': 'veterinar1',
  'u-walker': 'setac1',
  'u-manager': 'menadzer1',
};

const _kennels = [
  Kennel(id: KennelId('k-a1'), label: 'A1', size: PetSize.small),
  Kennel(id: KennelId('k-a2'), label: 'A2', size: PetSize.small),
  Kennel(id: KennelId('k-b1'), label: 'B1', size: PetSize.medium),
  Kennel(id: KennelId('k-b2'), label: 'B2', size: PetSize.medium),
  Kennel(id: KennelId('k-c1'), label: 'C1', size: PetSize.large),
  Kennel(id: KennelId('k-c2'), label: 'C2', size: PetSize.large),
];

const _reks = Pet(
  id: PetId('p-reks'),
  ownerId: UserId('u-jelena'),
  name: 'Reks',
  species: Species.dog,
  size: PetSize.large,
);
const _mica = Pet(
  id: PetId('p-mica'),
  ownerId: UserId('u-jelena'),
  name: 'Mica',
  species: Species.cat,
  size: PetSize.small,
);
const _bobi = Pet(
  id: PetId('p-bobi'),
  ownerId: UserId('u-jelena'),
  name: 'Bobi',
  species: Species.dog,
  size: PetSize.medium,
);
const _luna = Pet(
  id: PetId('p-luna'),
  ownerId: UserId('u-petar'),
  name: 'Luna',
  species: Species.dog,
  size: PetSize.medium,
);
const _dzeki = Pet(
  id: PetId('p-dzeki'),
  ownerId: UserId('u-milos'),
  name: 'Džeki',
  species: Species.dog,
  size: PetSize.large,
);
const _kiki = Pet(
  id: PetId('p-kiki'),
  ownerId: UserId('u-sara'),
  name: 'Kiki',
  species: Species.cat,
  size: PetSize.small,
);
const _floki = Pet(
  id: PetId('p-floki'),
  ownerId: UserId('u-sara'),
  name: 'Floki',
  species: Species.dog,
  size: PetSize.small,
);
const _max = Pet(id: PetId('p-max'), ownerId: UserId('u-ivan'), name: 'Max', species: Species.dog, size: PetSize.large);

const _pets = [_reks, _mica, _bobi, _luna, _dzeki, _kiki, _floki, _max];

const _offers = [
  Offer(
    slug: 'pansion-mali',
    service: ServiceType.boarding,
    name: 'Pansion za malog ljubimca',
    description: 'Smeštaj u zasebnom boksu za mačke i male pse. Hranu donosi vlasnik, a voda i igra su uključene.',
    priceInDinars: 1500,
  ),
  Offer(
    slug: 'pansion-srednji',
    service: ServiceType.boarding,
    name: 'Pansion za srednjeg ljubimca',
    description: 'Smeštaj u prostranijem boksu za pse srednje veličine, sa izlascima u dvorište centra.',
    priceInDinars: 2000,
  ),
  Offer(
    slug: 'pansion-veliki',
    service: ServiceType.boarding,
    name: 'Pansion za velikog ljubimca',
    description: 'Smeštaj u najvećem boksu za velike pse, sa izlascima u dvorište centra.',
    priceInDinars: 2500,
  ),
  Offer(
    slug: 'kupanje',
    service: ServiceType.grooming,
    name: 'Kupanje i četkanje',
    description: 'Kupanje šamponom za osetljivu kožu, sušenje i četkanje.',
    priceInDinars: 2500,
  ),
  Offer(
    slug: 'kupanje-i-sisanje',
    service: ServiceType.grooming,
    name: 'Kupanje i šišanje',
    description: 'Kupanje, sušenje i šišanje prema rasi ili po dogovoru, uz skraćivanje noktiju.',
    priceInDinars: 3500,
  ),
  Offer(
    slug: 'pregled',
    service: ServiceType.vetCheckup,
    name: 'Opšti veterinarski pregled',
    description: 'Pregled opšteg stanja ljubimca i savet veterinara o ishrani i nezi.',
    priceInDinars: 2500,
  ),
  Offer(
    slug: 'vakcinacija',
    service: ServiceType.vetCheckup,
    name: 'Vakcinacija',
    description: 'Kratak pregled i godišnja vakcina. Ponesite knjižicu ljubimca.',
    priceInDinars: 3000,
  ),
  Offer(
    slug: 'setnja',
    service: ServiceType.walk,
    name: 'Individualna šetnja',
    description: 'Šetač vodi samo vašeg psa, na povocu, u okolini centra.',
    priceInDinars: 1000,
  ),
];

OpeningHours demoOpeningHours() => OpeningHours({
  DateTime.monday: const DayHours(open: LocalTime(8, 0), close: LocalTime(20, 0)),
  DateTime.tuesday: const DayHours(open: LocalTime(8, 0), close: LocalTime(20, 0)),
  DateTime.wednesday: const DayHours(open: LocalTime(8, 0), close: LocalTime(20, 0)),
  DateTime.thursday: const DayHours(open: LocalTime(8, 0), close: LocalTime(20, 0)),
  DateTime.friday: const DayHours(open: LocalTime(8, 0), close: LocalTime(20, 0)),
  DateTime.saturday: const DayHours(open: LocalTime(9, 0), close: LocalTime(15, 0)),
});

/// Writes the demo data only into an empty database, so a restart keeps what the clients changed.
Future<void> seedDemoData(Pool<void> database, {required DateTime now, required String? demoPassword}) async {
  if (!await CenterStore(database).isEmpty()) return;
  if (demoPassword == null || demoPassword.isEmpty) {
    throw StateError('DEMO_PASSWORD is not set. Run dart tool/create_env.dart in the repository root.');
  }
  await database.runTx((session) => _seed(session, now: now, demoPassword: demoPassword));
}

Future<void> _seed(Session database, {required DateTime now, required String demoPassword}) async {
  for (final user in _users) {
    await _insertUser(database, user, login: _logins[user.id.value], demoPassword: demoPassword);
  }
  for (final pet in _pets) {
    await _insertPet(database, pet);
  }
  for (final kennel in _kennels) {
    await database.execute(
      Sql.named('INSERT INTO kennels (id, label, size) VALUES (@id, @label, @size)'),
      parameters: {'id': kennel.id.value, 'label': kennel.label, 'size': kennel.size.name},
    );
  }
  final hours = demoOpeningHours();
  for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
    final day = hours.forWeekday(weekday);
    if (day == null) continue;
    await database.execute(
      Sql.named('INSERT INTO opening_hours (weekday, opens, closes) VALUES (@weekday, @opens::time, @closes::time)'),
      parameters: {'weekday': weekday, 'opens': '${day.open}', 'closes': '${day.close}'},
    );
  }
  final store = CenterStore(database);
  for (final offer in _offers) {
    await store.insertOffer(offer);
  }
  for (final order in demoOrders(now: now, hours: hours)) {
    await store.insert(order);
  }
  await _createCheckAccount(database, now: now, demoPassword: demoPassword);
}

/// Makes [checkAccountLogin] again after it was deleted. False when the account is still there.
Future<bool> restoreCheckAccount(Pool<void> database, {required DateTime now, required String demoPassword}) =>
    database.runTx((session) async {
      final existing = await session.execute(
        Sql.named('SELECT 1 FROM users WHERE login = @login'),
        parameters: {'login': checkAccountLogin},
      );
      if (existing.isNotEmpty) return false;
      await _createCheckAccount(session, now: now, demoPassword: demoPassword);
      return true;
    });

/// An owner with a pending, a confirmed and a completed order. The ids are new every time: with the old user id, a
/// token issued before the deletion would work again.
Future<void> _createCheckAccount(Session database, {required DateTime now, required String demoPassword}) async {
  final suffix = now.toUtc().millisecondsSinceEpoch;
  final ana = UserId('u-ana-$suffix');
  final maza = Pet(id: PetId('p-maza-$suffix'), ownerId: ana, name: 'Maza', species: Species.cat, size: PetSize.small);
  final tom = Pet(id: PetId('p-tom-$suffix'), ownerId: ana, name: 'Tom', species: Species.cat, size: PetSize.small);
  await _insertUser(
    database,
    User(id: ana, name: 'Ana Popović', role: Role.owner),
    login: checkAccountLogin,
    demoPassword: demoPassword,
  );
  for (final pet in [maza, tom]) {
    await _insertPet(database, pet);
  }

  final store = CenterStore(database);
  final hours = await store.openingHours();
  final today = centerDay(now);

  // The first [service] period on an open day, [offset] days from today or further away from it.
  ServicePeriod visit(ServiceType service, int offset) {
    for (var days = offset; ; days += offset < 0 ? -1 : 1) {
      final day = DateTime(today.year, today.month, today.day + days);
      final starts = hours.startsOn(day, length: service.visitLength!, step: ServicePeriod.step);
      if (starts.isEmpty) continue;
      return ServicePeriod.existing(start: starts.first, end: starts.first.add(service.visitLength!));
    }
  }

  ServiceOrder order(Pet pet, ServiceType service, ServicePeriod period, {OrderNote? note}) => ServiceOrder(
    id: const OrderId(''),
    ownerId: ana,
    petId: pet.id,
    service: service,
    period: period,
    createdAt: now.subtract(const Duration(days: 12)).toUtc(),
    note: note,
  );

  await store.insert(
    order(
      tom,
      ServiceType.vetCheckup,
      visit(ServiceType.vetCheckup, 6),
      note: OrderNote.parse('Godišnja vakcinacija.').valueOrNull,
    ),
  );
  final past = visit(ServiceType.vetCheckup, -10);
  await store.insert(
    order(tom, ServiceType.vetCheckup, past).copyWith(
      status: Completed(at: past.end),
      assigneeId: _vet.id,
    ),
  );
  // Other orders may have taken the caretakers since the first start, so the domain picks the first free day.
  for (var days = 1; days <= 30; days++) {
    final period = visit(ServiceType.grooming, days);
    final confirmed = confirmOrder(
      order(maza, ServiceType.grooming, period),
      by: _manager,
      now: now,
      pet: maza,
      orders: await store.activeOrdersAround(period),
      kennels: const [],
      staff: await store.staff(),
    );
    if (confirmed case Success(:final value)) {
      await store.insert(value);
      break;
    }
  }
}

Future<void> _insertUser(Session database, User user, {required String? login, required String demoPassword}) async {
  await database.execute(
    Sql.named('INSERT INTO users (id, name, role, login, password_hash) VALUES (@id, @name, @role, @login, @hash)'),
    parameters: {
      'id': user.id.value,
      'name': user.name,
      'role': user.role.name,
      'login': login,
      'hash': login == null ? null : await hashPassword(demoPassword),
    },
  );
}

Future<void> _insertPet(Session database, Pet pet) => database.execute(
  Sql.named('INSERT INTO pets (id, owner_id, name, species, size) VALUES (@id, @owner, @name, @species, @size)'),
  parameters: {
    'id': pet.id.value,
    'owner': pet.ownerId.value,
    'name': pet.name,
    'species': pet.species.name,
    'size': pet.size.name,
  },
);

/// The same orders as the backoffice's fake data, dated from [now]: at least one in each of the seven states.
/// The database gives every order its own id, so the ids here are only labels.
List<ServiceOrder> demoOrders({required DateTime now, required OpeningHours hours}) {
  final today = centerDay(now);

  // A day the center is open, [offset] days from today. Closed days move away from today.
  DateTime day(int offset) {
    var date = DateTime(today.year, today.month, today.day + offset);
    while (!hours.isOpenOn(date.weekday)) {
      date = DateTime(date.year, date.month, date.day + (offset <= 0 ? -1 : 1));
    }
    return date;
  }

  DateTime at(int offset, int hour, [int minute = 0]) {
    final date = day(offset);
    return hours.localToUtc(date.year, date.month, date.day, LocalTime(hour, minute));
  }

  ServicePeriod visit(ServiceType service, DateTime start) =>
      ServicePeriod.existing(start: start, end: start.add(service.visitLength!));

  ServicePeriod stay(DateTime start, int nights) {
    var end = hours.addLocalDays(start, nights);
    while (!hours.covers(end, ServicePeriod.step)) {
      end = hours.addLocalDays(end, 1);
    }
    return ServicePeriod.existing(start: start, end: end);
  }

  DateTime ago(Duration duration) => now.subtract(duration).toUtc();

  ServiceOrder order(
    String id,
    Pet pet,
    ServiceType service,
    ServicePeriod period, {
    OrderStatus status = const Pending(),
    String? note,
    KennelId? kennelId,
    UserId? assigneeId,
  }) {
    final weekBefore = period.start.subtract(const Duration(days: 7));
    return ServiceOrder(
      id: OrderId(id),
      ownerId: pet.ownerId,
      petId: pet.id,
      service: service,
      period: period,
      createdAt: weekBefore.isBefore(now) ? weekBefore.toUtc() : ago(const Duration(hours: 5)),
      note: note == null ? null : OrderNote.parse(note).valueOrNull,
      kennelId: kennelId,
      assigneeId: assigneeId,
      status: status,
    );
  }

  Confirmed confirmed() => Confirmed(confirmedBy: _manager.id, at: ago(const Duration(days: 1)));

  final bobiStay = stay(at(-2, 10), 4);
  final kikiStay = stay(at(-3, 10), 4);
  final reksGrooming = visit(ServiceType.grooming, at(0, 9));
  final dzekiGrooming = visit(ServiceType.grooming, at(0, 12));
  final bobiVet = visit(ServiceType.vetCheckup, at(-14, 10, 30));
  final micaStay = stay(at(-30, 10), 3);
  final maxGrooming = visit(ServiceType.grooming, at(-7, 11));
  final lunaWalk = visit(ServiceType.walk, at(-3, 9));

  DateTime readyAt(ServicePeriod period) => period.end.isBefore(now) ? period.end : ago(Duration.zero);

  return [
    order(
      'o-101',
      _reks,
      ServiceType.boarding,
      stay(at(5, 10), 4),
      note: 'Hrana je u rancu, dva obroka dnevno. Ne voli druge pse.',
    ),
    order('o-102', _luna, ServiceType.grooming, visit(ServiceType.grooming, at(1, 11))),
    order('o-103', _dzeki, ServiceType.walk, visit(ServiceType.walk, at(2, 10, 30)), note: 'Vuče na povocu.'),
    order('o-104', _mica, ServiceType.vetCheckup, visit(ServiceType.vetCheckup, at(3, 9)), note: 'Ne jede od juče.'),
    order('o-105', _kiki, ServiceType.boarding, stay(at(7, 10), 3)),
    order('o-106', _floki, ServiceType.grooming, visit(ServiceType.grooming, at(4, 12))),
    order('o-108', _bobi, ServiceType.walk, visit(ServiceType.walk, at(8, 9))),
    order(
      'o-109',
      _max,
      ServiceType.walk,
      visit(ServiceType.walk, at(2, 10)),
      assigneeId: _walker.id,
      status: confirmed(),
    ),
    order(
      'o-110',
      _dzeki,
      ServiceType.boarding,
      stay(at(4, 10), 7),
      kennelId: const KennelId('k-c1'),
      status: confirmed(),
    ),
    order(
      'o-111',
      _max,
      ServiceType.boarding,
      stay(at(4, 10), 6),
      kennelId: const KennelId('k-c2'),
      status: confirmed(),
    ),
    order(
      'o-112',
      _luna,
      ServiceType.vetCheckup,
      visit(ServiceType.vetCheckup, at(9, 10, 30)),
      assigneeId: _vet.id,
      status: confirmed(),
    ),
    order(
      'o-114',
      _bobi,
      ServiceType.boarding,
      bobiStay,
      kennelId: const KennelId('k-b1'),
      status: InProgress(receivedBy: _caretaker.id, at: bobiStay.start),
    ),
    order(
      'o-115',
      _kiki,
      ServiceType.boarding,
      kikiStay,
      kennelId: const KennelId('k-a1'),
      status: InProgress(receivedBy: _caretaker2.id, at: kikiStay.start),
    ),
    order(
      'o-116',
      _reks,
      ServiceType.grooming,
      reksGrooming,
      assigneeId: _caretaker.id,
      status: ReadyForPickup(at: readyAt(reksGrooming)),
    ),
    order(
      'o-117',
      _dzeki,
      ServiceType.grooming,
      dzekiGrooming,
      assigneeId: _caretaker2.id,
      status: ReadyForPickup(at: readyAt(dzekiGrooming)),
    ),
    order(
      'o-118',
      _bobi,
      ServiceType.vetCheckup,
      bobiVet,
      assigneeId: _vet.id,
      status: Completed(at: bobiVet.end),
    ),
    order(
      'o-119',
      _mica,
      ServiceType.boarding,
      micaStay,
      kennelId: const KennelId('k-a2'),
      status: Completed(at: micaStay.end),
    ),
    order(
      'o-120',
      _max,
      ServiceType.grooming,
      maxGrooming,
      assigneeId: _caretaker.id,
      status: Completed(at: maxGrooming.end),
    ),
    order(
      'o-121',
      _luna,
      ServiceType.walk,
      lunaWalk,
      assigneeId: _walker.id,
      status: Completed(at: lunaWalk.end),
    ),
    order(
      'o-123',
      _reks,
      ServiceType.boarding,
      stay(at(20, 10), 7),
      status: Rejected(
        reason: 'Svi veliki boksovi su zauzeti u tom periodu.',
        rejectedBy: _manager.id,
        at: ago(const Duration(days: 2)),
      ),
    ),
    order(
      'o-124',
      _kiki,
      ServiceType.grooming,
      visit(ServiceType.grooming, at(-6, 10)),
      status: Rejected(reason: 'Termin je popunjen.', rejectedBy: _manager.id, at: ago(const Duration(days: 9))),
    ),
    order(
      'o-125',
      _bobi,
      ServiceType.walk,
      visit(ServiceType.walk, at(-5, 10)),
      status: Cancelled(reason: 'Ljubimac je bolestan.', cancelledBy: _jelena.id, at: ago(const Duration(days: 7))),
    ),
    order(
      'o-126',
      _reks,
      ServiceType.grooming,
      visit(ServiceType.grooming, at(-9, 12)),
      assigneeId: _caretaker.id,
      status: Cancelled(
        reason: 'Negovateljica je sprečena.',
        cancelledBy: _manager.id,
        at: ago(const Duration(days: 10)),
      ),
    ),
    order(
      'o-127',
      _floki,
      ServiceType.boarding,
      stay(at(12, 10), 2),
      status: Cancelled(reason: 'Promena planova.', cancelledBy: _sara.id, at: ago(const Duration(days: 1))),
    ),
  ];
}
