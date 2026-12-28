import 'errors.dart';
import 'order/access_policy.dart';
import 'order/order_status.dart';
import 'order/service_order.dart';
import 'result.dart';
import 'user.dart';

/// What happens to [orders], all orders of [by], when that owner deletes the account: the ones that have not begun
/// are cancelled, also after the cancellation deadline, so their kennels and staff are free again. While a pet is
/// in the center the account stays, because the center has to know whose pet it is. Answers the cancelled orders.
Result<List<ServiceOrder>> deleteAccount({
  required User by,
  required List<ServiceOrder> orders,
  required DateTime now,
  required String reason,
}) {
  if (!AccessPolicy.canDeleteAccount(by)) return const Failure(NotAllowed());
  if (orders.any((order) => order.status is InProgress || order.status is ReadyForPickup)) {
    return const Failure(PetInCenter());
  }
  final cancelled = Cancelled(reason: reason, cancelledBy: by.id, at: now.toUtc());
  return Success([
    for (final order in orders)
      if (order.isActive) order.copyWith(status: cancelled),
  ]);
}
