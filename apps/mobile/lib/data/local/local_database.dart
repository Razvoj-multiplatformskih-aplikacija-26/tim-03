import 'package:drift/drift.dart';

part 'local_database.g.dart';

/// Service orders of an owner, each stored as an `OrderDto` JSON contract.
class StoredOrders extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text()();
  TextColumn get contract => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Pets of an owner, each stored as a `PetDto` JSON contract.
class StoredPets extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text()();
  TextColumn get contract => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// When the orders and pets of an owner were last fetched from the server.
class Refreshes extends Table {
  TextColumn get ownerId => text()();
  DateTimeColumn get refreshedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {ownerId};
}

/// The signed-in user, stored as a `UserDto` JSON contract.
class SignedInUsers extends Table {
  TextColumn get id => text()();
  TextColumn get contract => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [StoredOrders, StoredPets, Refreshes, SignedInUsers])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  Future<void> clearCache() => transaction(() async {
    await delete(storedOrders).go();
    await delete(storedPets).go();
    await delete(refreshes).go();
    await delete(signedInUsers).go();
  });
}
