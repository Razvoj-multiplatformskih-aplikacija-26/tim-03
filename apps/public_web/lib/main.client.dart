import 'package:domain/domain.dart';
import 'package:jaspr/client.dart';

import 'main.client.options.dart';

/// Every page loads this; it finds the islands in the HTML and starts them.
void main() {
  initializeDomainTimeZones();
  Jaspr.initializeApp(options: defaultClientOptions);
  runApp(const ClientApp());
}
