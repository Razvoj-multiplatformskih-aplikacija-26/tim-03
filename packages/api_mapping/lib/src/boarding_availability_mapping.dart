import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';

import 'center_mapping.dart';

extension BoardingAvailabilityMapping on BoardingAvailability {
  BoardingAvailabilityDto toDto() => BoardingAvailabilityDto(
    period: PeriodDto(start: period.start, end: period.end),
    freeKennels: [for (final size in PetSize.values) FreeKennelsDto(petSize: size.toDto(), count: freeFor(size))],
  );
}

extension BoardingAvailabilityDtoMapping on BoardingAvailabilityDto {
  BoardingAvailability toDomain() => BoardingAvailability(
    period: ServicePeriod.existing(start: period.start, end: period.end),
    freeBySize: {for (final free in freeKennels) petSizeFromDto(free.petSize): free.count},
  );
}
