import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:use_cases/use_cases.dart';

part 'order_calendar_event.dart';
part 'order_calendar_state.dart';

final class OrderCalendarBloc extends Bloc<OrderCalendarEvent, OrderCalendarState> {
  OrderCalendarBloc({required this.addOrderToCalendar}) : super(const OrderCalendarIdle()) {
    on<OrderCalendarRequested>(_onRequested);
  }

  final AddOrderToCalendar addOrderToCalendar;

  bool offersFor(ServiceOrder order) => addOrderToCalendar.offersFor(order);

  Future<void> _onRequested(OrderCalendarRequested event, Emitter<OrderCalendarState> emit) async {
    if (state is OrderCalendarAdding) return;
    emit(const OrderCalendarAdding());
    try {
      emit(OrderCalendarFinished(await addOrderToCalendar(event.order, pet: event.pet)));
    } on Exception catch (cause) {
      emit(OrderCalendarFailed(cause));
    }
  }
}
