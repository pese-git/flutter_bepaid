import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bepaid/flutter_bepaid.dart';

/// Public demo store keys from begateway-android-sdk (TestData.kt).
const _publicStoreKey =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAvextn45qf3NiNzqBYXMv'
    'caSFlgoYE/LDuDDHtNNM4iWJP7BvjBkPcZu9zAfo5IiMxl660r+1E4PYWwr0iKSQ'
    '8+7C/WcSYwP8WlQVZH+2KtPmJgkPcBovz3/aZrQpj6krcKLklihg3Vs++TtXAbpC'
    'CbhIq0DJ3T+khttBqTGD+2x2vOC68xPgMwvnwQinfhaHEQNbtEcWWXPw9LYuOTuC'
    'wKlqijAEds4LgKSisubqrkRw/HbAKVfa659l5DJ8QuXctjp3Ic+7P2TC+d+rcfyl'
    'xKw9c61ykHS1ggI/N+/KmEDVJv1wHvdy7dnT0D/PhArnCB37ZDAYErv/NMADz2/L'
    'uQIDAQAB';
const _publicStoreKey3ds =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAxiq93sRjfWUiS/OE2ZPf'
    'MSAeRZFGpVVetqkwQveG0reIiGnCl4RPJGMH1ng3y3ekhTxO1Ze+ln3sCK0LJ/MPr'
    'R1lzKN9QbY4F3l/gmj/XLUseOPFtayxvQaC+lrYcnZbTFhqxB6I1MSF/3oeTqbjJ'
    'vUE9KEDmGsZ57y0+ivbRo9QJs63zoKaUDpQSKexibSMu07nm78DOORvd0AJa/b5Z'
    'F+6zWFolVBmzuIgGDpCWG+Gt4+LSw9yiH0/43gieFr2rDKbb7e7JQpnyGEDT+IRP'
    '9uKCmlRoV1kHcVyHoNbC0Q9kV8jPW2K5rKuj80auV3I2dgjJEsvxMuHQOr4aoMAg'
    'QIDAQAB';
const _defaultEndpoint = 'https://checkout.bepaid.by/ctp/api/';

