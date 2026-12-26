part of 'boarding_availability_bloc.dart';

sealed class BoardingAvailabilityEvent {
  const BoardingAvailabilityEvent();
}

/// The visitor chose a stay, or asks for the same one again after a failure.
final class BoardingAvailabilityRequested extends BoardingAvailabilityEvent {
  const BoardingAvailabilityRequested(this.stay);

  final BoardingStay stay;
}
