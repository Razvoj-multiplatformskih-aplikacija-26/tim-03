import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:texts/texts.dart';
import 'package:use_cases/use_cases.dart';

void main() {
  setUpAll(initializeDomainTimeZones);

  test('Serbian plural forms follow the number', () {
    expect(nightsLabel(1), '1 noć');
    expect(nightsLabel(4), '4 noći');
    expect(hoursLabel(21), '21 sat');
    expect(hoursLabel(24), '24 sata');
    expect(hoursLabel(12), '12 sati');
    expect(activeOrdersLabel(1), '1 aktivan nalog');
    expect(activeOrdersLabel(3), '3 aktivna naloga');
    expect(activeOrdersLabel(11), '11 aktivnih naloga');
  });

  test('times are shown in the time of the center, in winter and in summer', () {
    expect(formatDateAndTime(DateTime.utc(2026, 12, 23, 9)), 'sreda, 23. decembar u 10:00');
    expect(formatTime(DateTime.utc(2026, 7, 1, 9)), '11:00');
  });

  test('no connection and a refusal by the server are told apart', () {
    String messageOf(RepositoryFailure failure) => failureMessage(RepositoryException('technical', failure: failure));

    expect(messageOf(RepositoryFailure.unreachable), 'Nema veze sa serverom.');
    expect(messageOf(RepositoryFailure.refused), 'Server nije prihvatio zahtev.');
    expect(messageOf(RepositoryFailure.serverError), 'Greška na serveru.');
    for (final failure in RepositoryFailure.values) {
      expect(messageOf(failure), isNot(contains('technical')));
    }
  });

  test('the message takes its number from the domain error', () {
    expect(
      const CancellationTooLate(notice: Duration(hours: 24)).message,
      'Nalog može da se otkaže najkasnije 24 sata pre početka.',
    );
  });
}
