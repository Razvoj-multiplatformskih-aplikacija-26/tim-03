import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:stream_transform/stream_transform.dart';
import 'package:use_cases/use_cases.dart';

import 'local/local_database.dart';

/// Orders and pets of the signed-in owner, read from the local database. A refresh asks the server and writes its
/// answer to the database; screens get the change through [watch].
final class LocalFirstOrders implements OrdersFeed, OrderRepository {
  LocalFirstOrders({required this.orders, required this.pets, required this.database, required this.clock});

  /// The server.
  final OrderRepository orders;
  final PetRepository pets;
  final LocalDatabase database;
  final Clock clock;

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
        .combineLatest(
          storedPets,
          (stored, pets) => switch (stored) {
            (null, _) => null,
            (final DateTime refreshedAt, final orders) => OrdersSnapshot(
              orders: [for (final order in orders) _order(order.contract)],
              pets: [for (final pet in pets) _pet(pet.contract)],
              refreshedAt: refreshedAt,
            ),
          },
        );
  }

  @override
  Future<void> refresh(UserId owner) async {
    final fetchedOrders = await orders.ordersOf(owner);
    final fetchedPets = await pets.petsOf(owner);
    final id = owner.value;
    await database.transaction(() async {
      // The answer may arrive after the owner signed out, or after someone else signed in.
      if (await _signedInId() != id) return;
      await (database.delete(database.storedOrders)..where((o) => o.ownerId.equals(id))).go();
      await (database.delete(database.storedPets)..where((p) => p.ownerId.equals(id))).go();
      await database.batch((batch) {
        batch
          ..insertAll(database.storedOrders, [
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

  /// Goes to the server for now; the queue of changes takes this over.
  @override
  Future<Result<ServiceOrder>> save(ServiceOrder order, {required OrderStatus from}) async {
    final result = await orders.save(order, from: from);
    if (result case Success(value: final saved)) await _store(saved);
    return result;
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

  static String _orderJson(ServiceOrder order) => jsonEncode(order.toDto().toJson());

  static ServiceOrder _order(String json) => OrderDto.fromJson(_object(json)).toDomain();

  static Pet _pet(String json) => PetDto.fromJson(_object(json)).toDomain();

  static Map<String, Object?> _object(String json) => jsonDecode(json) as Map<String, Object?>;
}
