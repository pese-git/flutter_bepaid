import 'package:flutter/material.dart';
import 'package:flutter_bepaid/flutter_bepaid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_key.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          )),
        ),
      );

  BepaidSettings settings({
    bool number = true,
    bool holder = true,
    bool date = true,
    bool cvc = true,
  }) =>
      BepaidSettings(
        endpoint: 'https://example.com',
        publicKey: testPublicKeyBase64,
        isCardNumberFieldVisible: number,
        isCardHolderFieldVisible: holder,
        isCardDateFieldVisible: date,
        isCardCVCFieldVisible: cvc,
      );

  Future<void> fillForm(WidgetTester tester) async {
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Card number'), '4111111111111111');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Name on card'), 'IVAN IVANOV');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Expiration date'), '1230');
    await tester.enterText(find.widgetWithText(TextFormField, 'CVV'), '123');
    await tester.pump();
  }

  testWidgets('masks card number and expiry while typing', (tester) async {
    await tester.pumpWidget(wrap(CardForm(onSubmit: (_) {})));

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Card number'), '4111111111111111');
    await tester.pump();
    expect(find.text('4111 1111 1111 1111'), findsOneWidget);
    expect(find.text('VISA'), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Expiration date'), '1230');
    await tester.pump();
    expect(find.text('12/30'), findsOneWidget);
  });

  testWidgets('amex changes grouping and CVC label', (tester) async {
    await tester.pumpWidget(wrap(CardForm(onSubmit: (_) {})));

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Card number'), '378282246310005');
    await tester.pump();
    expect(find.text('3782 822463 10005'), findsOneWidget);
    expect(find.text('AMEX'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'CID'), findsOneWidget);
  });

  testWidgets('submits valid data', (tester) async {
    CardFormResult? result;
    await tester.pumpWidget(wrap(CardForm(
      onSubmit: (r) => result = r,
      showSaveCardToggle: true,
    )));

    await fillForm(tester);
    await tester.tap(find.text('Save card'));
    await tester.pump();
    await tester.tap(find.text('Pay'));
    await tester.pump();

    expect(result, isNotNull);
    expect(result!.number, '4111111111111111');
    expect(result!.holder, 'IVAN IVANOV');
    expect(result!.expMonth, '12');
    expect(result!.expYear, '2030');
    expect(result!.cvc, '123');
    expect(result!.saveCard, isTrue);
  });

  testWidgets('shows validation errors for invalid input', (tester) async {
    CardFormResult? result;
    await tester.pumpWidget(wrap(CardForm(onSubmit: (r) => result = r)));

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Card number'), '4111111111111112');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Expiration date'), '1330');
    await tester.pump();
    await tester.tap(find.text('Pay'));
    await tester.pump();

    expect(result, isNull);
    expect(find.text('Card number is invalid'), findsOneWidget);
    expect(find.text('Name on card is required'), findsOneWidget);
    expect(find.text('CVV is required'), findsOneWidget);
  });

  testWidgets('respects field visibility settings', (tester) async {
    await tester.pumpWidget(wrap(CardForm(
      settings: settings(holder: false, cvc: false),
      onSubmit: (_) {},
    )));

    expect(find.widgetWithText(TextFormField, 'Card number'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Expiration date'),
        findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Name on card'), findsNothing);
    expect(find.widgetWithText(TextFormField, 'CVV'), findsNothing);
  });

  testWidgets('hidden holder/cvc are not required for submit', (tester) async {
    CardFormResult? result;
    await tester.pumpWidget(wrap(CardForm(
      settings: settings(holder: false, cvc: false),
      onSubmit: (r) => result = r,
    )));

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Card number'), '4111111111111111');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Expiration date'), '1230');
    await tester.pump();
    await tester.tap(find.text('Pay'));
    await tester.pump();

    expect(result, isNotNull);
    expect(result!.cvc, isNull);
  });

  testWidgets('processing state disables submit', (tester) async {
    await tester.pumpWidget(wrap(CardForm(
      onSubmit: (_) {},
      isProcessing: true,
    )));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
