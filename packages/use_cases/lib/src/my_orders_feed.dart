import 'package:domain/domain.dart';

import 'ports/orders_feed.dart';

/// The owner's orders and pets as the device stores them, orders earliest first.
final class WatchMyOrders {
  const WatchMyOrders({required this.feed});

  final OrdersFeed feed;

  Stream<OrdersSnapshot?> call(UserId owner) => feed.watch(owner).map((snapshot) {
    if (snapshot == null) return null;
    final sorted = [...snapshot.orders]..sort((a, b) => a.period.start.compareTo(b.period.start));
    return OrdersSnapshot(
      orders: sorted,
      pets: snapshot.pets,
      refreshedAt: snapshot.refreshedAt,
      pending: snapshot.pending,
      rejections: snapshot.rejections,
    );
  });
}

/// Asks the server for the owner's orders and pets; the feed then delivers them.
final class RefreshMyOrders {
  const RefreshMyOrders({required this.feed});

  final OrdersFeed feed;

  Future<void> call(UserId owner) => feed.refresh(owner);
}

/// The owner has seen why the server refused a change made on the device.
final class AcknowledgeRejection {
  const AcknowledgeRejection({required this.feed});

  final OrdersFeed feed;

  Future<void> call(String changeKey) => feed.acknowledge(changeKey);
}
