import 'package:domain/domain.dart';

import 'ports/offer_catalog.dart';

final class GetOffers {
  const GetOffers({required this.catalog});

  final OfferCatalog catalog;

  Future<List<Offer>> call() => catalog.offers();
}
