import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:use_cases/use_cases.dart';

import 'api_client.dart';

final class HttpBoardingAvailabilityRepository implements BoardingAvailabilityRepository {
  const HttpBoardingAvailabilityRepository(this._api);

  final ApiClient _api;

  @override
  Future<Result<BoardingAvailability>> availability({required DateTime start, required StayLength nights}) async {
    final query = BoardingAvailabilityQuery(start: start, nights: nights.value);
    final answer = await _api.get(ApiPaths.boardingAvailability, query: query.toQuery());
    return resultOf(answer, (json) => BoardingAvailabilityDto.fromJson(object(json)).toDomain());
  }
}
