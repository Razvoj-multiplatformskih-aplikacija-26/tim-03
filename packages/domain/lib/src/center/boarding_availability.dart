import 'package:meta/meta.dart';

import '../availability.dart';
import '../order/service_order.dart';
import '../order/service_period.dart';
import '../pet/pet.dart';
import 'kennel.dart';

/// How many kennels a pet of each size could get for the whole [period]. The numbers overlap: a small pet also
/// fits into a larger kennel. A pending order holds no kennel yet, so it is not counted.
@immutable
final class BoardingAvailability {
  const BoardingAvailability({required this.period, required this._freeBySize});

  factory BoardingAvailability.of({
    required List<Kennel> kennels,
    required List<ServiceOrder> orders,
    required ServicePeriod period,
  }) => BoardingAvailability(
    period: period,
    freeBySize: {
      for (final size in PetSize.values)
        size: freeKennelsFor(kennels: kennels, orders: orders, period: period, petSize: size).length,
    },
  );

  final ServicePeriod period;
  final Map<PetSize, int> _freeBySize;

  int freeFor(PetSize size) => _freeBySize[size] ?? 0;

  @override
  bool operator ==(Object other) =>
      other is BoardingAvailability &&
      other.period == period &&
      PetSize.values.every((size) => other.freeFor(size) == freeFor(size));

  @override
  int get hashCode => Object.hash(period, Object.hashAll(PetSize.values.map(freeFor)));

  @override
  String toString() => 'BoardingAvailability($period, $_freeBySize)';
}
