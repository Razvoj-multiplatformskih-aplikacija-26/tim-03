import 'package:domain/domain.dart';

import 'ports/boarding_availability_repository.dart';

final class GetBoardingAvailability {
  const GetBoardingAvailability({required this.boarding});

  final BoardingAvailabilityRepository boarding;

  Future<Result<BoardingAvailability>> call({required DateTime start, required int nights}) async =>
      switch (StayLength.parse(nights)) {
        Success(:final value) => boarding.availability(start: start, nights: value),
        Failure(:final error) => Failure(error),
      };
}
