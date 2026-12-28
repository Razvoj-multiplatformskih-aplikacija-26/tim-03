import 'package:domain/domain.dart';

/// The account of the signed-in owner.
abstract interface class AccountRepository {
  /// The password is asked again, so an unlocked phone is not enough to delete the account.
  Future<AccountDeletionAnswer> delete({required String password});
}

sealed class AccountDeletionAnswer {
  const AccountDeletionAnswer();
}

/// The account is gone and so is its session: the old token is refused from now on.
final class AccountDeleted extends AccountDeletionAnswer {
  const AccountDeleted();
}

final class AccountPasswordWrong extends AccountDeletionAnswer {
  const AccountPasswordWrong();
}

/// A rule of the center keeps the account, for example while a pet is in the center.
final class AccountKept extends AccountDeletionAnswer {
  const AccountKept(this.error);

  final DomainError error;
}
