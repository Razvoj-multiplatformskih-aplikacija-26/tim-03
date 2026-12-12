import 'dart:async';

import 'package:domain/domain.dart';

import 'clock.dart';
import 'ports/order_repository.dart';
import 'ports/orders_feed.dart';
import 'ports/pet_repository.dart';

/// A feed kept in memory: it remembers what the last refresh brought and stores nothing on the device. Used with
/// fake data and in tests.
final class OnlineOrdersFeed implements OrdersFeed {
  OnlineOrdersFeed({required this.orders, required this.pets, required this.clock});

  final OrderRepository orders;
  final PetRepository pets;
  final Clock clock;
  final _latest = <UserId, OrdersSnapshot>{};
  final _changes = StreamController<(UserId, OrdersSnapshot)>.broadcast();

  @override
  Stream<OrdersSnapshot?> watch(UserId owner) => Stream.multi((listener) {
    listener.add(_latest[owner]);
    final changes = _changes.stream.where((change) => change.$1 == owner).listen((change) => listener.add(change.$2));
    listener.onCancel = changes.cancel;
  });

  @override
  Future<void> refresh(UserId owner) async {
    final fetchedOrders = await orders.ordersOf(owner);
    final fetchedPets = await pets.petsOf(owner);
    final snapshot = OrdersSnapshot(orders: fetchedOrders, pets: fetchedPets, refreshedAt: clock.now());
    _latest[owner] = snapshot;
    _changes.add((owner, snapshot));
  }

  /// Changes go straight to the server here, so the server never refuses one later.
  @override
  Future<void> acknowledge(String changeKey) async {}
}
