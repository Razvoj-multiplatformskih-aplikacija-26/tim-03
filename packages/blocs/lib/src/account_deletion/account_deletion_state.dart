part of 'account_deletion_bloc.dart';

sealed class AccountDeletionState extends Equatable {
  const AccountDeletionState();

  @override
  List<Object?> get props => [];

  @override
  String toString() => '$runtimeType';
}

final class AccountDeletionIdle extends AccountDeletionState {
  const AccountDeletionIdle();
}

final class AccountDeletionSubmitting extends AccountDeletionState {
  const AccountDeletionSubmitting();
}

final class AccountDeletionSucceeded extends AccountDeletionState {
  const AccountDeletionSucceeded();
}

final class AccountDeletionPasswordWrong extends AccountDeletionState {
  const AccountDeletionPasswordWrong();
}

/// The center keeps the account for now, for example while a pet is there.
final class AccountDeletionRejected extends AccountDeletionState {
  const AccountDeletionRejected(this.error);

  final DomainError error;

  @override
  List<Object?> get props => [error];
}

final class AccountDeletionFailed extends AccountDeletionState {
  const AccountDeletionFailed(this.cause);

  final Object cause;

  @override
  List<Object?> get props => [cause];
}
