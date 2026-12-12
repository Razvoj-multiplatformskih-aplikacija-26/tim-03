import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/calendar_api.g.dart',
    kotlinOut: 'android/src/main/kotlin/rs/raf/tim03/calendar_event/CalendarApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'rs.raf.tim03.calendar_event'),
  ),
)
class CalendarEventMessage {
  CalendarEventMessage({
    required this.title,
    required this.description,
    required this.startMillis,
    required this.endMillis,
  });

  String title;
  String description;

  /// Milliseconds since the epoch in UTC, the way Android's calendar takes the time of an event.
  int startMillis;
  int endMillis;
}

enum AddEventResult { opened, notSupported }

@HostApi()
abstract class CalendarApi {
  AddEventResult addEvent(CalendarEventMessage event);
}
