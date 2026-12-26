import 'json.dart';

final class OfferDto {
  const OfferDto({
    required this.slug,
    required this.service,
    required this.name,
    required this.description,
    required this.priceInDinars,
  });

  final String slug;
  final String service;
  final String name;
  final String description;
  final int priceInDinars;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'service': service,
    'name': name,
    'description': description,
    'priceInDinars': priceInDinars,
  };

  factory OfferDto.fromJson(Map<String, Object?> json) => OfferDto(
    slug: jsonString(json, 'slug'),
    service: jsonString(json, 'service'),
    name: jsonString(json, 'name'),
    description: jsonString(json, 'description'),
    priceInDinars: jsonInt(json, 'priceInDinars'),
  );
}
