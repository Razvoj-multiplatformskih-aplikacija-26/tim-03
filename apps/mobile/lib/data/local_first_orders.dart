import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:stream_transform/stream_transform.dart';
import 'package:use_cases/use_cases.dart';

import 'local/local_database.dart';

/// Orders and pets of the signed-in owner, read from the local database. A refresh asks the server and writes its
/// answer to the database; screens get the change through [watch]. A change of status goes to the queue on the
/// device and from there to the server, with the same idempotency key on every attempt.
final class LocalFirstOrders implements OrdersFeed, OrderRepository {
  LocalFirstOrders({
    required this.orders,
    required this.pets,
    required this.sender,
    required this.database,
    required this.clock,
    Random? random,
  }) : _random = random ?? Random.secure();

  /// The server.
  final OrderRepository orders;
  final PetRepository pets;
  final StatusChangeSender sender;
  final LocalDatabase database;
  final Clock clock;
  final Random _random;
  Future<void>? _sending;
  var _sendAgain = false;

  @override
  Stream<OrdersSnapshot?> watch(UserId owner) {
    final id = owner.value;
    final refreshedAt = (database.select(
      database.refreshes,
    )..where((r) => r.ownerId.equals(id))).watchSingleOrNull().map((refresh) => refresh?.refreshedAt);
    final storedOrders = (database.select(database.storedOrders)..where((o) => o.ownerId.equals(id))).watch();
    final storedPets = (database.select(database.storedPets)..where((p) => p.ownerId.equals(id))).watch();
    return refreshedAt
        .combineLatest(storedOrders, (refreshedAt, orders) => (refreshedAt, orders))
        .combineLatest(storedPets, (stored, pets) => (stored.$1, stored.$2, pets))
        .combineLatest(
          _queue(id).watch(),
          (stored, queue) => switch (stored) {
            (null, _, _) => null,
            (final DateTime refreshedAt, final orders, final pets) => OrdersSnapshot(
              orders: [for (final order in orders) _order(order.contract)],
              pets: [for (final pet in pets) _pet(pet.contract)],
              refreshedAt: refreshedAt,
              pending: {
                for (final change in queue)
                  if (change.problem == null) OrderId(change.orderId),
              },
              rejections: [
                for (final change in queue)
                  if (change.problem case final problem?)
                    RejectedChange(
                      key: change.idempotencyKey,
                      orderId: OrderId(change.orderId),
                      intended: _status(change.change),
                      reason: ProblemDto.fromJson(_object(problem)).toDomainError(),
                    ),
              ],
            ),
          },
        );
  }

  /// The queue of [owner], oldest change first, while that owner is signed in: after signing out the changes stay
  /// on the device but are not shown, and they are sent only for the owner who made them.
  Selectable<OutboxData> _queue(String owner) {
    final outbox = database.outbox;
    final users = database.signedInUsers;
    return (database.select(outbox).join([innerJoin(users, users.id.equalsExp(outbox.ownerId))])
          ..where(outbox.ownerId.equals(owner))
          ..orderBy([OrderingTerm.asc(outbox.id)]))
        .map((row) => row.readTable(outbox));
  }

  @override
  Future<void> acknowledge(String changeKey) =>
      (database.delete(database.outbox)..where((o) => o.idempotencyKey.equals(changeKey) & o.problem.isNotNull())).go();

  /// Orders with a change still waiting in the queue keep the state the owner gave them; the server's answer to
  /// the change brings them back in line.
  @override
  Future<void> refresh(UserId owner) async {
    final fetchedOrders = await orders.ordersOf(owner);
    final fetchedPets = await pets.petsOf(owner);
    final id = owner.value;
    await database.transaction(() async {
      // The answer may arrive after the owner signed out, or after someone else signed in.
      if (await _signedInId() != id) return;
      final waiting = await _waiting();
      await (database.delete(database.storedOrders)..where((o) => o.ownerId.equals(id) & o.id.isNotIn(waiting))).go();
      await (database.delete(database.storedPets)..where((p) => p.ownerId.equals(id))).go();
      await database.batch((batch) {
        batch
          ..insertAll(database.storedOrders, mode: InsertMode.insertOrIgnore, [
            for (final order in fetchedOrders)
              StoredOrdersCompanion.insert(id: order.id.value, ownerId: id, contract: _orderJson(order)),
          ])
          ..insertAll(database.storedPets, [
            for (final pet in fetchedPets)
              StoredPetsCompanion.insert(id: pet.id.value, ownerId: id, contract: jsonEncode(pet.toDto().toJson())),
          ]);
      });
      await database
          .into(database.refreshes)
          .insertOnConflictUpdate(RefreshesCompanion.insert(ownerId: id, refreshedAt: clock.now()));
    });
    // The server answered, so the queue has a chance: on start, after signing in and when the connection is back.
    await send();
  }

  @override
  Future<List<ServiceOrder>> ordersOf(UserId ownerId) => orders.ordersOf(ownerId);

