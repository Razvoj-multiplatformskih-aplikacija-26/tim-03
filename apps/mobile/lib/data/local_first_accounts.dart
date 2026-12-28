import 'package:use_cases/use_cases.dart';

import 'local/local_database.dart';

/// Deletes the account on the server first. Only when the server has deleted it, everything about the owner is
/// removed from the device as well.
final class LocalFirstAccounts implements AccountRepository {
  const LocalFirstAccounts({required this.remote, required this.database});

  final AccountRepository remote;
  final LocalDatabase database;

  @override
  Future<AccountDeletionAnswer> delete({required String password}) async {
    final answer = await remote.delete(password: password);
    if (answer is AccountDeleted) await database.forgetSignedInOwner();
    return answer;
  }
}
