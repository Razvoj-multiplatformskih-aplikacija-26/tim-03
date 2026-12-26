import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:use_cases/use_cases.dart';

part 'boarding_availability_event.dart';
part 'boarding_availability_state.dart';

/// The free kennels for a stay, shared by the mobile order form and the island of the public web.
final class BoardingAvailabilityBloc extends Bloc<BoardingAvailabilityEvent, BoardingAvailabilityState> {
  BoardingAvailabilityBloc({required this.getBoardingAvailability}) : super(const BoardingAvailabilityInitial()) {
    on<BoardingAvailabilityRequested>(_onRequested);
  }

  final GetBoardingAvailability getBoardingAvailability;

  Future<void> _onRequested(BoardingAvailabilityRequested event, Emitter<BoardingAvailabilityState> emit) async {
    final stay = event.stay;
    emit(BoardingAvailabilityLoading(stay));
    final BoardingAvailabilityState answer;
    try {
      answer = switch (await getBoardingAvailability(start: stay.start, nights: stay.nights)) {
        Success(:final value) => BoardingAvailabilityLoaded(stay, value),
        Failure(:final error) => BoardingAvailabilityRejected(stay, error),
      };
    } on RepositoryException catch (cause) {
      if (state.stay == stay) emit(BoardingAvailabilityFailed(stay, cause));
      return;
    }
    // Events run side by side: a late answer for a stay the visitor has already changed is dropped.
    if (state.stay == stay) emit(answer);
  }
}
