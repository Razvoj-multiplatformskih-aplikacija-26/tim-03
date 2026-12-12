part of 'order_calendar_bloc.dart';

sealed class OrderCalendarState extends Equatable {
  const OrderCalendarState();

  @override
  List<Object?> get props => [];

  @override
  String toString() => '$runtimeType';
}

final class OrderCalendarIdle extends OrderCalendarState {
  const OrderCalendarIdle();
}

final class OrderCalendarAdding extends OrderCalendarState {
  const OrderCalendarAdding();
}

final class OrderCalendarFinished extends OrderCalendarState {
  const OrderCalendarFinished(this.outcome);

  final CalendarOutcome outcome;

  @override
  List<Object?> get props => [outcome];

  @override
  String toString() => 'OrderCalendarFinished(${outcome.name})';
}

final class OrderCalendarFailed extends OrderCalendarState {
  const OrderCalendarFailed(this.cause);

  final Object cause;

  @override
  List<Object?> get props => [cause];
}
