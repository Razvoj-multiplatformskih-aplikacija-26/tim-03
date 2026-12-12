import 'package:domain/domain.dart';

enum CalendarOutcome { opened, notSupported, unknown }

/// The calendar on the owner's device: it gets the order as a new event, and the owner saves it there.
abstract interface class OrderCalendar {
  Future<CalendarOutcome> add(ServiceOrder order, {Pet? pet});
}
