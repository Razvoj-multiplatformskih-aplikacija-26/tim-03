part of 'account_deletion_bloc.dart';

sealed class AccountDeletionEvent {
  const AccountDeletionEvent();
}

/// The owner entered the password and confirmed.
final class AccountDeletionSubmitted extends AccountDeletionEvent {
  const AccountDeletionSubmitted({required this.password});

  final String password;
}
