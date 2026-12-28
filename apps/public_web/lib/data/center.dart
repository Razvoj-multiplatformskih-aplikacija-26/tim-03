import 'package:api_client/api_client.dart';
import 'package:domain/domain.dart';

/// Read by the build and handed to the island, which calls the same server from the browser.
const serverAddress = String.fromEnvironment('SERVER_URL', defaultValue: 'http://localhost:8080');

/// What the pages show, as it was when they were built.
final class Center {
  const Center({required this.openingHours, required this.offers});

  final OpeningHours openingHours;
  final List<Offer> offers;
}

/// Without a server the build stops here, so pages with made-up data are never published.
Future<Center> loadCenter() async {
  final api = ApiClient(baseUri: Uri.parse(serverAddress));
  return Center(
    openingHours: await HttpCenterRepository(api).openingHours(),
    offers: await HttpOfferCatalog(api).offers(),
  );
}
