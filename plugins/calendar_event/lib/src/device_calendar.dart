import 'calendar_api.g.dart';

enum AddEventOutcome { opened, notSupported, unknown }

final class CalendarEvent {
  const CalendarEvent({required this.title, required this.description, required this.start, required this.end});

  final String title;
  final String description;
  final DateTime start;
  final DateTime end;
}

abstract interface class DeviceCalendar {
  Future<AddEventOutcome> add(CalendarEvent event);
}

/// The calendar of the platform the app runs on.
abstract final class CalendarPlatform {
  static DeviceCalendar instance = ChannelCalendar();
}

/// Asks the native side through the channel that Pigeon generates from `pigeons/calendar_api.dart`.
final class ChannelCalendar implements DeviceCalendar {
  ChannelCalendar({CalendarApi? api}) : _api = api ?? CalendarApi();

  final CalendarApi _api;

  @override
  Future<AddEventOutcome> add(CalendarEvent event) async {
    final message = CalendarEventMessage(
      title: event.title,
      description: event.description,
      startMillis: event.start.millisecondsSinceEpoch,
      endMillis: event.end.millisecondsSinceEpoch,
    );
    return switch (await _api.addEvent(message)) {
      AddEventResult.opened => AddEventOutcome.opened,
      AddEventResult.notSupported => AddEventOutcome.notSupported,
    };
  }
}

/// Registered on every platform without native code, so the app gets an answer instead of a missing channel.
final class UnknownCalendar implements DeviceCalendar {
  static void registerWith() => CalendarPlatform.instance = UnknownCalendar();

  @override
  Future<AddEventOutcome> add(CalendarEvent event) async => AddEventOutcome.unknown;
}