void main() {
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'flutter_bepaid example',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const PaymentPage(),
    );
  }
}

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final _endpointController = TextEditingController(text: _defaultEndpoint);
  final _amountController = TextEditingController(text: '100');
  final _currencyController = TextEditingController(text: 'USD');
  final _descriptionController =
      TextEditingController(text: 'Test payment from flutter_bepaid');

  bool _use3dsKey = true;
  bool _testMode = true;
  bool _saveCardToggle = true;
  bool _busy = false;

  String? _token;
  final List<String> _log = [];
  StreamSubscription<BepaidEvent>? _eventsSub;
  BepaidSdk? _sdk;

  BepaidSdk _buildSdk() {
    _eventsSub?.cancel();
    _sdk?.dispose();
    final sdk = BepaidSdk(BepaidSettings(
      endpoint: _endpointController.text.trim(),
      publicKey: _use3dsKey ? _publicStoreKey3ds : _publicStoreKey,
      isDebugMode: true,
    ));
    _eventsSub = sdk.events.listen((event) {
      switch (event) {
        case TokenReadyEvent(:final token):
          _addLog('onTokenReady: $token');
        case PaymentFinishedEvent(:final response, :final cardToken):
          _addLog('onPaymentFinished: ${response.status.value}'
              ' — ${response.message}'
              '${response.threeDSUrl != null ? '\n  3DS url: ${response.threeDSUrl}' : ''}'
              '${response.resultUrl != null ? '\n  result url: ${response.resultUrl}' : ''}'
              '${cardToken != null ? '; card token: $cardToken' : ''}');
      }
    });
    _sdk = sdk;
    return sdk;
  }

  void _addLog(String message) {
    if (!mounted) return;
    setState(() => _log.insert(
        0, '${TimeOfDay.now().format(context)}  $message'));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on BeGatewayApiErrorResponse catch (e) {
      _addLog('Gateway error ${e.statusCode}: ${e.response.message}');
    } catch (e) {
      _addLog('Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _getTokenAndPay() => _run(() async {
        final sdk = _buildSdk();
        final data = await sdk.getPaymentToken(_checkoutRequest());
        if (!mounted) return;
        setState(() => _token = data.checkout.token);
        final response = await runCardPaymentFlow(
          context,
          sdk: sdk,
          paymentToken: data.checkout.token,
          showSaveCardToggle: _saveCardToggle,
        );
        if (response == null) {
          _addLog('Card form dismissed');
        }
      });

  Future<void> _payWithSavedCard() => _run(() async {
        final sdk = _sdk ?? _buildSdk();
        final token = _token;
        if (token == null) {
          _addLog('Get a payment token first');
          return;
        }
        final card = await showSavedCardsSheet(
          context,
          storage: sdk.savedCardStorage,
        );
        if (card == null || !mounted) return;
        _addLog('Paying with saved card •••• ${card.last4}');
        await payWithSavedCard(
          context,
          sdk: sdk,
          paymentToken: token,
          card: card,
        );
      });

  TokenCheckoutData _checkoutRequest() => TokenCheckoutData(
        checkout: Checkout(
          test: _testMode,
          transactionType: TransactionType.payment,
          order: Order(
            amount: int.tryParse(_amountController.text) ?? 100,
            currency: _currencyController.text.trim(),
            description: _descriptionController.text.trim(),
            trackingId: 'flutter_bepaid_example',
          ),
          settings: CheckoutSettings(
            returnUrl: 'https://bepaid.by',
            autoReturn: 0,
            language: Language.english,
            customerFields: CustomerFields(
              visible: [VisibleField.firstName, VisibleField.lastName],
            ),
            saveCardPolicy: SaveCardPolicy(customerContract: _saveCardToggle),
          ),
          customer: Customer(
            firstName: 'IVAN',
            lastName: 'IVANOV',
            email: 'ivan@example.com',
            ip: '127.0.0.1',
          ),
        ),
      );

  @override
  void dispose() {
    _eventsSub?.cancel();
    _sdk?.dispose();
    _endpointController.dispose();
    _amountController.dispose();
    _currencyController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('flutter_bepaid example')),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _endpointController,
              decoration: const InputDecoration(labelText: 'Endpoint'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    decoration: const InputDecoration(
                        labelText: 'Amount (minor units)'),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 100,
                  child: TextField(
                    controller: _currencyController,
                    decoration:
                        const InputDecoration(labelText: 'Currency'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              decoration:
                  const InputDecoration(labelText: 'Description'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('3-D Secure store key'),
              subtitle: const Text('Demo keys from begateway-android-sdk'),
              value: _use3dsKey,
              onChanged: (v) => setState(() => _use3dsKey = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Test mode'),
              value: _testMode,
              onChanged: (v) => setState(() => _testMode = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Save card toggle'),
              value: _saveCardToggle,
              onChanged: (v) => setState(() => _saveCardToggle = v),
            ),
            const SizedBox(height: 8),
            if (_busy)
              const Center(child: CircularProgressIndicator())
            else ...[
              FilledButton(
                onPressed: _getTokenAndPay,
                child: const Text('Get token & pay with card'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _payWithSavedCard,
                child: const Text('Pay with saved card'),
              ),
            ],
            if (_token != null) ...[
              const SizedBox(height: 12),
              SelectableText('Token: $_token',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 16),
            Text('Event log', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            // Visible in `adb shell uiautomator dump` for UI automation.
            Semantics(
              container: true,
              label: _log.isEmpty ? 'log: empty' : 'log: ${_log.first}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in _log)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(entry,
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Test cards:\n'
              '• 4200000000000000 — success (3DS off key)\n'
              '• 4005550000000019 — declined (3DS off key)\n'
              '• 4012001037141112 — 3DS challenge (3DS on key)\n'
              'CVC 123, any future expiry, IVAN IVANOV',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
