import 'dart:async';

import 'package:http/http.dart' as http;

import 'api/api_client.dart';
import 'crypto/rsa.dart';
import 'models/checkout.dart';
import 'models/enums.dart';
import 'models/google_pay.dart';
import 'models/responses.dart';
import 'storage/saved_cards.dart';

/// SDK configuration, port of `PaymentSdkBuilder`/`PaymentSdkSettings`.
class BepaidSettings {
  BepaidSettings({
    required this.endpoint,
    required this.publicKey,
    this.isDebugMode = false,
    this.isCardNumberFieldVisible = true,
    this.isCardHolderFieldVisible = true,
    this.isCardDateFieldVisible = true,
    this.isCardCVCFieldVisible = true,
    this.isNFCScanVisible = true,
    this.statusPollTimeout = const Duration(seconds: 60),
    this.statusPollInterval = const Duration(seconds: 5),
  }) {
    if (endpoint.isEmpty) {
      throw ArgumentError('Endpoint can not be empty');
    }
    if (publicKey.isEmpty) {
      throw ArgumentError('Public key can not be empty');
    }
  }

  /// Checkout API endpoint, e.g. `https://checkout.bepaid.by/ctp/api/`.
  final String endpoint;

  /// Public store key (Base64 X509 RSA key), used for auth and encryption.
  final String publicKey;
  final bool isDebugMode;
  final bool isCardNumberFieldVisible;
  final bool isCardHolderFieldVisible;
  final bool isCardDateFieldVisible;
  final bool isCardCVCFieldVisible;
  final bool isNFCScanVisible;

  /// How long to poll the payment status while it is `incomplete`.
  final Duration statusPollTimeout;
  final Duration statusPollInterval;
}

/// Event emitted on [BepaidSdk.events].
sealed class BepaidEvent {
  const BepaidEvent();
}

/// Checkout token received (`onTokenReady` in the Android SDK).
class TokenReadyEvent extends BepaidEvent {
  const TokenReadyEvent(this.token);

  final String token;
}

/// Payment finished (`onPaymentFinished` in the Android SDK).
/// [cardToken] is non-null only on success with card saving.
class PaymentFinishedEvent extends BepaidEvent {
  const PaymentFinishedEvent(this.response, {this.cardToken});

  final BeGatewayResponse response;
  final String? cardToken;
}

/// beGateway payment SDK for Flutter.
///
/// Port of `PaymentSdk` from begateway-android-sdk, minus the native UI.
class BepaidSdk {
  BepaidSdk(this.settings, {http.Client? httpClient})
      : _api = BeGatewayApiClient(
          endpoint: settings.endpoint,
          publicKey: settings.publicKey,
          httpClient: httpClient,
        ),
        _encryptor = CardDataEncryptor(settings.publicKey);

  final BepaidSettings settings;
  final BeGatewayApiClient _api;
  final CardDataEncryptor _encryptor;

  /// Storage for cards saved after successful payments.
  final SavedCardStorage savedCardStorage = SavedCardStorage();

  final StreamController<BepaidEvent> _events =
      StreamController<BepaidEvent>.broadcast();

  /// Stream of token/payment events (replacement of `OnResultListener`).
  Stream<BepaidEvent> get events => _events.stream;

  /// Checkout token of the current payment session.
  String? get paymentToken => _tokenData?.checkout.token;

  CheckoutWithTokenData? _tokenData;

  /// Creates a checkout and stores its token.
  ///
  /// Emits [TokenReadyEvent]; returns the token data.
  /// Throws [BeGatewayApiErrorResponse] on gateway errors.
  Future<CheckoutWithTokenData> getPaymentToken(TokenCheckoutData body) async {
    final data = await _guard(() => _api.getPaymentToken(body));
    _tokenData = data;
    _events.add(TokenReadyEvent(data.checkout.token));
    return data;
  }

  /// Sets a checkout token obtained elsewhere (e.g. from your server).
  /// Port of the `checkoutWithTokenData` setter.
  void setCheckoutToken(String token) {
    _tokenData = CheckoutWithTokenData(
      checkout: CheckoutWithToken(token: token),
    );
  }

  /// Fetches payment data for the current (or given) token.
  Future<PaymentData> getPaymentData({String? token}) {
    final t = token ?? paymentToken;
    if (t == null) {
      throw StateError('No payment token. Call getPaymentToken() first.');
    }
    return _api.getPaymentData(t);
  }

