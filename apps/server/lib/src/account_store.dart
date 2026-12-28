import 'package:domain/domain.dart';
import 'package:postgres/postgres.dart' hide Result;

import 'center_store.dart';

const accountDeletedReason = 'Vlasnik je obrisao nalog.';

final class Account {
  const Account({required this.user, required this.passwordHash});

  final User user;
  final String passwordHash;
}

final class AccountStore {
  const AccountStore(this._database);

  final Pool<void> _database;

  Future<Account?> account(String login) => _account('login = @key', login);

  Future<Account?> accountOf(UserId id) => _account('id = @key', id.value);

  /// The user behind a token, read again on every request; null once the account is deleted.
  Future<User?> user(UserId id) async {
    final rows = await _database.execute(
      Sql.named('SELECT id, name, role FROM users WHERE id = @id AND deleted_at IS NULL'),
      parameters: {'id': id.value},
    );
    return rows.isEmpty ? null : _user(rows.single);
  }

  Future<bool> isDeleted(UserId id) async {
    final rows = await _database.execute(
      Sql.named('SELECT 1 FROM users WHERE id = @id AND deleted_at IS NOT NULL'),
      parameters: {'id': id.value},
    );
    return rows.isNotEmpty;
  }

  /// Removes the personal data of [user] and cancels the orders that have not begun, all in one transaction. The
  /// row locks make a confirmation or a new order that runs at the same time wait for the outcome.
  Future<Result<void>> delete(User user, {required DateTime at}) => _database.runTx((transaction) async {
    final store = CenterStore(transaction);
    final id = {'id': user.id.value};
    await transaction.execute(Sql.named('SELECT 1 FROM users WHERE id = @id FOR UPDATE'), parameters: id);
    await transaction.execute(Sql.named('SELECT 1 FROM orders WHERE owner_id = @id FOR UPDATE'), parameters: id);
    final orders = await store.ordersOf(user.id);
    final List<ServiceOrder> cancelled;
    switch (deleteAccount(by: user, orders: orders, now: at, reason: accountDeletedReason)) {
      case Success(:final value):
        cancelled = value;
      case Failure(:final error):
        return Failure(error);
    }
    // The owner wrote the notes, and any reason may speak about the owner.
    await transaction.execute(
      Sql.named('UPDATE orders SET note = NULL, status_reason = NULL WHERE owner_id = @id'),
      parameters: id,
    );
    for (final order in cancelled) {
      await store.changeStatus(order, from: orders.firstWhere((before) => before.id == order.id).status);
    }
    await transaction.execute(Sql.named('UPDATE pets SET name = NULL WHERE owner_id = @id'), parameters: id);
    await transaction.execute(Sql.named('DELETE FROM idempotency_keys WHERE user_id = @id'), parameters: id);
    await transaction.execute(
      Sql.named('''
        UPDATE users SET name = NULL, login = NULL, password_hash = NULL, deleted_at = @at
        WHERE id = @id AND deleted_at IS NULL
      '''),
      parameters: {...id, 'at': at},
    );
    return const Success(null);
  });

  Future<Account?> _account(String where, String key) async {
    final rows = await _database.execute(
      Sql.named(
        'SELECT id, name, role, password_hash FROM users '
        'WHERE $where AND password_hash IS NOT NULL AND deleted_at IS NULL',
      ),
      parameters: {'key': key},
    );
    if (rows.isEmpty) return null;
    return Account(user: _user(rows.single), passwordHash: rows.single[3]! as String);
  }
}

User _user(ResultRow row) =>
    User(id: UserId(row[0]! as String), name: row[1]! as String, role: Role.values.byName(row[2]! as String));
