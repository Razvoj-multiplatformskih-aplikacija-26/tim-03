import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:use_cases/use_cases.dart';

import 'api_client.dart';

final class HttpOrderRepository implements OrderRepository, StatusChangeSender {
  const HttpOrderRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<ServiceOrder>> ordersOf(UserId ownerId) async {
    final answer = await _api.get(ApiPaths.ordersOfOwner(ownerId.value));
    return accepted(answer, (json) => [for (final item in objects(json)) _order(item)]);
  }

  @override
  Future<ServiceOrder?> find(OrderId id) async {
    final answer = await _api.get(ApiPaths.order(id.value));
    if (answer case ApiRejected(error: NotFound())) return null;
    return accepted(answer, _order);
  }

  @override
  Future<Result<ServiceOrder>> create(OrderRequest request) async =>
      resultOf(await _api.post(ApiPaths.orders, body: request.toDto().toJson()), _order);

  /// The new state picks the action. [from] stays on the client: the server reads the current state itself and
  /// answers 409 invalid-transition when it changed, so changeStatus reads the order again.
  @override
  Future<Result<ServiceOrder>> save(ServiceOrder order, {required OrderStatus from}) async =>
      resultOf(await _change(order.id, order.status), _order);

  /// A replayed answer describes the order as the server saw it the first time, so the order is read again.
  @override
  Future<Result<ServiceOrder>> send(OrderId id, OrderStatus status, {required String idempotencyKey}) async {
    final answer = await _change(id, status, headers: {ApiHeaders.idempotencyKey: idempotencyKey});
    if (answer case ApiAccepted(replayed: true)) {
      try {
        if (await find(id) case final current?) return Success(current);
      } on RepositoryException {
        return resultOf(answer, _order);
      }
    }
    return resultOf(answer, _order);
  }

  Future<ApiAnswer> _change(OrderId order, OrderStatus status, {Map<String, String> headers = const {}}) {
    final id = order.value;
    return switch (status) {
      Confirmed() => _api.post(ApiPaths.confirmation(id), headers: headers),
      Rejected(:final reason) => _api.post(
        ApiPaths.rejection(id),
        body: ReasonDto(reason: reason).toJson(),
        headers: headers,
      ),
      Cancelled(:final reason) => _api.post(
        ApiPaths.cancellation(id),
        body: ReasonDto(reason: reason).toJson(),
        headers: headers,
      ),
      Pending() => throw ArgumentError.value(status, 'status', 'A pending order is created, not saved'),
      InProgress() ||
      ReadyForPickup() ||
      Completed() => throw ArgumentError.value(status, 'status', 'The server has no action for this state yet'),
    };
  }

  ServiceOrder _order(Object? json) => OrderDto.fromJson(object(json)).toDomain();
}