  /// Encrypts card data with the store public key
  /// (RSA/ECB/PKCS1Padding, Base64 output).
  String encryptData(String data) => _encryptor.encrypt(data);

  /// Encrypts raw card fields, returning a [CreditCard] ready to send.
  CreditCard encryptCard({
    required String number,
    required String holder,
    required String expMonth,
    required String expYear,
    String? cvc,
    bool? saveCard,
  }) =>
      CreditCard(
        number: encryptData(number.replaceAll(' ', '')),
        holder: encryptData(holder),
        expMonth: expMonth,
        expYear: expYear,
        cvc: cvc == null || cvc.isEmpty ? null : encryptData(cvc),
        saveCard: saveCard,
      );

  /// Pays with card data or a saved card token (`POST payments`).
  ///
  /// On `incomplete` with 3-D Secure URLs returns the response with
  /// [BeGatewayResponse.requiresThreeDS] — open [BeGatewayResponse.threeDSUrl]
  /// in a WebView, then call [checkPaymentStatus].
  /// Otherwise emits [PaymentFinishedEvent] and returns the final response.
  Future<BeGatewayResponse> payWithCard(PaymentRequest body) async {
    final response = await _guard(() => _api.payWithCard(body));
    if (response.requiresThreeDS) {
      // 3-D Secure: caller opens the WebView, then polls the status.
      return response;
    }
    if (response.status == ResponseStatus.incomplete) {
      return checkPaymentStatus(token: body.request.token);
    }
    _finish(response);
    return response;
  }

  /// Pays with a Google Pay token (`POST google_pay/payment`).
  Future<BeGatewayResponse> payWithGooglePay(GooglePayRequest body) async {
    final response = await _guard(() => _api.payWithGooglePay(body));
    if (response.status == ResponseStatus.incomplete && !response.requiresThreeDS) {
      return checkPaymentStatus(token: body.token);
    }
    if (!response.requiresThreeDS) {
      _finish(response);
    }
    return response;
  }

  /// Polls the payment status until it leaves `incomplete` or the
  /// timeout expires. Port of `PaymentSdk.checkPaymentStatus`
  /// (60 s timeout, 5 s interval by default).
  ///
  /// Transient network errors do not abort the polling: it retries
  /// until the deadline. If the status never resolves, returns
  /// [ResponseStatus.timeOut]; if the last attempt failed with an
  /// error, that error response is returned instead.
  Future<BeGatewayResponse> checkPaymentStatus({String? token}) async {
    final t = token ?? paymentToken;
    if (t == null) {
      throw StateError('No payment token. Call getPaymentToken() first.');
    }
    final deadline = DateTime.now().add(settings.statusPollTimeout);
    BeGatewayResponse? lastError;
    while (DateTime.now().isBefore(deadline)) {
      try {
        final data = await _api.getPaymentData(t);
        final checkout = data.checkout;
        if (checkout.status != ResponseStatus.incomplete) {
          final response = BeGatewayResponse(
            status: checkout.status,
            message: checkout.message,
            paymentToken: checkout.token,
          );
          _finish(response);
          return response;
        }
        lastError = null;
      } on BeGatewayApiErrorResponse catch (e) {
        // Gateway answered with an error; keep polling in case the
        // payment is still being processed, but remember the error.
        lastError = e.response;
      } on BeGatewayApiException catch (e) {
        lastError = BeGatewayResponse(
          status: ResponseStatus.error,
          message: e.message,
        );
      }
      await Future<void>.delayed(settings.statusPollInterval);
    }
    final response = lastError ??
        BeGatewayResponse(
          status: ResponseStatus.timeOut,
          message: 'Please check payment status',
        );
    _finish(response);
    return response;
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on BeGatewayApiErrorResponse catch (e) {
      _finish(e.response);
      rethrow;
    } on BeGatewayApiException catch (e) {
      _finish(BeGatewayResponse(
        status: ResponseStatus.error,
        message: e.message,
      ));
      rethrow;
    }
  }

  void _finish(BeGatewayResponse response) {
    _events.add(PaymentFinishedEvent(
      response,
      cardToken: response.isSuccessful ? response.cardToken : null,
    ));
    // Persist the saved card on success, like `saveCreditCardData`.
    final savedCard = response.savedCard;
    if (response.isSuccessful && savedCard != null) {
      unawaited(savedCardStorage.save(savedCard));
    }
    _tokenData = null;
  }

  /// Releases resources.
  void dispose() {
    _api.close();
    _events.close();
  }
}
