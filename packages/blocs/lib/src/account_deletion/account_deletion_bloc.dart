import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:use_cases/use_cases.dart';

part 'account_deletion_event.dart';
part 'account_deletion_state.dart';

final class AccountDeletionBloc extends Bloc<AccountDeletionEvent, AccountDeletionState> {
  AccountDeletionBloc({required this.deleteAccount}) : super(const AccountDeletionIdle()) {
    on<AccountDeletionSubmitted>((event, emit) async {
      if (state is AccountDeletionSubmitting) return;
      emit(const AccountDeletionSubmitting());
      try {
        emit(switch (await deleteAccount(password: event.password)) {
          AccountDeleted() => const AccountDeletionSucceeded(),
          AccountPasswordWrong() => const AccountDeletionPasswordWrong(),
          AccountKept(:final error) => AccountDeletionRejected(error),
        });
      } on RepositoryException catch (cause) {
        emit(AccountDeletionFailed(cause));
      }
    });
  }

  final DeleteAccount deleteAccount;
}
