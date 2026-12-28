import 'package:api_contract/api_contract.dart';
import 'package:use_cases/use_cases.dart';

import 'api_client.dart';

final class HttpAccountRepository implements AccountRepository {
  const HttpAccountRepository(this._api);

  final ApiClient _api;

  @override
  Future<AccountDeletionAnswer> delete({required String password}) async {
    final ApiAnswer answer;
    try {
      answer = await _api.post(ApiPaths.accountDeletion, body: AccountDeletionDto(password: password).toJson());
    } on RepositoryException catch (error) {
      // The server deleted it on an earlier attempt, and that answer never arrived.
      if (error.failure != RepositoryFailure.accountDeleted) rethrow;
      await _api.tokens.clear();
      return const AccountDeleted();
    }
    switch (answer) {
      case ApiRefused(problem: ProblemDto(code: ErrorCodes.invalidCredentials)):
        return const AccountPasswordWrong();
      case ApiRejected(:final error):
        return AccountKept(error);
      case ApiRefused(:final problem):
        throw RepositoryException('Refused: ${problem.code}', failure: RepositoryFailure.refused);
      case ApiAccepted():
        await _api.tokens.clear();
        return const AccountDeleted();
    }
  }
}
