import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:use_cases/use_cases.dart';

Map<String, Object?> overTheWire(Map<String, Object?> json) => jsonDecode(jsonEncode(json)) as Map<String, Object?>;

const owner = User(id: UserId('u-owner'), name: 'Ana', role: Role.owner);
const staff = UserId('u-caretaker');
const rex = Pet(
  id: PetId('p-rex'),
  ownerId: UserId('u-owner'),
  name: 'Reks',
  species: Species.dog,
  size: PetSize.large,
);

final at = DateTime.utc(2026, 12, 21, 10);

final order = ServiceOrder(
  id: const OrderId('o-1'),
  ownerId: owner.id,
  petId: rex.id,
  service: ServiceType.boarding,
  period: ServicePeriod.existing(start: DateTime.utc(2026, 12, 28, 9), end: DateTime.utc(2026, 12, 30, 9)),
  createdAt: DateTime.utc(2026, 12, 20, 8, 15),
  note: OrderNote.parse('Boji se grmljavine 🐾').valueOrNull,
  kennelId: const KennelId('k-1'),
  assigneeId: staff,
);

void main() {
  setUpAll(initializeDomainTimeZones);

  test('an order in every state survives the trip through the contract unchanged', () {
    for (final status in <OrderStatus>[
      const Pending(),
      Confirmed(confirmedBy: staff, at: at),
      InProgress(receivedBy: staff, at: at),
      ReadyForPickup(at: at),
      Completed(at: at),
      Rejected(reason: 'Nema mesta.', rejectedBy: staff, at: at),
      Cancelled(reason: 'Promena plana.', cancelledBy: owner.id, at: at),
    ]) {
      final sent = order.copyWith(status: status);
      expect(OrderDto.fromJson(overTheWire(sent.toDto().toJson())).toDomain(), sent);
    }
  });

  test('every service, species, size and role comes back as the same value', () {
    for (final service in ServiceType.values) {
      expect(serviceTypeFromDto(service.toDto()), service);
    }
    for (final species in Species.values) {
      expect(speciesFromDto(species.toDto()), species);
    }
    for (final size in PetSize.values) {
      expect(petSizeFromDto(size.toDto()), size);
    }
    for (final role in Role.values) {
      expect(roleFromDto(role.toDto()), role);
    }
  });

  test('every domain error has a code and comes back as the same error', () {
    final errors = <DomainError>[
      const NoteTooLong(301, max: 300),
      const InvalidStayLength(31, min: 1, max: 30),
      const PeriodInPast(),
      const NotOnHalfHour(),
      const OutsideOpeningHours(),
      const CancellationTooLate(notice: Duration(hours: 24)),
      InvalidTransition(
        from: Rejected(reason: '', rejectedBy: staff, at: at),
        to: Cancelled(reason: '', cancelledBy: owner.id, at: at),
      ),
      const PetAlreadyBooked(),
      const NoKennelAvailable(),
      const StaffNotAvailable(),
      const PetInCenter(),
      const NotAllowed(),
      const NotFound(),
    ];

    for (final error in errors) {
      final problem = ProblemDto.fromJson(overTheWire(error.toProblem().toJson()));
      expect(problem.toDomainError(), error, reason: problem.code);
    }
  });

  test('a code this build does not know is no domain error', () {
    expect(const ProblemDto(status: 422, code: 'from-the-future', title: '').toDomainError(), isNull);
  });

  test('the board and the opening hours survive the trip', () {
    final board = CenterBoard(
      orders: [order],
      pets: {rex.id: rex},
      people: {owner.id: owner},
      kennels: const [Kennel(id: KennelId('k-1'), label: 'A1', size: PetSize.large)],
    );
    expect(BoardDto.fromJson(overTheWire(board.toDto().toJson())).toDomain(), board);

    final hours = OpeningHours({DateTime.monday: const DayHours(open: LocalTime(8, 0), close: LocalTime(20, 30))});
    final read = OpeningHoursDto.fromJson(overTheWire(hours.toDto().toJson())).toDomain();
    expect(read.forWeekday(DateTime.monday), hours.forWeekday(DateTime.monday));
    expect(read.isOpenOn(DateTime.sunday), isFalse);
    expect(read.location.name, centerTimeZone);
  });

  test('a stay over the clock change is sent with its real number of nights', () {
    // Clocks go forward on 29 March 2026, so these two nights last 47 hours.
    final request = OrderRequest(
      owner: owner,
      pet: rex,
      service: ServiceType.boarding,
      period: ServicePeriod.existing(start: DateTime.utc(2026, 3, 28, 9), end: DateTime.utc(2026, 3, 30, 8)),
    );

    expect(request.toDto().nights, 2);
  });
}
