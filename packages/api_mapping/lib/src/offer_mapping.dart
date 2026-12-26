import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';

import 'center_mapping.dart';

extension OfferMapping on Offer {
  OfferDto toDto() => OfferDto(
    slug: slug,
    service: service.toDto(),
    name: name,
    description: description,
    priceInDinars: priceInDinars,
  );
}

extension OfferDtoMapping on OfferDto {
  Offer toDomain() => Offer(
    slug: slug,
    service: serviceTypeFromDto(service),
    name: name,
    description: description,
    priceInDinars: priceInDinars,
  );
}
