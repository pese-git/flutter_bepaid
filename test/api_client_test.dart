import 'dart:convert';

import 'package:flutter_bepaid/flutter_bepaid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const endpoint = 'https://checkout.example.com/ctp/api';
  const publicKey = 'test-public-key';

  TokenCheckoutData tokenBody() => TokenCheckoutData(
        checkout: Checkout(
          transactionType: TransactionType.payment,
          order: Order(amount: 100, currency: 'USD', description: 'test'),
          settings: CheckoutSettings(),
        ),
      );

  test('getPaymentToken sends correct request and parses token', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'checkout': {'token': 'checkout-token', 'redirect_url': 'https://r'},
        }),
        201,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = BeGatewayApiClient(
      endpoint: endpoint,
      publicKey: publicKey,
      httpClient: client,
    );

    final data = await api.getPaymentToken(tokenBody());

    expect(captured.method, 'POST');
    expect(captured.url.toString(), '$endpoint/checkouts');
    expect(captured.headers['Authorization'], 'Bearer $publicKey');
    expect(captured.headers['X-Api-Version'], '2');
    expect(captured.headers['Content-Type'], contains('application/json'));
    final body = jsonDecode(captured.body) as Map<String, Object?>;
    expect((body['checkout'] as Map)['transaction_type'], 'payment');
    expect(data.checkout.token, 'checkout-token');
    expect(data.checkout.redirectUrl, 'https://r');
  });

  test('payWithCard parses 3DS response', () async {
    final client = MockClient((request) async {
      expect(request.url.path, endsWith('/payments'));
      return http.Response(
        jsonEncode({
          'response': {
            'status': 'incomplete',
            'url': 'https://3ds',
            'result_url': 'https://result',
          },
        }),
        200,
      );
    });
    final api = BeGatewayApiClient(
        endpoint: endpoint, publicKey: publicKey, httpClient: client);

    final response = await api.payWithCard(PaymentRequest(
      request: PaymentRequestData(token: 'tok'),
    ));
    expect(response.requiresThreeDS, isTrue);
    expect(response.threeDSUrl, 'https://3ds');
  });

  test('error response is parsed into BeGatewayApiErrorResponse', () async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({
            'response': {'status': 'error', 'message': 'Invalid params'},
          }),
          422,
        ));
    final api = BeGatewayApiClient(
        endpoint: endpoint, publicKey: publicKey, httpClient: client);

    await expectLater(
      api.getPaymentToken(tokenBody()),
      throwsA(isA<BeGatewayApiErrorResponse>()
          .having((e) => e.statusCode, 'statusCode', 422)
          .having((e) => e.response.message, 'message', 'Invalid params')
          .having((e) => e.response.status, 'status', ResponseStatus.error)),
    );
  });

  test('network failure throws BeGatewayApiException', () async {
    final client = MockClient((request) async => throw Exception('offline'));
    final api = BeGatewayApiClient(
        endpoint: endpoint, publicKey: publicKey, httpClient: client);

    await expectLater(
      api.getPaymentToken(tokenBody()),
      throwsA(isA<BeGatewayApiException>()),
    );
  });

  test('getPaymentData parses status', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, endsWith('/checkouts/tok'));
      return http.Response(
        jsonEncode({
          'checkout': {'token': 'tok', 'status': 'successful'},
        }),
        200,
      );
    });
    final api = BeGatewayApiClient(
        endpoint: endpoint, publicKey: publicKey, httpClient: client);

    final data = await api.getPaymentData('tok');
    expect(data.checkout.status, ResponseStatus.success);
  });
}
