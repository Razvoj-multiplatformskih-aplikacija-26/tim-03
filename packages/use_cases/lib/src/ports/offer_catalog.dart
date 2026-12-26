import 'package:domain/domain.dart';

/// The public price list; reading it needs no session.
abstract interface class OfferCatalog {
  Future<List<Offer>> offers();
}
