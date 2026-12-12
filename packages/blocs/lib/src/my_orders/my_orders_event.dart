part of 'my_orders_bloc.dart';

sealed class MyOrdersEvent {
  const MyOrdersEvent();
}

/// The signed-in owner from the session; null after signing out.
final class MyOrdersOwnerChanged extends MyOrdersEvent {
  const MyOrdersOwnerChanged(this.owner);

  final User? owner;
}

/// What the device stores for [owner] changed.
final class _MyOrdersArrived extends MyOrdersEvent {
  const _MyOrdersArrived(this.owner, this.snapshot);

  final User owner;
  final OrdersSnapshot? snapshot;
}

/// Asks the server again; after a failure with nothing stored, shows the spinner while it does.
final class MyOrdersRequested extends MyOrdersEvent {
  const MyOrdersRequested();
}

/// Asks the server again without a spinner in place of the list; [handled] completes when the refresh is done, so
/// pull to refresh knows when to stop.
final class MyOrdersRefreshed extends MyOrdersEvent {
  MyOrdersRefreshed();

  final _handled = Completer<void>();

  Future<void> get handled => _handled.future;
}

final class MyOrdersPetFilterChanged extends MyOrdersEvent {
  const MyOrdersPetFilterChanged(this.petId);

  final PetId? petId;
}

final class OrderCancellationRequested extends MyOrdersEvent {
  const OrderCancellationRequested(this.id, {this.reason = ''});

  final OrderId id;
  final String reason;
}

final class MyOrdersNoticeAcknowledged extends MyOrdersEvent {
  const MyOrdersNoticeAcknowledged();
}

/// The owner has seen why the server refused the change with [changeKey].
final class MyOrdersRejectionAcknowledged extends MyOrdersEvent {
  const MyOrdersRejectionAcknowledged(this.changeKey);

  final String changeKey;
}
