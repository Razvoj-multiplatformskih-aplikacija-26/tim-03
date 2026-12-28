import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/app.dart';
import 'package:mobile/dependencies.dart';
import 'package:use_cases/use_cases.dart';

// Runs on a device: `flutter test integration_test -d <device>` in apps/mobile. The data is made up and the clock
// stands still, so no server is needed and the time of the day does not matter.

extension on WidgetTester {
  /// Draws frames until [finder] finds something: the test waits for the outcome, not for a fixed time.
  Future<void> waitFor(Finder finder, {Duration timeout = const Duration(seconds: 20)}) async {
    final deadline = DateTime.now().add(timeout);
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(deadline)) throw TestFailure('Did not appear in $timeout: $finder');
      await pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tapWhenShown(Finder finder) async {
    await waitFor(finder);
    await pumpAndSettle();
    await tap(finder);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initializeDomainTimeZones);

  testWidgets('the owner signs in and books boarding, and the order waits for the staff', (tester) async {
    // A Monday at 9:00 in the center.
    final clock = FixedClock(DateTime.utc(2026, 10, 19, 7));
    await tester.pumpWidget(SapaApp(dependencies: AppDependencies.fake(clock: clock, signedIn: false)));

    await tester.waitFor(find.text('Prijavi se'));
    await tester.enterText(find.widgetWithText(TextField, 'Korisničko ime'), 'vlasnik1');
    await tester.enterText(find.widgetWithText(TextField, 'Lozinka'), 'sapa-demo');
    await tester.tapWhenShown(find.text('Prijavi se'));

    // Only Mica's orders: she has no boarding ahead of her.
    await tester.tapWhenShown(find.widgetWithText(ChoiceChip, 'Mica'));
    await tester.pumpAndSettle();
    final stay = find.widgetWithText(Card, 'Pansion');
    expect(stay, findsNothing);

    await tester.tapWhenShown(find.text('Zakaži uslugu'));
    await tester.tapWhenShown(find.byType(DropdownButtonFormField<DateTime>));
    await tester.pumpAndSettle();
    final two = find.text('14:00').hitTestable();
    await tester.scrollUntilVisible(two, 100, scrollable: find.byType(Scrollable).last);
    await tester.tapWhenShown(two);
    await tester.waitFor(find.textContaining('Mica: trenutno'));
    await tester.tapWhenShown(find.text('Pošalji nalog'));

    await tester.waitFor(find.text('Nalog je poslat. Čeka potvrdu osoblja.'));
    await tester.waitFor(stay);
    expect(find.descendant(of: stay, matching: find.text('Na čekanju')), findsOneWidget);
  });
}
