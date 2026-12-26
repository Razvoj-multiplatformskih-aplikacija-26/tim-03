import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

@immutable
class StatusTone {
  const StatusTone(this.background, this.foreground);

  StatusTone.fromTokens(StatusToneTokens tokens) : this(Color(tokens.background), Color(tokens.foreground));

  final Color background;
  final Color foreground;

  static StatusTone lerp(StatusTone a, StatusTone b, double t) =>
      StatusTone(Color.lerp(a.background, b.background, t)!, Color.lerp(a.foreground, b.foreground, t)!);
}

@immutable
class OrderStatusColors extends ThemeExtension<OrderStatusColors> {
  const OrderStatusColors({
    required this.pending,
    required this.confirmed,
    required this.inProgress,
    required this.readyForPickup,
    required this.completed,
    required this.rejected,
    required this.cancelled,
  });

  final StatusTone pending;
  final StatusTone confirmed;
  final StatusTone inProgress;
  final StatusTone readyForPickup;
  final StatusTone completed;
  final StatusTone rejected;
  final StatusTone cancelled;

  factory OrderStatusColors.fromTokens(StatusColorTokens tokens) => OrderStatusColors(
    pending: StatusTone.fromTokens(tokens.pending),
    confirmed: StatusTone.fromTokens(tokens.confirmed),
    inProgress: StatusTone.fromTokens(tokens.inProgress),
    readyForPickup: StatusTone.fromTokens(tokens.readyForPickup),
    completed: StatusTone.fromTokens(tokens.completed),
    rejected: StatusTone.fromTokens(tokens.rejected),
    cancelled: StatusTone.fromTokens(tokens.cancelled),
  );

  static final light = OrderStatusColors.fromTokens(StatusColorTokens.light);
  static final dark = OrderStatusColors.fromTokens(StatusColorTokens.dark);

  @override
  OrderStatusColors copyWith({
    StatusTone? pending,
    StatusTone? confirmed,
    StatusTone? inProgress,
    StatusTone? readyForPickup,
    StatusTone? completed,
    StatusTone? rejected,
    StatusTone? cancelled,
  }) {
    return OrderStatusColors(
      pending: pending ?? this.pending,
      confirmed: confirmed ?? this.confirmed,
      inProgress: inProgress ?? this.inProgress,
      readyForPickup: readyForPickup ?? this.readyForPickup,
      completed: completed ?? this.completed,
      rejected: rejected ?? this.rejected,
      cancelled: cancelled ?? this.cancelled,
    );
  }

  @override
  OrderStatusColors lerp(OrderStatusColors? other, double t) {
    if (other == null) return this;
    return OrderStatusColors(
      pending: StatusTone.lerp(pending, other.pending, t),
      confirmed: StatusTone.lerp(confirmed, other.confirmed, t),
      inProgress: StatusTone.lerp(inProgress, other.inProgress, t),
      readyForPickup: StatusTone.lerp(readyForPickup, other.readyForPickup, t),
      completed: StatusTone.lerp(completed, other.completed, t),
      rejected: StatusTone.lerp(rejected, other.rejected, t),
      cancelled: StatusTone.lerp(cancelled, other.cancelled, t),
    );
  }
}

extension OrderStatusColorsX on ThemeData {
  OrderStatusColors get statusColors => extension<OrderStatusColors>() ?? OrderStatusColors.light;
}
