part of 'order_calendar_bloc.dart';

sealed class OrderCalendarEvent {
  const OrderCalendarEvent();
}

final class OrderCalendarRequested extends OrderCalendarEvent {
  const OrderCalendarRequested(this.order, {this.pet});

  final ServiceOrder order;
  final Pet? pet;
}
