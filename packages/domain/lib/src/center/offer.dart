import 'package:meta/meta.dart';

import '../order/service_type.dart';

/// One line of the price list. [slug] is its public address and stays the same when the name changes.
@immutable
final class Offer {
  const Offer({
    required this.slug,
    required this.service,
    required this.name,
    required this.description,
    required this.priceInDinars,
  });

  final String slug;
  final ServiceType service;
  final String name;
  final String description;

  /// For one visit; for boarding, for one night.
  final int priceInDinars;

  @override
  bool operator ==(Object other) =>
      other is Offer &&
      other.slug == slug &&
      other.service == service &&
      other.name == name &&
      other.description == description &&
      other.priceInDinars == priceInDinars;

  @override
  int get hashCode => Object.hash(slug, service, name, description, priceInDinars);

  @override
  String toString() => 'Offer($slug, $priceInDinars)';
}

/// The price list by service, in the order of [ServiceType]; a service without an offer is left out.
Map<ServiceType, List<Offer>> offersByService(List<Offer> offers) => {
  for (final service in ServiceType.values)
    if (offers.where((offer) => offer.service == service).toList() case final ofService when ofService.isNotEmpty)
      service: ofService,
};
