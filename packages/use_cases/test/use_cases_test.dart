import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:use_cases/use_cases.dart';

import 'in_memory_orders.dart';

void main() {
  final threeDaysBefore = FixedClock(tuesdayTen.subtract(const Duration(days: 3)));

  group('GetMyOrders', () {
    test('returns only the owner\'s orders, earliest first', () async {
      final repository = InMemoryOrders(
        clock: threeDaysBefore,
        orders: [
          orderAt(tuesdayTen.add(const Duration(days: 2)), id: 'o-late'),
          orderAt(tuesdayTen, id: 'o-other', ownerId: otherOwner.id),
          orderAt(tuesdayTen, id: 'o-early'),
        ],
      );
      final mine = await GetMyOrders(orders: repository)(owner);
      expect([for (final order in mine) order.id.value], ['o-early', 'o-late']);
    });
  });

  group('R4 · CancelOrder', () {
    test('decides the deadline with the injected clock and saves the cancelled order', () async {
      final repository = InMemoryOrders(clock: threeDaysBefore, orders: [orderAt(tuesdayTen)]);
      final exactly24h = FixedClock(tuesdayTen.subtract(cancellationNotice));
      final result = await CancelOrder(orders: repository, clock: exactly24h)(id: const OrderId('o-1'), by: owner);
      expect(result.valueOrNull?.status, isA<Cancelled>());
      expect(repository.orders.single.status, isA<Cancelled>());
    });

    test('refuses one minute after the deadline and leaves the order as it was', () async {
      final repository = InMemoryOrders(clock: threeDaysBefore, orders: [orderAt(tuesdayTen)]);
      final late = FixedClock(tuesdayTen.subtract(const Duration(hours: 23, minutes: 59)));
      final result = await CancelOrder(orders: repository, clock: late)(id: const OrderId('o-1'), by: owner);
      expect(result, const Failure<ServiceOrder>(CancellationTooLate(notice: cancellationNotice)));
      expect(repository.orders.single.status, const Pending());
    });

    test('answers NotFound for an unknown order', () async {
      final repository = InMemoryOrders(clock: threeDaysBefore);
      final result = await CancelOrder(orders: repository, clock: threeDaysBefore)(
        id: const OrderId('o-missing'),
        by: owner,
      );
      expect(result, const Failure<ServiceOrder>(NotFound()));
    });

    test('passes a repository failure on to the caller', () async {
      final repository = InMemoryOrders(clock: threeDaysBefore, orders: [orderAt(tuesdayTen)])..failing = true;
      final cancel = CancelOrder(orders: repository, clock: threeDaysBefore);
      expect(cancel(id: const OrderId('o-1'), by: owner), throwsA(isA<RepositoryException>()));
    });

    test('a second cancellation of a cancelled order succeeds with the cancellation recorded first', () async {
      final first = Cancelled(reason: 'Centar je zatvoren.', cancelledBy: manager.id, at: threeDaysBefore.now());
      final repository = InMemoryOrders(
        clock: threeDaysBefore,
        orders: [orderAt(tuesdayTen).copyWith(status: first)],
      );
      final result = await CancelOrder(orders: repository, clock: threeDaysBefore)(id: const OrderId('o-1'), by: owner);
      expect(result.valueOrNull?.status, first);
      expect(repository.orders.single.status, first);
    });
  });

  group('PlaceOrder', () {
    OrderRequest request({User by = owner, DateTime? start}) =>
        OrderRequest(owner: by, pet: rex, service: ServiceType.grooming, period: grooming(start ?? tuesdayTen));

    test('stores a pending order with an id from the repository', () async {
      final repository = InMemoryOrders(clock: threeDaysBefore);
      final order = (await PlaceOrder(orders: repository)(request())).valueOrNull!;
      expect(order.id, const OrderId('o-new-1'));
      expect(order.status, const Pending());
      expect(repository.orders, [order]);
    });

    test('refuses someone else\'s pet before asking the repository', () async {
      final repository = InMemoryOrders(clock: threeDaysBefore)..failing = true;
      expect(await PlaceOrder(orders: repository)(request(by: otherOwner)), const Failure<ServiceOrder>(NotAllowed()));
    });

    test('R6 · the repository refuses an overlapping order for the same pet', () async {
      final repository = InMemoryOrders(clock: threeDaysBefore, orders: [orderAt(tuesdayTen)]);
      final overlapping = request(start: tuesdayTen.add(const Duration(hours: 1)));
      expect(await PlaceOrder(orders: repository)(overlapping), const Failure<ServiceOrder>(PetAlreadyBooked()));
      expect(repository.orders, hasLength(1));
    });
  });

  group('WatchMyOrders · RefreshMyOrders', () {
    late InMemoryOrders repository;
    late OnlineOrdersFeed feed;

    setUp(() {
      repository = InMemoryOrders(
        clock: threeDaysBefore,
        orders: [
          orderAt(tuesdayTen.add(const Duration(days: 2)), id: 'o-late'),
          orderAt(tuesdayTen, id: 'o-other', ownerId: otherOwner.id),
          orderAt(tuesdayTen, id: 'o-early'),
        ],
      );
      feed = OnlineOrdersFeed(orders: repository, pets: InMemoryPets([rex]), clock: threeDaysBefore);
    });

    test('emits null while the owner has not been refreshed', () async {
      expect(await WatchMyOrders(feed: feed)(owner.id).first, isNull);
    });

    test('a refresh delivers the owner\'s orders earliest first, the pets and the time of the refresh', () async {
      final snapshots = WatchMyOrders(feed: feed)(owner.id);
      final refreshed = snapshots.firstWhere((snapshot) => snapshot != null);
      await RefreshMyOrders(feed: feed)(owner.id);
      final snapshot = (await refreshed)!;
      expect([for (final order in snapshot.orders) order.id.value], ['o-early', 'o-late']);
      expect(snapshot.pets, [rex]);
      expect(snapshot.refreshedAt, threeDaysBefore.now());
    });

    test('a refresh of another owner does not reach this owner', () async {
      final seen = <OrdersSnapshot?>[];
      final subscription = WatchMyOrders(feed: feed)(owner.id).listen(seen.add);
      await RefreshMyOrders(feed: feed)(otherOwner.id);
      await pumpEventQueue();
      await subscription.cancel();
      expect(seen, [null]);
    });

    test('a failed refresh throws and keeps the last snapshot', () async {
      await RefreshMyOrders(feed: feed)(owner.id);
      repository.failing = true;
      await expectLater(RefreshMyOrders(feed: feed)(owner.id), throwsA(isA<RepositoryException>()));
      final snapshot = await WatchMyOrders(feed: feed)(owner.id).first;
      expect(snapshot?.orders, hasLength(2));
    });
  });

  group('the queue in the feed · AcknowledgeRejection', () {
    final rejection = RejectedChange(
      key: 'key-1',
      orderId: const OrderId('o-late'),
      intended: Cancelled(reason: '', cancelledBy: owner.id, at: tuesdayTen),
      reason: const CancellationTooLate(notice: cancellationNotice),
    );
    final queued = OrdersSnapshot(
      orders: [
        orderAt(tuesdayTen.add(const Duration(days: 2)), id: 'o-late'),
        orderAt(tuesdayTen, id: 'o-early'),
      ],
      pets: [rex],
      refreshedAt: tuesdayTen,
      pending: {const OrderId('o-early')},
      rejections: [rejection],
    );

    test('WatchMyOrders keeps the waiting orders and the refusals while it sorts the orders', () async {
      final snapshot = (await WatchMyOrders(feed: QueuedFeed(queued))(owner.id).first)!;
      expect([for (final order in snapshot.orders) order.id.value], ['o-early', 'o-late']);
      expect(snapshot.pending, {const OrderId('o-early')});
      expect(snapshot.rejections, [rejection]);
    });

    test('passes the key of the refusal the owner has seen to the feed', () async {
      final feed = QueuedFeed(queued);
      await AcknowledgeRejection(feed: feed)('key-1');
      expect(feed.acknowledged, ['key-1']);
    });
  });

  group('AddOrderToCalendar', () {
    final order = orderAt(tuesdayTen);

    test('an upcoming order goes to the calendar with its pet, and the answer comes back unchanged', () async {
      final calendar = RecordedCalendar(CalendarOutcome.unknown);
      final add = AddOrderToCalendar(calendar: calendar, clock: threeDaysBefore);
      expect(add.offersFor(order), isTrue);
      expect(await add(order, pet: rex), CalendarOutcome.unknown);
      expect(calendar.added, [(const OrderId('o-1'), rex)]);
    });

    test('an order stays offered while its period runs and stops once it has ended', () {
      final calendar = RecordedCalendar(CalendarOutcome.opened);
      AddOrderToCalendar at(DateTime now) => AddOrderToCalendar(calendar: calendar, clock: FixedClock(now));
      expect(at(order.period.end.subtract(const Duration(minutes: 1))).offersFor(order), isTrue);
      expect(at(order.period.end).offersFor(order), isFalse);
    });

    test('a cancelled order never reaches the calendar', () async {
      final calendar = RecordedCalendar(CalendarOutcome.opened);
      final add = AddOrderToCalendar(calendar: calendar, clock: threeDaysBefore);
      final cancelled = order.copyWith(
        status: Cancelled(reason: '', cancelledBy: owner.id, at: threeDaysBefore.now()),
      );
      expect(add.offersFor(cancelled), isFalse);
      expect(await add(cancelled, pet: rex), CalendarOutcome.notSupported);
      expect(calendar.added, isEmpty);
    });
  });
}
