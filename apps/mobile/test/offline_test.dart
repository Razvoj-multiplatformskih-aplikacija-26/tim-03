import 'dart:async';
import 'dart:io';

import 'package:domain/domain.dart';
import 'package:domain/domain.dart' as domain show cancelOrder;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/fake_center.dart';
import 'package:mobile/data/local/local_database.dart';
import 'package:mobile/data/local_first_orders.dart';
import 'package:mobile/data/local_first_sessions.dart';
import 'package:mobile/data/seed.dart';
import 'package:use_cases/use_cases.dart';

const otherOwner = User(id: UserId('u-owner-2'), name: 'Petar Nikolić', role: Role.owner);
const manager = User(id: UserId('u-manager'), name: 'Ivana Simić', role: Role.manager);

/// The server's sessions: [reachable] false is a phone without a network.
final class FakeServerSessions implements SessionRepository {
  bool reachable = true;
  User user = currentOwner;
  final _expirations = StreamController<SessionEnd>.broadcast();

  void expire() => _expirations.add(SessionEnd.expired);

  @override
  Future<User?> logIn({required String username, required String password}) async => user;

  @override
  Future<User?> current() async {
    if (!reachable) throw const RepositoryException('offline', failure: RepositoryFailure.unreachable);
    return user;
  }

  @override
  Future<void> logOut() async {
    if (!reachable) throw const RepositoryException('offline', failure: RepositoryFailure.unreachable);
  }

  @override
  Stream<SessionEnd> get expirations => _expirations.stream;
}

/// The server's end of the queue: it decides on its own state, like changeStatus on the server, and remembers
/// every key it was sent.
final class FakeServerChanges implements StatusChangeSender {
  FakeServerChanges(this.center);

  final FakeCenter center;
  bool reachable = true;
  final sent = <String>[];

  @override
  Future<Result<ServiceOrder>> send(OrderId id, OrderStatus status, {required String idempotencyKey}) async {
    if (!reachable) throw const RepositoryException('offline', failure: RepositoryFailure.unreachable);
    sent.add(idempotencyKey);
    final current = await center.find(id);
    if (current == null) return const Failure(NotFound());
    if (sameIntent(current.status, status)) return Success(current);
    if (!canTransition(current.status, status)) return Failure(InvalidTransition(from: current.status, to: status));
    return center.save(current.copyWith(status: status), from: current.status);
  }
}

/// The tables of schema 1, before the queue.
const version1 = [
  'CREATE TABLE "stored_orders" ("id" TEXT NOT NULL, "owner_id" TEXT NOT NULL, "contract" TEXT NOT NULL, '
      'PRIMARY KEY ("id"))',
  'CREATE TABLE "stored_pets" ("id" TEXT NOT NULL, "owner_id" TEXT NOT NULL, "contract" TEXT NOT NULL, '
      'PRIMARY KEY ("id"))',
  'CREATE TABLE "refreshes" ("owner_id" TEXT NOT NULL, "refreshed_at" TEXT NOT NULL, PRIMARY KEY ("owner_id"))',
  'CREATE TABLE "signed_in_users" ("id" TEXT NOT NULL, "contract" TEXT NOT NULL, PRIMARY KEY ("id"))',
];

