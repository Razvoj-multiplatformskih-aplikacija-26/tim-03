import 'package:domain/domain.dart';

import 'clock.dart';
import 'ports/order_calendar.dart';

final class AddOrderToCalendar {
  const AddOrderToCalendar({required this.calendar, required this.clock});

  final OrderCalendar calendar;
  final Clock clock;

  /// An active order is offered until its period ends: a boarding stay that has begun still has a pickup to remember.
  bool offersFor(ServiceOrder order) => order.isActive && order.period.end.isAfter(clock.now());

  Future<CalendarOutcome> call(ServiceOrder order, {Pet? pet}) async {
    if (!offersFor(order)) return CalendarOutcome.notSupported;
    return calendar.add(order, pet: pet);
  }
}
