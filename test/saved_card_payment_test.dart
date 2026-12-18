import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bepaid/flutter_bepaid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_key.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  BepaidSdk buildSdk(MockClient client) => BepaidSdk(
        BepaidSettings(
          endpoint: 'https://checkout.example.com/api',
          publicKey: testPublicKeyBase64,
        ),
        httpClient: client,
      );

  testWidgets('payWithSavedCard adds default browser info from context',
      (tester) async {
    Map<String, Object?>? captured;
    final client = MockClient((request) async {
      captured = jsonDecode(request.body) as Map<String, Object?>;
      return http.Response(
        jsonEncode({
          'response': {'status': 'successful', 'message': 'paid'},
        }),
        200,
      );
    });
    final sdk = buildSdk(client);

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () => payWithSavedCard(
            context,
            sdk: sdk,
            paymentToken: 'tok-1',
            card: const SavedCard(
                token: 'card-token', brand: 'visa', last4: '1111'),
          ),
          child: const Text('pay'),
        ),
      ),
    ));
    await tester.tap(find.text('pay'));
    await tester.pumpAndSettle();

    final request = captured!['request'] as Map<String, Object?>;
    final browser = request['browser'] as Map<String, Object?>?;
    expect(browser, isNotNull);
    expect(browser!['user_agent'], isNotEmpty);
    expect(browser['screen_width'], isA<int>());
    expect(browser['accept_header'], isNotEmpty);
    expect(
      (request['credit_card'] as Map<String, Object?>)['token'],
      'card-token',
    );
    sdk.dispose();
  });

  testWidgets('payWithSavedCard keeps explicitly passed browser info',
      (tester) async {
    Map<String, Object?>? captured;
    final client = MockClient((request) async {
      captured = jsonDecode(request.body) as Map<String, Object?>;
      return http.Response(
        jsonEncode({
          'response': {'status': 'successful', 'message': 'paid'},
        }),
        200,
      );
    });
    final sdk = buildSdk(client);
    final custom = BrowserInfo(
      acceptHeader: 'text/html',
      screenWidth: 100,
      screenHeight: 200,
      screenColorDepth: 32,
      windowWidth: 100,
      windowHeight: 200,
      language: 'be',
      javaEnabled: false,
      userAgent: 'custom-agent',
      timeZone: -180,
      timeZoneName: 'MSK',
    );

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () => payWithSavedCard(
            context,
            sdk: sdk,
            paymentToken: 'tok-1',
            card: const SavedCard(
                token: 'card-token', brand: 'visa', last4: '1111'),
            browserInfo: custom,
          ),
          child: const Text('pay'),
        ),
      ),
    ));
    await tester.tap(find.text('pay'));
    await tester.pumpAndSettle();

    final browser = (captured!['request']
        as Map<String, Object?>)['browser'] as Map<String, Object?>;
    expect(browser['user_agent'], 'custom-agent');
    expect(browser['language'], 'be');
    sdk.dispose();
  });
}