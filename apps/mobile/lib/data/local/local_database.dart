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

/// Changes of status made on the device, sent to the server oldest first. Every attempt carries the same
/// [idempotencyKey]. A change the server refused keeps its [problem] (a `ProblemDto` JSON) until the owner has seen it.
class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get idempotencyKey => text().unique()();
  TextColumn get ownerId => text()();
  TextColumn get orderId => text()();

  /// The intended status as an `OrderStatusDto` JSON contract, with its reason.
  TextColumn get change => text()();
  TextColumn get problem => text().nullable()();
}

@DriftDatabase(tables: [StoredOrders, StoredPets, Refreshes, SignedInUsers, Outbox])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) await migrator.createTable(outbox);
    },
  );

  /// The queue stays: an owner who signs in again still has the cancellations made before signing out.
  Future<void> clearCache() => transaction(() async {
    await delete(storedOrders).go();
    await delete(storedPets).go();
    await delete(refreshes).go();
    await delete(signedInUsers).go();
  });

  /// The owner deleted the account, so the changes waiting in the queue go too: nobody will sign in to send them.
  Future<void> forgetSignedInOwner() => transaction(() async {
    final owner = selectOnly(signedInUsers)..addColumns([signedInUsers.id]);
    await (delete(outbox)..where((change) => change.ownerId.isInQuery(owner))).go();
    await clearCache();
  });
}
