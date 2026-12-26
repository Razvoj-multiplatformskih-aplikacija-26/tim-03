import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';
import 'package:use_cases/use_cases.dart';

void main() {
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
