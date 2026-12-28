import 'package:backoffice/widgets/reason_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const desktops = TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux});

  bool onMac() => defaultTargetPlatform == TargetPlatform.macOS;

  Future<void> pressEnterWith(WidgetTester tester, LogicalKeyboardKey modifier) async {
    await tester.sendKeyDownEvent(modifier);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(modifier);
    await tester.pumpAndSettle();
  }

  /// Opens the dialog with a reason typed in; the list gets the reason once the dialog is sent.
  Future<List<String?>> openDialog(WidgetTester tester) async {
    final answers = <String?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => answers.add(await askRejectionReason(context, orderLabel: 'Pansion')),
            child: const Text('Otvori'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Otvori'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Nema mesta.');
    return answers;
  }

  testWidgets('⌘Enter on macOS and Ctrl+Enter on Windows and Linux send the rejection', (tester) async {
    final answers = await openDialog(tester);
    expect(find.byTooltip(onMac() ? 'Odbij nalog (⌘Enter)' : 'Odbij nalog (Ctrl+Enter)'), findsOneWidget);

    await pressEnterWith(tester, onMac() ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft);

    expect(answers, ['Nema mesta.']);
    expect(find.byType(AlertDialog), findsNothing);
  }, variant: desktops);

  testWidgets('the shortcut of the other platform and Enter alone send nothing', (tester) async {
    final answers = await openDialog(tester);

    await pressEnterWith(tester, onMac() ? LogicalKeyboardKey.controlLeft : LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(answers, isEmpty);
    expect(find.byType(AlertDialog), findsOneWidget);
  }, variant: desktops);
}
