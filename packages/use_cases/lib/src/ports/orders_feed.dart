import 'package:domain/domain.dart';

/// The orders and pets of one owner, as the device last stored them. Screens read only this feed; a refresh asks
/// the server and the feed then delivers the new snapshot.
abstract interface class OrdersFeed {
  /// Emits `null` while [owner] has never been refreshed, then a snapshot after every change.
  Stream<OrdersSnapshot?> watch(UserId owner);

  /// Asks the server for the orders and pets of [owner]. Throws a `RepositoryException` when it cannot, and leaves
  /// what is stored as it was.
  Future<void> refresh(UserId owner);

  /// The owner has seen why the server refused the change with [changeKey]; it leaves the queue.
  Future<void> acknowledge(String changeKey);
}

/// What the device knows about one owner.
final class OrdersSnapshot {
  const OrdersSnapshot({
    required this.orders,
    required this.pets,
    required this.refreshedAt,
    this.pending = const {},
    this.rejections = const [],
  });

  final List<ServiceOrder> orders;
  final List<Pet> pets;

  /// When the server last answered a refresh.
  final DateTime refreshedAt;

  /// Orders with a change that still waits to be sent to the server.
  final Set<OrderId> pending;

  /// Changes the server refused, oldest first, until the owner has seen them.
  final List<RejectedChange> rejections;
}

/// A change made on the device that the server refused; the order shows the server's state again.
final class RejectedChange {
  const RejectedChange({required this.key, required this.orderId, required this.intended, required this.reason});

  /// The idempotency key the change was sent with.
  final String key;
  final OrderId orderId;
  final OrderStatus intended;

  /// Why the server refused it; null when the server's reason is not one the domain knows.
  final DomainError? reason;

  @override
  bool operator ==(Object other) => other is RejectedChange && other.key == key && other.reason == reason;

  @override
  int get hashCode => Object.hash(key, reason);

  @override
  String toString() => 'RejectedChange($key, ${orderId.value}, $reason)';
}
