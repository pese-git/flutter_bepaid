import 'additional_fields.dart';
import 'checkout.dart';

/// Body of `POST google_pay/payment`.
///
/// Port of `GPaymentRequest`/`GRequest` from the Android SDK:
/// the payment method data comes from the Google Pay response.
/// Note: inner request keys are camelCase, matching the gateway API.
class GooglePayRequest with AdditionalFields {
  GooglePayRequest({
    required this.token,
    required this.apiVersion,
    required this.apiVersionMinor,
    required this.paymentMethodData,
    this.contract = false,
    this.browserInfo,
  });

  final String token;
  final int apiVersion;
  final int apiVersionMinor;

  /// `paymentMethodData` object from the Google Pay response, as-is.
  final Map<String, Object?> paymentMethodData;
  final bool contract;
  final BrowserInfo? browserInfo;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'token': token,
        'request': {
          'apiVersion': apiVersion,
          'apiVersionMinor': apiVersionMinor,
          'paymentMethodData': paymentMethodData,
        },
        'contract': contract,
        'browser': browserInfo?.toJson(),
      }));
}
