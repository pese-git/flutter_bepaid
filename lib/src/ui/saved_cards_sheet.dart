import 'package:flutter/material.dart';

import '../models/checkout.dart';
import '../models/enums.dart';
import '../models/responses.dart';
import '../sdk.dart';
import '../storage/saved_cards.dart';
import 'browser_info.dart';
import 'payment_flow.dart';
import 'three_ds_page.dart';

/// Localizable labels of the saved cards sheet.
class SavedCardsLabels {
  const SavedCardsLabels({
    this.title = 'Saved cards',
    this.empty = 'No saved cards',
    this.cvc = 'Security code',
    this.pay = 'Pay',
    this.delete = 'Delete card',
  });

  final String title;
  final String empty;
  final String cvc;
  final String pay;
  final String delete;
}

/// Bottom sheet with saved cards; returns the card chosen by the user.
///
/// Flutter replacement of `SaveCardActivity` list UI.
Future<SavedCard?> showSavedCardsSheet(
  BuildContext context, {
  required SavedCardStorage storage,
  SavedCardsLabels labels = const SavedCardsLabels(),
}) {
  return showModalBottomSheet<SavedCard>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SavedCardsSheet(storage: storage, labels: labels),
  );
}

class _SavedCardsSheet extends StatefulWidget {
  const _SavedCardsSheet({required this.storage, required this.labels});

  final SavedCardStorage storage;
  final SavedCardsLabels labels;

  @override
  State<_SavedCardsSheet> createState() => _SavedCardsSheetState();
}

class _SavedCardsSheetState extends State<_SavedCardsSheet> {
  late Future<List<SavedCard>> _cards = widget.storage.load();

  Future<void> _delete(SavedCard card) async {
    await widget.storage.remove(card.token);
    if (!mounted) return;
    setState(() => _cards = widget.storage.load());
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<List<SavedCard>>(
          future: _cards,
          builder: (context, snapshot) {
            final cards = snapshot.data ?? const <SavedCard>[];
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.labels.title,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (snapshot.connectionState != ConnectionState.done)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (cards.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(child: Text(widget.labels.empty)),
                  )
                else
                  ...cards.map((card) => ListTile(
                        leading: Text(
                          card.cardType.cardName.toUpperCase(),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        title: Text('•••• ${card.last4 ?? ''}'),
                        onTap: () => Navigator.of(context).pop(card),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: widget.labels.delete,
                          onPressed: () => _delete(card),
                        ),
                      )),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Pays with a saved card token: runs `POST payments`, handles
/// 3-D Secure and status polling. Port of the `SaveCardActivity` flow.
///
/// For brands that require a security code, [cvc] should be provided;
/// Maestro-like cards can pass null.
///
/// When [browserInfo] is omitted, it is built from [context] via
/// [browserInfoFromContext] (required by the gateway for 3-D Secure),
/// like in [runCardPaymentFlow].
Future<BeGatewayResponse> payWithSavedCard(
  BuildContext context, {
  required BepaidSdk sdk,
  required String paymentToken,
  required SavedCard card,
  String? cvc,
  String threeDSTitle = '3-D Secure',
  BrowserInfo? browserInfo,
}) async {
  final response = await sdk.payWithCard(PaymentRequest(
    request: PaymentRequestData(
      token: paymentToken,
      creditCard: CreditCard(
        token: card.token,
        cvc: cvc == null || cvc.isEmpty ? null : cvc,
      ),
      browserInfo: browserInfo ??
          (context.mounted ? browserInfoFromContext(context) : null),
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