  @override
  Future<ServiceOrder?> find(OrderId id) async {
    final stored = await (database.select(
      database.storedOrders,
    )..where((o) => o.id.equals(id.value))).getSingleOrNull();
    if (stored == null) return orders.find(id);
    return _order(stored.contract);
  }

  @override
  Future<Result<ServiceOrder>> create(OrderRequest request) async {
    final result = await orders.create(request);
    if (result case Success(value: final order)) await _store(order);
    return result;
  }

  /// Stores the changed order and its change in the queue in one transaction, then sends the queue. The server
  /// decides when the change arrives; until then the order is shown as the owner left it.
  @override
  Future<Result<ServiceOrder>> save(ServiceOrder order, {required OrderStatus from}) async {
    await database.transaction(() async {
      final owner = await _signedInId();
      if (owner == null) {
        throw const RepositoryException('Nobody is signed in', failure: RepositoryFailure.sessionExpired);
      }
      await _store(order);
      await database
          .into(database.outbox)
          .insert(
            OutboxCompanion.insert(
              idempotencyKey: _newKey(),
              ownerId: owner,
              orderId: order.id.value,
              change: jsonEncode(order.status.toDto().toJson()),
            ),
          );
    });
    unawaited(send());
    return Success(order);
  }

  /// Sends the signed-in owner's queue, oldest change first. A call while sending makes the running send look
  /// at the queue once more when it is done.
  Future<void> send() {
    _sendAgain = _sending != null;
    return _sending ??= _sendAll().whenComplete(() => _sending = null);
  }

  Future<void> _sendAll() async {
    do {
      _sendAgain = false;
      while (await _sendNext()) {}
    } while (_sendAgain);
  }

  /// Sends one change. Without the server, on 5xx or with an expired session the change stays first in the queue
  /// and sending stops until the next chance.
  Future<bool> _sendNext() async {
    final owner = await _signedInId();
    if (owner == null) return false;
    final next =
        await (database.select(database.outbox)
              ..where((o) => o.ownerId.equals(owner) & o.problem.isNull())
              ..orderBy([(o) => OrderingTerm.asc(o.id)])
              ..limit(1))
            .getSingleOrNull();
    if (next == null) return false;
    final id = OrderId(next.orderId);
    final Result<ServiceOrder> answer;
    try {
      answer = await sender.send(id, _status(next.change), idempotencyKey: next.idempotencyKey);
    } on RepositoryException catch (error) {
      if (error.failure != RepositoryFailure.refused) return false;
      await _reject(next, ProblemDto(status: 400, code: 'refused', title: error.message));
      return true;
    }
    switch (answer) {
      case Success(value: final order):
        await database.transaction(() async {
          await (database.delete(database.outbox)..where((o) => o.id.equals(next.id))).go();
          if (!(await _waiting()).contains(id.value)) await _store(order);
        });
      case Failure(:final error):
        await _reject(next, error.toProblem());
    }
    return true;
  }

  /// The change is not sent again. It keeps the server's reason, and the order goes back to the server's state.
  Future<void> _reject(OutboxData change, ProblemDto problem) async {
    await (database.update(
      database.outbox,
    )..where((o) => o.id.equals(change.id))).write(OutboxCompanion(problem: Value(jsonEncode(problem.toJson()))));
    try {
      if (await orders.find(OrderId(change.orderId)) case final current?) await _store(current);
    } on RepositoryException {
      // The next refresh brings the order back to the server's state.
    }
  }

  /// Orders of the signed-in owner with a change that still waits to be sent.
  Future<Set<String>> _waiting() async {
    final owner = await _signedInId();
    if (owner == null) return const {};
    final waiting = await (database.select(
      database.outbox,
    )..where((o) => o.ownerId.equals(owner) & o.problem.isNull())).get();
    return {for (final change in waiting) change.orderId};
  }

  Future<void> _store(ServiceOrder order) async {
    if (await _signedInId() != order.ownerId.value) return;
    await database
        .into(database.storedOrders)
        .insertOnConflictUpdate(
          StoredOrdersCompanion.insert(id: order.id.value, ownerId: order.ownerId.value, contract: _orderJson(order)),
        );
  }

  Future<String?> _signedInId() async => (await database.select(database.signedInUsers).getSingleOrNull())?.id;

  /// A random UUID, version 4.
  String _newKey() {
    final bytes = [for (var i = 0; i < 16; i++) _random.nextInt(256)];
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = [for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0')].join();
    return [
      hex.substring(0, 8),
      hex.substring(8, 12),
      hex.substring(12, 16),
      hex.substring(16, 20),
      hex.substring(20),
    ].join('-');
  }

  static String _orderJson(ServiceOrder order) => jsonEncode(order.toDto().toJson());

  static ServiceOrder _order(String json) => OrderDto.fromJson(_object(json)).toDomain();

  static Pet _pet(String json) => PetDto.fromJson(_object(json)).toDomain();

  static OrderStatus _status(String json) => OrderStatusDto.fromJson(_object(json)).toDomain();

  static Map<String, Object?> _object(String json) => jsonDecode(json) as Map<String, Object?>;
}
