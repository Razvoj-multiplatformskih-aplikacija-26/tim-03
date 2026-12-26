part of 'boarding_availability_bloc.dart';

/// The stay a visitor asks about, as chosen and not yet checked.
final class BoardingStay extends Equatable {
  const BoardingStay({required this.start, required this.nights});

  final DateTime start;
  final int nights;

  @override
  List<Object?> get props => [start, nights];
}

sealed class BoardingAvailabilityState extends Equatable {
  const BoardingAvailabilityState();

  /// The stay this state answers; null until the first question.
  BoardingStay? get stay;

  @override
  List<Object?> get props => [stay];

  @override
  String toString() => '$runtimeType';
}

final class BoardingAvailabilityInitial extends BoardingAvailabilityState {
  const BoardingAvailabilityInitial();

  @override
  BoardingStay? get stay => null;
}

final class BoardingAvailabilityLoading extends BoardingAvailabilityState {
  const BoardingAvailabilityLoading(this.stay);

  @override
  final BoardingStay stay;
}

final class BoardingAvailabilityLoaded extends BoardingAvailabilityState {
  const BoardingAvailabilityLoaded(this.stay, this.availability);

  @override
  final BoardingStay stay;
  final BoardingAvailability availability;

  @override
  List<Object?> get props => [stay, availability];
}

/// The stay breaks a rule of the center, for example it begins on a day the center is closed.
final class BoardingAvailabilityRejected extends BoardingAvailabilityState {
  const BoardingAvailabilityRejected(this.stay, this.error);

  @override
  final BoardingStay stay;
  final DomainError error;

  @override
  List<Object?> get props => [stay, error];
}

final class BoardingAvailabilityFailed extends BoardingAvailabilityState {
  const BoardingAvailabilityFailed(this.stay, this.cause);

  @override
  final BoardingStay stay;
  final Object cause;

  @override
  List<Object?> get props => [stay, cause];
}
