import 'package:api_client/api_client.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:use_cases/use_cases.dart';

import 'data/calendar_order_events.dart';
import 'data/fake_center.dart';
import 'data/fake_sessions.dart';
import 'data/local/local_database.dart';
import 'data/local_first_orders.dart';
import 'data/local_first_sessions.dart';
import 'data/seed.dart';

final class AppDependencies {
  const AppDependencies({
    required this.orders,
    required this.feed,
    required this.pets,
    required this.center,
    required this.boarding,
    required this.sessions,
    required this.calendar,
    required this.clock,
  });

  /// The same ports over HTTP: one ApiClient, so every repository shares the token and the expirations. The owner's
  /// orders and pets are kept in a database on the device, so the screens work without the server.
  factory AppDependencies.server({
    required Uri baseUri,
    required TokenStore tokens,
    Clock clock = const SystemClock(),
  }) {
    final api = ApiClient(baseUri: baseUri, tokens: tokens);
    final database = LocalDatabase(
      driftDatabase(
        name: 'sapa',
        native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
      ),
    );
    final pets = HttpPetRepository(api);
    final server = HttpOrderRepository(api);
    final orders = LocalFirstOrders(orders: server, pets: pets, sender: server, database: database, clock: clock);
    return AppDependencies(
      orders: orders,
      feed: orders,
      pets: pets,
      center: HttpCenterRepository(api),
      boarding: HttpBoardingAvailabilityRepository(api),
      sessions: LocalFirstSessions(remote: HttpSessionRepository(api), database: database),
      calendar: const CalendarOrderEvents(),
      clock: clock,
    );
  }

  factory AppDependencies.fake({Clock clock = const SystemClock(), Duration? latency, bool signedIn = true}) {
    final fake = latency == null ? FakeCenter(clock: clock) : FakeCenter(clock: clock, latency: latency);
    return AppDependencies(
      orders: fake,
      feed: OnlineOrdersFeed(orders: fake, pets: fake, clock: clock),
      pets: fake,
      center: fake,
      boarding: fake,
      sessions: FakeSessions(currentOwner, signedIn: signedIn),
      calendar: const CalendarOrderEvents(),
      clock: clock,
    );
  }

  final OrderRepository orders;

  /// The owner's orders and pets as the screens show them; with the server, read from the device.
  final OrdersFeed feed;
  final PetRepository pets;
  final CenterRepository center;
  final BoardingAvailabilityRepository boarding;

  /// The signed-in owner comes from here, through SessionBloc, and never from the screens.
  final SessionRepository sessions;

  /// The phone's calendar through the plugin; on a platform without native code it answers that it does not know.
  final OrderCalendar calendar;
  final Clock clock;
}
