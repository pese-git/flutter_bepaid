import 'package:flutter/material.dart';

import '../models/checkout.dart';
import '../models/enums.dart';
import '../models/responses.dart';
import '../sdk.dart';
import 'browser_info.dart';
import 'card_form.dart';
import 'three_ds_page.dart';

/// Runs the full card payment flow after the checkout token is ready:
///
/// 1. shows [CardForm] (in a modal bottom sheet by default);
/// 2. sends card data via [BepaidSdk.payWithCard];
/// 3. if 3-D Secure is required, opens [ThreeDSPage] and then
///    polls the payment status via [BepaidSdk.checkPaymentStatus];
/// 4. returns the final [BeGatewayResponse], or null if the user
///    dismissed the form.
///
/// Replacement of the native `CheckoutActivity` flow.
Future<BeGatewayResponse?> runCardPaymentFlow(
  BuildContext context, {
  required BepaidSdk sdk,
  required String paymentToken,
  bool showSaveCardToggle = false,
  CardFormLabels labels = const CardFormLabels(),
  String threeDSTitle = '3-D Secure',
  BrowserInfo? browserInfo,
}) async {
  final formResult = await showModalBottomSheet<CardFormResult>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 24,
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
      ),
      child: CardForm(
        settings: sdk.settings,
        labels: labels,
        showSaveCardToggle: showSaveCardToggle,
        onSubmit: (result) => Navigator.of(sheetContext).pop(result),
      ),
    ),
  );
  if (formResult == null || !context.mounted) return null;

  final response = await sdk.payWithCard(PaymentRequest(
    request: PaymentRequestData(
      token: paymentToken,
      creditCard: formResult.toCreditCard(),
      browserInfo: browserInfo ?? browserInfoFromContext(context),
    ),
  ));

  if (response.requiresThreeDS && context.mounted) {
    final outcome = await ThreeDSPage.show(
      context,
      threeDSUrl: response.threeDSUrl!,
      resultUrl: response.resultUrl!,
      title: threeDSTitle,
    );
    if (outcome == ThreeDSOutcome.canceled) {
      return BeGatewayResponse(
        status: ResponseStatus.canceled,
        message: '3-D Secure was canceled by the user',
      );
    }
    return sdk.checkPaymentStatus(token: paymentToken);
  }
  return response;
}
