import 'dart:convert';

import 'package:flutter_bepaid/flutter_bepaid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Checkout serialization', () {
    test('serializes to snake_case JSON like the Android SDK', () {
      final data = TokenCheckoutData(
        checkout: Checkout(
          test: true,
          transactionType: TransactionType.payment,
          order: Order(
            amount: 100,
            currency: 'USD',
            description: 'Payment description',
            trackingId: 'merchant_id',
            additionalData: AdditionalData(
              contract: [Contract.recurring, Contract.cardOnFile],
            ),
          ),
          settings: CheckoutSettings(
            returnUrl: 'https://example.com/return',
            autoReturn: 0,
            saveCardPolicy: SaveCardPolicy(customerContract: true),
          ),
        ),
      );

      final json = jsonDecode(jsonEncode(data.toJson())) as Map<String, Object?>;
      final checkout = json['checkout'] as Map<String, Object?>;
      expect(checkout['version'], 2.1);
      expect(checkout['test'], true);
      expect(checkout['transaction_type'], 'payment');
      expect(checkout.containsKey('attempts'), isFalse); // nulls omitted
      final order = checkout['order'] as Map<String, Object?>;
      expect(order['amount'], 100);
      expect(order['currency'], 'USD');
      expect(order['tracking_id'], 'merchant_id');
      final additionalData = order['additional_data'] as Map<String, Object?>;
      expect(additionalData['contract'], ['recurring', 'card_on_file']);
      final settings = checkout['settings'] as Map<String, Object?>;
      expect(settings['return_url'], 'https://example.com/return');
      expect(settings['auto_return'], 0);
      expect(
        (settings['save_card_toggle'] as Map)['customer_contract'],
        true,
      );
    });

    test('custom fields are merged and can override base fields', () {
      final checkout = Checkout(
        transactionType: TransactionType.authorization,
        order: Order(amount: 1, currency: 'BYN', description: 'x')
          ..addCustomField('orderCustomBooleanKey', true),
        settings: CheckoutSettings()
          ..addCustomField('settingsCustomIntKey', 14006),
      )..addCustomField('checkoutCustomStrKey', 'checkoutCustomStrValue');
      final data = TokenCheckoutData(checkout: checkout)
        ..addCustomField('customField', 'custom string');

      final json = data.toJson();
      expect(json['customField'], 'custom string');
      final c = json['checkout'] as Map<String, Object?>;
      expect(c['checkoutCustomStrKey'], 'checkoutCustomStrValue');
      expect((c['order'] as Map)['orderCustomBooleanKey'], true);
      expect((c['settings'] as Map)['settingsCustomIntKey'], 14006);

      // override
      checkout.addCustomField('transaction_type', 'tokenization');
      expect(
        (data.toJson()['checkout'] as Map)['transaction_type'],
        'tokenization',
      );
    });

    test('PaymentRequest serializes credit_card and browser', () {
      final request = PaymentRequest(
        request: PaymentRequestData(
          token: 'tok',
          creditCard: CreditCard(
            number: 'enc-number',
            cvc: 'enc-cvc',
            holder: 'enc-holder',
            expMonth: '01',
            expYear: '2030',
            saveCard: true,
          ),
        ),
      );
      final req = request.toJson()['request'] as Map<String, Object?>;
      expect(req['token'], 'tok');
      expect(req['payment_method'], 'credit_card');
      final card = req['credit_card'] as Map<String, Object?>;
      expect(card['verification_value'], 'enc-cvc');
      expect(card['exp_month'], '01');
      expect(card['save_card'], true);
      expect(req.containsKey('browser'), isFalse);
    });

    test('GooglePayRequest uses camelCase inner keys', () {
      final request = GooglePayRequest(
        token: 'tok',
        apiVersion: 2,
        apiVersionMinor: 0,
        paymentMethodData: {'type': 'CARD'},
      );
      final json = request.toJson();
      expect(json['contract'], false);
      final req = json['request'] as Map<String, Object?>;
      expect(req['apiVersion'], 2);
      expect(req['apiVersionMinor'], 0);
      expect(req['paymentMethodData'], {'type': 'CARD'});
    });
  });

  group('BeGatewayResponse parsing', () {
    test('parses response wrapper with 3DS urls and card token', () {
      final response = BeGatewayResponse.fromJson({
        'response': {
          'status': 'incomplete',
          'message': '3DS required',
          'url': 'https://3ds.example.com',
          'result_url': 'https://result.example.com',
          'token': 'checkout-token',
          'credit_card': {'token': 'card-token'},
        },
      });
      expect(response.status, ResponseStatus.incomplete);
      expect(response.requiresThreeDS, isTrue);
      expect(response.threeDSUrl, 'https://3ds.example.com');
      expect(response.resultUrl, 'https://result.example.com');
      expect(response.paymentToken, 'checkout-token');
      expect(response.cardToken, 'card-token');
    });

    test('parses checkout wrapper', () {
      final response = BeGatewayResponse.fromJson({
        'checkout': {'status': 'successful', 'message': 'ok'},
      });
      expect(response.status, ResponseStatus.success);
      expect(response.isSuccessful, isTrue);
    });

    test('parses bare object and unknown status falls back to error', () {
      final response = BeGatewayResponse.fromJson({
        'status': 'WEIRD',
        'message': 'oops',
      });
      expect(response.status, ResponseStatus.error);
      expect(response.message, 'oops');
    });

    test('null json yields default error response', () {
      final response = BeGatewayResponse.fromJson(null);
      expect(response.status, ResponseStatus.error);
    });
  });

  group('PaymentData parsing', () {
    test('parses checkout with order and status', () {
      final data = PaymentData.fromJson({
        'checkout': {
          'token': 'tok',
          'status': 'incomplete',
          'message': 'waiting',
          'order': {'amount': 100, 'currency': 'USD', 'description': 'd'},
          'google_pay': {
            'gateway_id': 'gw',
            'gateway_merchant_id': 'gm',
            'status': 'active',
          },
        },
      });
      expect(data.checkout.token, 'tok');
      expect(data.checkout.status, ResponseStatus.incomplete);
      expect(data.checkout.order?.amount, 100);
      expect(data.checkout.googlePay?.gatewayId, 'gw');
    });

    test('missing status falls back to error', () {
      final data = PaymentData.fromJson({
        'checkout': {'token': 'tok'},
      });
      expect(data.checkout.status, ResponseStatus.error);
    });
  });

  group('enums', () {
    test('ResponseStatus.fromValue is case-insensitive with fallback', () {
      expect(ResponseStatus.fromValue('SUCCESSFUL'), ResponseStatus.success);
      expect(ResponseStatus.fromValue('time_out'), ResponseStatus.timeOut);
      expect(ResponseStatus.fromValue(null), ResponseStatus.error);
      expect(ResponseStatus.fromValue('nope'), ResponseStatus.error);
    });
  });
}
