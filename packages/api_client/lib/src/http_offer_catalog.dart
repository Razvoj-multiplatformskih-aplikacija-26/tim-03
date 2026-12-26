import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:use_cases/use_cases.dart';

import 'api_client.dart';

final class HttpOfferCatalog implements OfferCatalog {
  const HttpOfferCatalog(this._api);

  final ApiClient _api;

  @override
  Future<List<Offer>> offers() async {
    final answer = await _api.get(ApiPaths.offers);
    return accepted(answer, (json) => [for (final item in objects(json)) OfferDto.fromJson(item).toDomain()]);
  }
}
