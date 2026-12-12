import 'package:domain/domain.dart';

/// The orders and pets of one owner, as the device last stored them. Screens read only this feed; a refresh asks
/// the server and the feed then delivers the new snapshot.
abstract interface class OrdersFeed {
  /// Emits `null` while [owner] has never been refreshed, then a snapshot after every change.
  Stream<OrdersSnapshot?> watch(UserId owner);

  /// Asks the server for the orders and pets of [owner]. Throws a `RepositoryException` when it cannot, and leaves
  /// what is stored as it was.
  Future<void> refresh(UserId owner);
}

/// What the device knows about one owner. The queue of changes adds the orders waiting to be sent and the changes
/// the server refused.
final class OrdersSnapshot {
  const OrdersSnapshot({required this.orders, required this.pets, required this.refreshedAt});

  final List<ServiceOrder> orders;
  final List<Pet> pets;

  /// When the server last answered a refresh.
  final DateTime refreshedAt;
}
