import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:use_cases/use_cases.dart';

import 'local/local_database.dart';

/// Remembers the signed-in owner on the device, so the app opens signed in without the server. Whenever the session
/// ends, or another owner signs in, the cached orders and pets go with it.
final class LocalFirstSessions implements SessionRepository {
  LocalFirstSessions({required this.remote, required this.database});

  final SessionRepository remote;
  final LocalDatabase database;

  @override
  Future<User?> logIn({required String username, required String password}) async {
    final user = await remote.logIn(username: username, password: password);
    if (user != null) await _remember(user);
    return user;
  }

  /// Without the server, or when it fails, the remembered owner stays signed in. When the server says there is no
  /// session, the cache is cleared, and when it says the account is deleted, everything about the owner goes.
  @override
  Future<User?> current() async {
    try {
      final user = await remote.current();
      if (user == null) {
        await database.clearCache();
        return null;
      }
      await _remember(user);
      return user;
    } on RepositoryException catch (error) {
      if (error.failure case RepositoryFailure.unreachable || RepositoryFailure.serverError) return _remembered();
      if (error.failure == RepositoryFailure.accountDeleted) await database.forgetSignedInOwner();
      rethrow;
    }
  }

  @override
  Future<void> logOut() async {
    try {
      await remote.logOut();
    } on RepositoryException catch (error) {
      if (error.failure == RepositoryFailure.accountDeleted) await database.forgetSignedInOwner();
      rethrow;
    } finally {
      await database.clearCache();
    }
  }

  /// The device is cleaned before anyone hears that the session ended. After an expired session the queue stays for
  /// the same owner; a deleted account has no one left to send it.
  @override
  Stream<SessionEnd> get expirations => remote.expirations.asyncMap((end) async {
    await switch (end) {
      SessionEnd.expired => database.clearCache(),
      SessionEnd.accountDeleted => database.forgetSignedInOwner(),
    };
    return end;
  });

  Future<void> _remember(User user) async {
    final remembered = await _remembered();
    if (remembered != null && remembered.id != user.id) await database.clearCache();
    await database
        .into(database.signedInUsers)
        .insertOnConflictUpdate(
          SignedInUsersCompanion.insert(id: user.id.value, contract: jsonEncode(user.toDto().toJson())),
        );
  }

  Future<User?> _remembered() async {
    final row = await database.select(database.signedInUsers).getSingleOrNull();
    return row == null ? null : UserDto.fromJson(jsonDecode(row.contract) as Map<String, Object?>).toDomain();
  }
}
