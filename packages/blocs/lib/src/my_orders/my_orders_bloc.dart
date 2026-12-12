import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:domain/domain.dart' as domain show cancelOrder;
import 'package:equatable/equatable.dart';
import 'package:use_cases/use_cases.dart';

part 'my_orders_event.dart';
part 'my_orders_state.dart';

/// Shows what the device stores for the signed-in owner and asks the server for fresh data: when the owner signs in,
/// on pull to refresh, after a cancellation and every [refreshEvery]. A failed refresh keeps the stored data.
final class MyOrdersBloc extends Bloc<MyOrdersEvent, MyOrdersState> {
  MyOrdersBloc({
    required this.watchMyOrders,
    required this.refreshMyOrders,
    required this.acknowledgeRejection,
    required this.cancelOrder,
    required this.clock,
    this.refreshEvery,
  }) : super(const MyOrdersLoading()) {
    on<MyOrdersOwnerChanged>(_onOwnerChanged);
    on<_MyOrdersArrived>(_onArrived);
    on<MyOrdersRequested>((event, emit) async {
      if (state is MyOrdersFailure) emit(const MyOrdersLoading());
      await _refresh(emit);
    });
    on<MyOrdersRefreshed>((event, emit) async {
      try {
        await _refresh(emit);
      } finally {
        event._handled.complete();
      }
    });
    on<MyOrdersPetFilterChanged>((event, emit) {
      final current = state;
      if (current is MyOrdersLoaded) emit(current.copyWith(petFilter: () => event.petId));
    });
    on<OrderCancellationRequested>(_onCancellationRequested);
    on<MyOrdersNoticeAcknowledged>((event, emit) {
      final current = state;
      if (current is MyOrdersLoaded && current.notice != null) emit(current.copyWith(notice: () => null));
    });
    // The feed delivers the queue without the refusal once it is gone.
    on<MyOrdersRejectionAcknowledged>((event, emit) => acknowledgeRejection(event.changeKey));
  }

  final WatchMyOrders watchMyOrders;
  final RefreshMyOrders refreshMyOrders;
  final AcknowledgeRejection acknowledgeRejection;
  final CancelOrder cancelOrder;
  final Clock clock;

  /// How often the server is asked again while someone is signed in; null turns it off, as in tests.
  final Duration? refreshEvery;

  /// Set by [MyOrdersOwnerChanged] from the session; null while nobody is signed in.
  User? _owner;
  StreamSubscription<OrdersSnapshot?>? _feed;
  Timer? _poll;

  Future<void> _onOwnerChanged(MyOrdersOwnerChanged event, Emitter<MyOrdersState> emit) async {
    _poll?.cancel();
    await _feed?.cancel();
    _feed = null;
    final owner = event.owner;
    _owner = owner;
    if (owner == null) return emit(const MyOrdersSignedOut());
    emit(const MyOrdersLoading());
    _feed = watchMyOrders(owner.id).listen((snapshot) => add(_MyOrdersArrived(owner, snapshot)));
    if (refreshEvery case final every?) _poll = Timer.periodic(every, (_) => add(MyOrdersRefreshed()));
    await _refresh(emit);
  }

  void _onArrived(_MyOrdersArrived event, Emitter<MyOrdersState> emit) {
    final snapshot = event.snapshot;
    // Someone else signed in while this owner's orders were on the way, or nothing is stored yet.
    if (event.owner != _owner || snapshot == null) return;
    final now = clock.now();
    final cancellable = <OrderId>{};
    final tooLateToCancel = <OrderId>{};
    for (final order in snapshot.orders) {
      // The domain's own cancelOrder answers, without saving anything, whether the button may be shown.
      final check = domain.cancelOrder(order, by: event.owner, now: now);
      if (check.isSuccess) cancellable.add(order.id);
      if (check.errorOrNull is CancellationTooLate) tooLateToCancel.add(order.id);
    }
    final current = state;
    emit(switch (current) {
      MyOrdersLoaded() => current.copyWith(
        orders: snapshot.orders,
        pets: snapshot.pets,
        now: now,
        cancellable: cancellable,
        tooLateToCancel: tooLateToCancel,
        refreshedAt: snapshot.refreshedAt,
        pending: snapshot.pending,
        rejections: snapshot.rejections,
      ),
      MyOrdersSignedOut() || MyOrdersLoading() || MyOrdersFailure() => MyOrdersLoaded(
        orders: snapshot.orders,
        pets: snapshot.pets,
        now: now,
        cancellable: cancellable,
        tooLateToCancel: tooLateToCancel,
        refreshedAt: snapshot.refreshedAt,
        refreshFailure: current is MyOrdersFailure ? current.cause : null,
        pending: snapshot.pending,
        rejections: snapshot.rejections,
      ),
    });
  }

  /// A failure keeps what is shown and only records why; with nothing stored yet, the screen offers to try again.
  Future<void> _refresh(Emitter<MyOrdersState> emit) async {
    final owner = _owner;
    if (owner == null) return;
    try {
      await refreshMyOrders(owner.id);
      final current = state;
      if (owner == _owner && current is MyOrdersLoaded && current.refreshFailure != null) {
        emit(current.copyWith(refreshFailure: () => null));
      }
    } on Exception catch (cause) {
      if (owner != _owner) return;
      final current = state;
      emit(switch (current) {
        MyOrdersLoaded() => current.copyWith(refreshFailure: () => cause),
        MyOrdersSignedOut() || MyOrdersLoading() || MyOrdersFailure() => MyOrdersFailure(cause),
      });
    }
  }

  Future<void> _onCancellationRequested(OrderCancellationRequested event, Emitter<MyOrdersState> emit) async {
    final current = state;
    final owner = _owner;
    if (current is! MyOrdersLoaded || current.isBusy || owner == null) return;
    emit(current.copyWith(cancellingId: () => event.id, notice: () => null));
    final MyOrdersNotice notice;
    try {
      notice = switch (await cancelOrder(id: event.id, by: owner, reason: event.reason)) {
        Success(:final value) => OrderCancelled(value),
        // A late client: the reason comes with the orders as they are now, which may have changed meanwhile.
        Failure(:final error) => CancellationRejected(error),
      };
    } on RepositoryException catch (cause) {
      final latest = state;
      if (owner == _owner && latest is MyOrdersLoaded) {
        emit(latest.copyWith(cancellingId: () => null, notice: () => CancellationFailed(cause)));
      }
      return;
    }
    final latest = state;
    if (owner != _owner || latest is! MyOrdersLoaded) return;
    emit(latest.copyWith(cancellingId: () => null, notice: () => notice));
    await _refresh(emit);
  }

  @override
  Future<void> close() async {
    _poll?.cancel();
    await _feed?.cancel();
    return super.close();
  }
}
