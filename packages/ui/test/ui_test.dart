import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';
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

  testWidgets('a failure says why and offers to try again', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: SapaTheme.light(),
        home: Scaffold(
          body: FailureView(
            title: 'Nalozi nisu učitani.',
            cause: const RepositoryException('offline', failure: RepositoryFailure.unreachable),
            onRetry: () => retries++,
          ),
        ),
      ),
    );

    expect(find.text('Nalozi nisu učitani.'), findsOneWidget);
    expect(find.text('Nema veze sa serverom.'), findsOneWidget);
    await tester.tap(find.text('Pokušaj ponovo'));
    expect(retries, 1);
  });

  testWidgets('the badge names the state in the words of the service', (tester) async {
    final walking = InProgress(receivedBy: const UserId('u-walker'), at: DateTime.utc(2026, 12, 23, 9));
    await tester.pumpWidget(
      MaterialApp(
        theme: SapaTheme.light(),
        home: Column(
          children: [
            StatusBadge(status: walking, service: ServiceType.walk),
            StatusBadge(status: walking, service: ServiceType.boarding),
          ],
        ),
      ),
    );

    expect(find.text('U šetnji'), findsOneWidget);
    expect(find.text('U toku'), findsOneWidget);
  });
}