void main() {
  setUpAll(initializeDomainTimeZones);

  final clock = FixedClock(DateTime.utc(2026, 10, 19, 7));
  final owner = currentOwner.id;

  late LocalDatabase database;
  late FakeServerSessions server;
  late LocalFirstSessions sessions;
  late FakeCenter center;
  late FakeServerChanges changes;
  late LocalFirstOrders orders;

  LocalFirstOrders ordersOver(FakeCenter center) =>
      LocalFirstOrders(orders: center, pets: center, sender: changes, database: database, clock: clock);

  setUp(() async {
    database = LocalDatabase(NativeDatabase.memory());
    server = FakeServerSessions();
    sessions = LocalFirstSessions(remote: server, database: database);
    center = FakeCenter(clock: clock, latency: Duration.zero);
    changes = FakeServerChanges(center);
    orders = ordersOver(center);
    await sessions.logIn(username: 'vlasnik1', password: 'sapa-demo');
  });
  tearDown(() => database.close());

  Future<OrdersSnapshot> stored() async => (await orders.watch(owner).first)!;

  /// A pending order the owner may still cancel (R4: more than 24 hours ahead).
  Future<ServiceOrder> cancellable() async => (await stored()).orders.firstWhere(
    (order) => order.status is Pending && domain.cancelOrder(order, by: currentOwner, now: clock.now()).isSuccess,
  );

  Future<void> cancelOffline(LocalFirstOrders orders, OrderId id) async {
    changes.reachable = false;
    final cancelled = await CancelOrder(orders: orders, clock: clock)(id: id, by: currentOwner);
    expect(cancelled.isSuccess, isTrue);
    await orders.send();
  }

  Future<bool> nothingLeftOnThePhone() async =>
      (await database.select(database.storedOrders).get()).isEmpty &&
      (await database.select(database.storedPets).get()).isEmpty &&
      (await database.select(database.refreshes).get()).isEmpty &&
      (await database.select(database.signedInUsers).get()).isEmpty;

  group('stored orders', () {
    test('an owner who was never refreshed has nothing stored', () async {
      expect(await orders.watch(owner).first, isNull);
    });

    test('the last orders stay readable when the server cannot be reached', () async {
      await orders.refresh(owner);

      center.failingRequests = 1;
      await expectLater(orders.refresh(owner), throwsA(isA<RepositoryException>()));

      final snapshot = await stored();
      expect(snapshot.orders, isNotEmpty);
      expect(snapshot.pets, isNotEmpty);
      expect(snapshot.refreshedAt, clock.now());
    });

    test('an owner who was signed in starts the app without a network', () async {
      server.reachable = false;

      expect(await sessions.current(), currentOwner);
    });

    test('logging out leaves no orders on the phone, even without a network', () async {
      await orders.refresh(owner);

      server.reachable = false;
      await expectLater(sessions.logOut(), throwsA(isA<RepositoryException>()));

      expect(await nothingLeftOnThePhone(), isTrue);
    });

    test('an expired session leaves no orders on the phone', () async {
      await orders.refresh(owner);

      final reported = sessions.expirations.first;
      server.expire();
      await reported;
      server.reachable = false;

      expect(await nothingLeftOnThePhone(), isTrue);
      expect(await sessions.current(), isNull);
    });

    test('a refresh that answers after logout does not bring the orders back', () async {
      final slow = ordersOver(FakeCenter(clock: clock, latency: const Duration(milliseconds: 50)));

      final refresh = slow.refresh(owner);
      await sessions.logOut();
      await refresh;

      expect(await nothingLeftOnThePhone(), isTrue);
    });

    test('another owner signing in clears what the first one left', () async {
      await orders.refresh(owner);

      server.user = otherOwner;
      await sessions.logIn(username: 'vlasnik2', password: 'sapa-demo');

      expect(await nothingLeftOnThePhone(), isFalse);
      expect(await database.select(database.storedOrders).get(), isEmpty);
      expect(await orders.watch(owner).first, isNull);
    });
  });

  group('the queue of cancellations', () {
    test('a cancellation without network shows at once, waits in the queue and reaches the server later', () async {
      await orders.refresh(owner);
      final id = (await cancellable()).id;

      await cancelOffline(orders, id);
      expect((await stored()).pending, {id});
      expect((await stored()).orders.firstWhere((order) => order.id == id).status, isA<Cancelled>());
      expect((await center.find(id))!.status, isA<Pending>());

      changes.reachable = true;
      await orders.refresh(owner);
      expect((await center.find(id))!.status, isA<Cancelled>());
      expect((await stored()).pending, isEmpty);
      expect(changes.sent, hasLength(1));
    });

    test('a refresh while the change waits keeps the order as the owner left it', () async {
      await orders.refresh(owner);
      final id = (await cancellable()).id;

      await cancelOffline(orders, id);
      await orders.refresh(owner);

      expect((await stored()).orders.firstWhere((order) => order.id == id).status, isA<Cancelled>());
      expect((await stored()).pending, {id});
    });

    test('the queue survives closing the app and sends with the key it got when the change was made', () async {
      final file = File('${Directory.systemTemp.createTempSync('outbox').path}/sapa.sqlite');
      await database.close();
      database = LocalDatabase(NativeDatabase(file));
      sessions = LocalFirstSessions(remote: server, database: database);
      await sessions.logIn(username: 'vlasnik1', password: 'sapa-demo');
      orders = ordersOver(center);
      await orders.refresh(owner);
      final id = (await cancellable()).id;
      await cancelOffline(orders, id);
      final key = (await database.select(database.outbox).getSingle()).idempotencyKey;
      await database.close();

      database = LocalDatabase(NativeDatabase(file));
      changes.reachable = true;
      await ordersOver(center).refresh(owner);

      expect((await center.find(id))!.status, isA<Cancelled>());
      expect(changes.sent, [key]);
    });

    test('a cancellation the server refuses leaves the queue, takes the server state and stays as a notice', () async {
      await orders.refresh(owner);
      final id = (await cancellable()).id;
      await cancelOffline(orders, id);
      final current = (await center.find(id))!;
      final rejected = Rejected(reason: 'Nema mesta.', rejectedBy: manager.id, at: clock.now());
      await center.save(current.copyWith(status: rejected), from: current.status);

      changes.reachable = true;
      await orders.refresh(owner);

      final after = await stored();
      expect(after.orders.firstWhere((order) => order.id == id).status, rejected);
      expect(after.pending, isEmpty);
      expect(after.rejections.single.reason, InvalidTransition(from: rejected, to: after.rejections.single.intended));

      await orders.acknowledge(after.rejections.single.key);
      expect((await stored()).rejections, isEmpty);
    });

    test('two cancellations of the same order are the same intent, not a conflict', () async {
      await orders.refresh(owner);
      final id = (await cancellable()).id;
      await cancelOffline(orders, id);
      final current = (await center.find(id))!;
      final byManager = Cancelled(reason: 'Centar je zatvoren.', cancelledBy: manager.id, at: clock.now());
      await center.save(current.copyWith(status: byManager), from: current.status);

      changes.reachable = true;
      await orders.refresh(owner);

      final after = await stored();
      expect(after.rejections, isEmpty);
      expect(after.orders.firstWhere((order) => order.id == id).status, byManager);
    });

    test('cancellations wait for the owner who made them and are never sent for another one', () async {
      await orders.refresh(owner);
      final id = (await cancellable()).id;
      await cancelOffline(orders, id);
      await sessions.logOut();
      expect(await nothingLeftOnThePhone(), isTrue);
      expect(await database.select(database.outbox).get(), hasLength(1));

      changes.reachable = true;
      server.user = otherOwner;
      await sessions.logIn(username: 'vlasnik2', password: 'sapa-demo');
      await orders.refresh(otherOwner.id);
      expect(changes.sent, isEmpty);
      expect((await orders.watch(otherOwner.id).first)!.pending, isEmpty);
      expect((await center.find(id))!.status, isA<Pending>());

      await sessions.logOut();
      server.user = currentOwner;
      await sessions.logIn(username: 'vlasnik1', password: 'sapa-demo');
      await orders.refresh(owner);
      expect(changes.sent, hasLength(1));
      expect((await center.find(id))!.status, isA<Cancelled>());
    });
  });

  test('a database of schema 1 opens with the queue added and the stored orders kept', () async {
    final old = LocalDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final statement in version1) {
            raw.execute(statement);
          }
          raw
            ..execute("INSERT INTO stored_orders VALUES ('o-1', 'u-owner', '{}')")
            ..execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(old.close);

    expect(await old.select(old.storedOrders).get(), hasLength(1));
    expect(await old.select(old.outbox).get(), isEmpty);
    expect(await old.customSelect('PRAGMA user_version').getSingle().then((row) => row.data.values.single), 2);
  });
}
