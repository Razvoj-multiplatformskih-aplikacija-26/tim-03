import 'package:calendar_event/calendar_event.dart';
import 'package:domain/domain.dart';
import 'package:ui/ui.dart';
import 'package:use_cases/use_cases.dart';

/// The only file in the app that knows the plugin: it turns an order into a calendar event and the plugin's answer
/// into the port's.
final class CalendarOrderEvents implements OrderCalendar {
  const CalendarOrderEvents({this.calendar});

  /// Read when the order is added, because on a platform without native code the plugin swaps in its fallback.
  final DeviceCalendar? calendar;

  static CalendarEvent eventFor(ServiceOrder order, {Pet? pet}) {
    final note = order.note;
    return CalendarEvent(
      title: pet == null ? order.service.label : '${order.service.label} · ${pet.name}',
      description: [
        'Šapa, centar za brigu o kućnim ljubimcima.',
        if (note != null) 'Napomena: ${note.text}',
      ].join('\n'),
      start: order.period.start,
      end: order.period.end,
    );
  }

  @override
  Future<CalendarOutcome> add(ServiceOrder order, {Pet? pet}) async {
    return switch (await (calendar ?? CalendarPlatform.instance).add(eventFor(order, pet: pet))) {
      AddEventOutcome.opened => CalendarOutcome.opened,
      AddEventOutcome.notSupported => CalendarOutcome.notSupported,
      AddEventOutcome.unknown => CalendarOutcome.unknown,
    };
  }
}
