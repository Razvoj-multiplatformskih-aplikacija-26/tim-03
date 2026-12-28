import 'ports/account_repository.dart';

final class DeleteAccount {
  const DeleteAccount({required this.accounts});

  final AccountRepository accounts;

  Future<AccountDeletionAnswer> call({required String password}) => accounts.delete(password: password);
}
