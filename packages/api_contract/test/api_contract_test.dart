import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:test/test.dart';

Map<String, Object?> overTheWire(Map<String, Object?> json) => jsonDecode(jsonEncode(json)) as Map<String, Object?>;

const orderJson = <String, Object?>{
  'id': 'o-1',
  'ownerId': 'u-owner',
  'petId': 'p-rex',
  'service': 'grooming',
  'period': {'start': '2026-12-28T09:00:00.000Z', 'end': '2026-12-28T11:00:00.000Z'},
  'status': {'kind': 'pending'},
  'createdAt': '2026-12-20T08:15:00.000Z',
};

void main() {
  test('an order is read from JSON and written back the same', () {
    expect(overTheWire(OrderDto.fromJson(orderJson).toJson()), orderJson);
  });

  test('an older client reads an order that carries a field it does not know yet', () {
    final order = OrderDto.fromJson({...orderJson, 'price': 2500});

    expect(order.id, 'o-1');
    expect(order.status.kind, OrderStatusDto.pending);
    expect(order.period.start, DateTime.utc(2026, 12, 28, 9));
  });

  test('a missing field and a field of the wrong type are refused', () {
    expect(() => OrderDto.fromJson({...orderJson}..remove('petId')), throwsFormatException);
    expect(() => OrderDto.fromJson({...orderJson, 'petId': 7}), throwsFormatException);
  });

  test('a time without a time zone is refused', () {
    expect(() => OrderDto.fromJson({...orderJson, 'createdAt': '2026-12-20T08:15:00'}), throwsFormatException);
  });

  test('a problem carries the numbers and the states behind the refusal', () {
    const problem = ProblemDto(
      status: 409,
      code: ErrorCodes.invalidTransition,
      title: 'Invalid transition',
      min: 1,
      from: OrderStatusDto(kind: OrderStatusDto.pending),
    );

    final read = ProblemDto.fromJson(overTheWire(problem.toJson()));

    expect((read.status, read.code, read.min, read.max), (409, ErrorCodes.invalidTransition, 1, null));
    expect(read.from?.kind, OrderStatusDto.pending);
    expect(read.to, isNull);
  });
}
