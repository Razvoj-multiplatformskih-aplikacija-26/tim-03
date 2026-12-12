import 'package:meta/meta.dart';

import '../identifiers.dart';

sealed class OrderStatus {
  const OrderStatus();

  bool get isActive => switch (this) {
    Pending() || Confirmed() || InProgress() || ReadyForPickup() => true,
    Completed() || Rejected() || Cancelled() => false,
  };
}

final class Pending extends OrderStatus {
  const Pending();

  @override
  String toString() => 'Pending';
}

@immutable
final class Confirmed extends OrderStatus {
  const Confirmed({required this.confirmedBy, required this.at});

  final UserId confirmedBy;
  final DateTime at;

  @override
  bool operator ==(Object other) => other is Confirmed && other.confirmedBy == confirmedBy && other.at == at;

  @override
  int get hashCode => Object.hash(confirmedBy, at);

  @override
  String toString() => 'Confirmed(by $confirmedBy at $at)';
}

@immutable
final class InProgress extends OrderStatus {
  const InProgress({required this.receivedBy, required this.at});

  final UserId receivedBy;
  final DateTime at;

  @override
  bool operator ==(Object other) => other is InProgress && other.receivedBy == receivedBy && other.at == at;

  @override
  int get hashCode => Object.hash(receivedBy, at);

  @override
  String toString() => 'InProgress(by $receivedBy at $at)';
}

@immutable
final class ReadyForPickup extends OrderStatus {
  const ReadyForPickup({required this.at});

  final DateTime at;

  @override
  bool operator ==(Object other) => other is ReadyForPickup && other.at == at;

  @override
  int get hashCode => at.hashCode;

  @override
  String toString() => 'ReadyForPickup(at $at)';
}

@immutable
final class Completed extends OrderStatus {
  const Completed({required this.at});

  final DateTime at;

  @override
  bool operator ==(Object other) => other is Completed && other.at == at;

  @override
  int get hashCode => at.hashCode;

  @override
  String toString() => 'Completed(at $at)';
}

@immutable
final class Rejected extends OrderStatus {
  const Rejected({required this.reason, required this.rejectedBy, required this.at});

  final String reason;
  final UserId rejectedBy;
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is Rejected && other.reason == reason && other.rejectedBy == rejectedBy && other.at == at;

  @override
  int get hashCode => Object.hash(reason, rejectedBy, at);

  @override
  String toString() => 'Rejected("$reason" by $rejectedBy at $at)';
}

@immutable
final class Cancelled extends OrderStatus {
  const Cancelled({required this.reason, required this.cancelledBy, required this.at});

  final String reason;
  final UserId cancelledBy;
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is Cancelled && other.reason == reason && other.cancelledBy == cancelledBy && other.at == at;

  @override
  int get hashCode => Object.hash(reason, cancelledBy, at);

  @override
  String toString() => 'Cancelled("$reason" by $cancelledBy at $at)';
}

bool canTransition(OrderStatus from, OrderStatus to) => switch ((from, to)) {
  (Pending(), Confirmed()) => true,
  (Pending(), Rejected()) => true,
  (Pending(), Cancelled()) => true,
  (Confirmed(), Cancelled()) => true,
  (Confirmed(), InProgress()) => true,
  (InProgress(), ReadyForPickup()) => true,
  (ReadyForPickup(), Completed()) => true,
  _ => false,
};

/// The order is already in the state the change asks for, so a second change with the same intent, such as two
/// cancellations of one order, is met rather than refused.
bool sameIntent(OrderStatus current, OrderStatus intended) => switch ((current, intended)) {
  (Confirmed(), Confirmed()) ||
  (InProgress(), InProgress()) ||
  (ReadyForPickup(), ReadyForPickup()) ||
  (Completed(), Completed()) ||
  (Rejected(), Rejected()) ||
  (Cancelled(), Cancelled()) => true,
  _ => false,
};
