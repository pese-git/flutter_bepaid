import '../storage/saved_cards.dart';
import 'additional_fields.dart';
import 'checkout.dart';
import 'enums.dart';

/// Response of `POST checkouts`: checkout token.
class CheckoutWithTokenData {
  CheckoutWithTokenData({required this.checkout});

  final CheckoutWithToken checkout;

  factory CheckoutWithTokenData.fromJson(Map<String, Object?> json) =>
      CheckoutWithTokenData(
        checkout: CheckoutWithToken.fromJson(
            json['checkout'] as Map<String, Object?>? ?? const {}),
      );
}

class CheckoutWithToken {
  CheckoutWithToken({required this.token, this.redirectUrl});

  final String token;
  final String? redirectUrl;

  Map<String, Object?> toJson() => compact({
        'token': token,
        'redirect_url': redirectUrl,
      });

  factory CheckoutWithToken.fromJson(Map<String, Object?> json) =>
      CheckoutWithToken(
        token: json['token'] as String? ?? '',
        redirectUrl: json['redirect_url'] as String?,
      );
}

/// Response of `GET checkouts/{token}`: full payment data.
class PaymentData {
  PaymentData({required this.checkout});

  final PaymentCheckout checkout;

  factory PaymentData.fromJson(Map<String, Object?> json) => PaymentData(
        checkout: PaymentCheckout.fromJson(
            json['checkout'] as Map<String, Object?>? ?? const {}),
      );
}

class PaymentCheckout {
  PaymentCheckout({
    required this.token,
    this.order,
    this.settings,
    ResponseStatus? status,
    this.message,
    this.googlePay,
  }) : status = status ?? ResponseStatus.error;

  final String token;
  final Order? order;
  final CheckoutSettings? settings;
  final ResponseStatus status;
  final String? message;
  final GooglePayInfo? googlePay;

  factory PaymentCheckout.fromJson(Map<String, Object?> json) => PaymentCheckout(
        token: json['token'] as String? ?? '',
        order: json['order'] is Map<String, Object?>
            ? Order.fromJson(json['order'] as Map<String, Object?>)
            : null,
        settings: json['settings'] is Map<String, Object?>
            ? CheckoutSettings.fromJson(
                json['settings'] as Map<String, Object?>)
            : null,
        status: ResponseStatus.fromValue(json['status'] as String?),
        message: json['message'] as String?,
        googlePay: json['google_pay'] is Map<String, Object?>
            ? GooglePayInfo.fromJson(
                json['google_pay'] as Map<String, Object?>)
            : null,
      );
}

/// Google Pay parameters returned by the gateway.
class GooglePayInfo {
  GooglePayInfo({
    required this.gatewayId,
    required this.gatewayMerchantId,
    required this.status,
  });

  final String gatewayId;
  final String gatewayMerchantId;
  final String status;

  factory GooglePayInfo.fromJson(Map<String, Object?> json) => GooglePayInfo(
        gatewayId: json['gateway_id'] as String? ?? '',
        gatewayMerchantId: json['gateway_merchant_id'] as String? ?? '',
        status: json['status'] as String? ?? '',
      );
}

/// Unified payment result, port of `BeGatewayResponse`.
class BeGatewayResponse {
  BeGatewayResponse({
    this.status = ResponseStatus.error,
    this.message = 'undefined',
    this.paymentToken,
    this.threeDSUrl,
    this.resultUrl,
    this.cardToken,
    this.savedCard,
  });

  final ResponseStatus status;
  final String? message;

  /// Checkout token, when returned by the gateway.
  final String? paymentToken;

  /// URL to open in a WebView for 3-D Secure (`response.url`).
  final String? threeDSUrl;

  /// URL that signals 3-D Secure completion (`response.result_url`).
  final String? resultUrl;

  /// Token of the saved card (`response.credit_card.token`),
  /// present on success when card saving was requested.
  final String? cardToken;

  /// Full saved card info (brand, last4, stamp), when returned.
  final SavedCard? savedCard;

  bool get isSuccessful => status == ResponseStatus.success;

  /// True when 3-D Secure is required.
  bool get requiresThreeDS =>
      status == ResponseStatus.incomplete &&
      threeDSUrl != null &&
      resultUrl != null;

  /// Parses gateway responses and errors.
  ///
  /// Port of `BeGatewayResponseParser`: the payload can be wrapped in
  /// `response` or `checkout`, or be the object itself.
  factory BeGatewayResponse.fromJson(Map<String, Object?>? json) {
    if (json == null) return BeGatewayResponse();
    final body = switch (json) {
      {'response': final Map<String, Object?> r} => r,
      {'checkout': final Map<String, Object?> c} => c,
      _ => json,
    };
    final creditCard = body['credit_card'];
    return BeGatewayResponse(
      status: ResponseStatus.fromValue(body['status'] as String?),
      message: body['message'] as String?,
      paymentToken: body['token'] as String?,
      threeDSUrl: body['url'] as String?,
      resultUrl: body['result_url'] as String?,
      cardToken: creditCard is Map<String, Object?>
          ? creditCard['token'] as String?
          : null,
      savedCard: SavedCard.fromPaymentResponse(body),
    );
  }

  @override
  String toString() =>
      'BeGatewayResponse(status: ${status.value}, message: $message)';
}
