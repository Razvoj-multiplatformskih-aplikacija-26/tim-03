import 'json.dart';
import 'order_dto.dart';
import 'paths.dart';

/// The query of GET `ApiPaths.boardingAvailability`.
final class BoardingAvailabilityQuery {
  const BoardingAvailabilityQuery({required this.start, required this.nights});

  final DateTime start;
  final int nights;

  Map<String, String> toQuery() => {ApiQuery.start: instantToJson(start), ApiQuery.nights: '$nights'};

  factory BoardingAvailabilityQuery.fromQuery(Map<String, String> query) => BoardingAvailabilityQuery(
    start: jsonInstant(query, ApiQuery.start),
    nights: int.parse(jsonString(query, ApiQuery.nights)),
  );
}

final class FreeKennelsDto {
  const FreeKennelsDto({required this.petSize, required this.count});

  final String petSize;
  final int count;

  Map<String, Object?> toJson() => {'petSize': petSize, 'count': count};

  factory FreeKennelsDto.fromJson(Map<String, Object?> json) =>
      FreeKennelsDto(petSize: jsonString(json, 'petSize'), count: jsonInt(json, 'count'));
}

/// Only counts: the public answer carries no order, owner or kennel.
final class BoardingAvailabilityDto {
  const BoardingAvailabilityDto({required this.period, required this.freeKennels});

  final PeriodDto period;
  final List<FreeKennelsDto> freeKennels;

  Map<String, Object?> toJson() => {
    'period': period.toJson(),
    'freeKennels': [for (final free in freeKennels) free.toJson()],
  };

  factory BoardingAvailabilityDto.fromJson(Map<String, Object?> json) => BoardingAvailabilityDto(
    period: PeriodDto.fromJson(jsonObject(json['period'])),
    freeKennels: [for (final free in jsonObjects(json, 'freeKennels')) FreeKennelsDto.fromJson(free)],
  );
}
