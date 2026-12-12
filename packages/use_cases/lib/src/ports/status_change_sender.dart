import 'package:domain/domain.dart';

/// Sends a change of status that waited in the queue on the device. Every attempt carries the same
/// [idempotencyKey], so the server applies the change once, however many times it is sent.
abstract interface class StatusChangeSender {
  Future<Result<ServiceOrder>> send(OrderId id, OrderStatus status, {required String idempotencyKey});
}
