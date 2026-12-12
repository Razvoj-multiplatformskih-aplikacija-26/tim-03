import 'package:domain/domain.dart';
import 'package:use_cases/use_cases.dart';

const owner = User(id: UserId('u-owner'), name: 'Ana', role: Role.owner);
const otherOwner = User(id: UserId('u-owner-2'), name: 'Marko', role: Role.owner);
const manager = User(id: UserId('u-manager'), name: 'Milica', role: Role.manager);

const rex = Pet(
  id: PetId('p-rex'),
  ownerId: UserId('u-owner'),
  name: 'Reks',
  species: Species.dog,
  size: PetSize.large,
);

final tuesdayTen = DateTime.utc(2026, 10, 20, 8);

ServicePeriod grooming(DateTime start) =>
    ServicePeriod.existing(start: start, end: start.add(const Duration(hours: 2)));

ServiceOrder orderAt(DateTime start, {String id = 'o-1', UserId ownerId = const UserId('u-owner')}) => ServiceOrder(
  id: OrderId(id),
  ownerId: ownerId,
  petId: rex.id,
  service: ServiceType.grooming,
  period: grooming(start),
  createdAt: start.subtract(const Duration(days: 3)),
);

/// A repository in memory that decides like the server will: new orders go through the domain's placeOrder.
final class InMemoryOrders implements OrderRepository {
  InMemoryOrders({required this.clock, List<ServiceOrder> orders = const []}) : orders = List.of(orders);

  final Clock clock;
  final List<ServiceOrder> orders;
  bool failing = false;
  int _nextId = 1;

  void _maybeFail() {
    if (failing) throw const RepositoryException('simulated outage');
  }

  @override
  Future<List<ServiceOrder>> ordersOf(UserId ownerId) async {
    _maybeFail();
    return orders.where((o) => o.ownerId == ownerId).toList();
  }

  @override
  Future<ServiceOrder?> find(OrderId id) async {
    _maybeFail();
    return orders.where((o) => o.id == id).firstOrNull;
  }

  @override
  Future<Result<ServiceOrder>> create(OrderRequest request) async {
    _maybeFail();
    final result = placeOrder(
      id: OrderId('o-new-${_nextId++}'),
      by: request.owner,
      pet: request.pet,
      service: request.service,
      period: request.period,
      orders: orders,
      now: clock.now(),
      note: request.note,
    );
    if (result case Success(:final value)) orders.add(value);
    return result;
  }

  @override
  Future<Result<ServiceOrder>> save(ServiceOrder order, {required OrderStatus from}) async {
    _maybeFail();
    final index = orders.indexWhere((o) => o.id == order.id);
    if (index == -1) return const Failure(NotFound());
    final current = orders[index].status;
    if (current.runtimeType != from.runtimeType) return Failure(InvalidTransition(from: current, to: order.status));
    orders[index] = order;
    return Success(order);
  }
}

final class InMemoryPets implements PetRepository {
  InMemoryPets(this.pets);

  final List<Pet> pets;

  @override
  Future<List<Pet>> petsOf(UserId ownerId) async => pets.where((p) => p.ownerId == ownerId).toList();
}

/// A feed that always shows [snapshot] and remembers which refusals the owner has seen.
final class QueuedFeed implements OrdersFeed {
  QueuedFeed(this.snapshot);

  final OrdersSnapshot snapshot;
  final acknowledged = <String>[];

  @override
  Stream<OrdersSnapshot?> watch(UserId owner) => Stream.value(snapshot);

  @override
  Future<void> refresh(UserId owner) async {}

  @override
  Future<void> acknowledge(String changeKey) async => acknowledged.add(changeKey);
}

/// A calendar that gives every order the same [answer] and remembers what it was given.
final class RecordedCalendar implements OrderCalendar {
  RecordedCalendar(this.answer);

  final CalendarOutcome answer;
  final added = <(OrderId, Pet?)>[];

  @override
  Future<CalendarOutcome> add(ServiceOrder order, {Pet? pet}) async {
    added.add((order.id, pet));
    return answer;
  }
}
