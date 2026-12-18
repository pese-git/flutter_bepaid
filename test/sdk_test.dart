import 'dart:convert';

import 'package:flutter_bepaid/flutter_bepaid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Minimal valid 1024-bit X509 RSA public key is not needed here:
// the facade only encrypts on demand, so we use a generated-in-test key
// from rsa_test infrastructure. For facade tests we reuse a fixed key.
import 'test_key.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  BepaidSettings settings() => BepaidSettings(
        endpoint: 'https://checkout.example.com/api',
        publicKey: testPublicKeyBase64,
        statusPollTimeout: const Duration(milliseconds: 300),
        statusPollInterval: const Duration(milliseconds: 50),
      );

  TokenCheckoutData tokenBody() => TokenCheckoutData(
        checkout: Checkout(
          transactionType: TransactionType.payment,
          order: Order(amount: 100, currency: 'USD', description: 'test'),
          settings: CheckoutSettings(),
        ),
      );

  test('settings validation requires endpoint and key', () {
    expect(() => BepaidSettings(endpoint: '', publicKey: 'k'),
        throwsArgumentError);
    expect(() => BepaidSettings(endpoint: 'e', publicKey: ''),
        throwsArgumentError);
  });

  test('getPaymentToken emits TokenReadyEvent and stores token', () async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({
            'checkout': {'token': 'tok-1'},
          }),
          201,
        ));
    final sdk = BepaidSdk(settings(), httpClient: client);
    final events = <BepaidEvent>[];
    final sub = sdk.events.listen(events.add);

    final data = await sdk.getPaymentToken(tokenBody());
    await Future<void>.delayed(Duration.zero);

    expect(data.checkout.token, 'tok-1');
    expect(sdk.paymentToken, 'tok-1');
    expect(events.whereType<TokenReadyEvent>().single.token, 'tok-1');
    await sub.cancel();
    sdk.dispose();
  });

  test('successful payment emits PaymentFinishedEvent', () async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({
            'response': {
              'status': 'successful',
              'message': 'paid',
              'credit_card': {'token': 'saved-card'},
            },
          }),
          200,
        ));
    final sdk = BepaidSdk(settings(), httpClient: client);
    final events = <BepaidEvent>[];
    final sub = sdk.events.listen(events.add);
    sdk.setCheckoutToken('tok-1');

    final response = await sdk.payWithCard(PaymentRequest(
      request: PaymentRequestData(token: 'tok-1'),
    ));
    await Future<void>.delayed(Duration.zero);

    expect(response.isSuccessful, isTrue);
    final event = events.whereType<PaymentFinishedEvent>().single;
    expect(event.response.status, ResponseStatus.success);
    expect(event.cardToken, 'saved-card');
    expect(sdk.paymentToken, isNull); // session reset
    await sub.cancel();
    sdk.dispose();
  });

  test('3DS response is returned without finishing when waitForThreeDS',
      () async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({
            'response': {
              'status': 'incomplete',
              'url': 'https://3ds',
              'result_url': 'https://result',
            },
          }),
          200,
        ));
    final sdk = BepaidSdk(settings(), httpClient: client);
    final events = <BepaidEvent>[];
    final sub = sdk.events.listen(events.add);
    sdk.setCheckoutToken('tok-1');

    final response = await sdk.payWithCard(PaymentRequest(
      request: PaymentRequestData(token: 'tok-1'),
    ));
    await Future<void>.delayed(Duration.zero);

    expect(response.requiresThreeDS, isTrue);
    expect(events.whereType<PaymentFinishedEvent>(), isEmpty);
    await sub.cancel();
    sdk.dispose();
  });

  test('checkPaymentStatus polls until success', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      final status = calls < 3 ? 'incomplete' : 'successful';
      return http.Response(
        jsonEncode({
          'checkout': {'token': 'tok-1', 'status': status},
        }),
        200,
      );
    });
    final sdk = BepaidSdk(settings(), httpClient: client);
    sdk.setCheckoutToken('tok-1');

    final response = await sdk.checkPaymentStatus();

    expect(calls, 3);
    expect(response.status, ResponseStatus.success);
    sdk.dispose();
  });

  test('checkPaymentStatus times out', () async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({
            'checkout': {'token': 'tok-1', 'status': 'incomplete'},
          }),
          200,
        ));
    final sdk = BepaidSdk(settings(), httpClient: client);
    sdk.setCheckoutToken('tok-1');

    final response = await sdk.checkPaymentStatus();

    expect(response.status, ResponseStatus.timeOut);
    sdk.dispose();
  });

  test('checkPaymentStatus retries through transient network errors',
      () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (calls == 1) throw Exception('connection reset');
      final status = calls < 3 ? 'incomplete' : 'successful';
      return http.Response(
        jsonEncode({
          'checkout': {'token': 'tok-1', 'status': status},
        }),
        200,
      );
    });
    final sdk = BepaidSdk(settings(), httpClient: client);
    final events = <BepaidEvent>[];
    final sub = sdk.events.listen(events.add);
    sdk.setCheckoutToken('tok-1');

    final response = await sdk.checkPaymentStatus();
    await Future<void>.delayed(Duration.zero);

    expect(calls, 3);
    expect(response.status, ResponseStatus.success);
    // No premature error event from the failed first attempt.
    final event = events.whereType<PaymentFinishedEvent>().single;
    expect(event.response.status, ResponseStatus.success);
    await sub.cancel();
    sdk.dispose();
  });

  test('checkPaymentStatus returns error after persistent network failures',
      () async {
    final client =
        MockClient((request) async => throw Exception('no network'));
    final sdk = BepaidSdk(settings(), httpClient: client);
    final events = <BepaidEvent>[];
    final sub = sdk.events.listen(events.add);
    sdk.setCheckoutToken('tok-1');

    final response = await sdk.checkPaymentStatus();
    await Future<void>.delayed(Duration.zero);

    expect(response.status, ResponseStatus.error);
    expect(response.message, contains('no network'));
    // Exactly one finished event, emitted at the end of polling.
    expect(events.whereType<PaymentFinishedEvent>().single.response.status,
        ResponseStatus.error);
    await sub.cancel();
    sdk.dispose();
  });

  test('checkPaymentStatus keeps last gateway error on timeout', () async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({
            'response': {'status': 'error', 'message': 'gateway exploded'},
          }),
          500,
        ));
    final sdk = BepaidSdk(settings(), httpClient: client);
    sdk.setCheckoutToken('tok-1');

    final response = await sdk.checkPaymentStatus();

    expect(response.status, ResponseStatus.error);
    expect(response.message, 'gateway exploded');
    sdk.dispose();
  });

  test('gateway error emits PaymentFinishedEvent and rethrows', () async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({
            'response': {'status': 'error', 'message': 'declined'},
          }),
          422,
        ));
    final sdk = BepaidSdk(settings(), httpClient: client);
    final events = <BepaidEvent>[];
    final sub = sdk.events.listen(events.add);

    await expectLater(
      sdk.getPaymentToken(tokenBody()),
      throwsA(isA<BeGatewayApiErrorResponse>()),
    );
    await Future<void>.delayed(Duration.zero);

    final event = events.whereType<PaymentFinishedEvent>().single;
    expect(event.response.status, ResponseStatus.error);
    expect(event.cardToken, isNull);
    await sub.cancel();
    sdk.dispose();
  });
}
