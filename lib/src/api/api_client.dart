import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/checkout.dart';
import '../models/google_pay.dart';
import '../models/responses.dart';

/// Thrown when the gateway cannot be reached or returns invalid data.
class BeGatewayApiException implements Exception {
  BeGatewayApiException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'BeGatewayApiException: $message';
}

/// HTTP client for the beGateway checkout API.
///
/// Port of `network/Rest.kt` + `network/Api.kt`: 4 endpoints,
/// `Authorization: Bearer <publicKey>` and `X-Api-Version: 2` headers.
class BeGatewayApiClient {
  BeGatewayApiClient({
    required String endpoint,
    required this._publicKey,
    http.Client? httpClient,
  })  : _baseUrl = endpoint.endsWith('/') ? endpoint : '$endpoint/',
        _http = httpClient ?? http.Client();

  final String _baseUrl;
  final String _publicKey;
  final http.Client _http;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json; charset=utf-8',
        'Accept': 'application/json',
        'X-Api-Version': '2',
        'Authorization': 'Bearer $_publicKey',
      };

  /// `POST checkouts` — creates a checkout and returns its token.
  Future<CheckoutWithTokenData> getPaymentToken(TokenCheckoutData body) async {
    final json = await _request('POST', 'checkouts', body.toJson());
    return CheckoutWithTokenData.fromJson(json ?? const {});
  }

  /// `POST payments` — pays with card data or a saved card token.
  Future<BeGatewayResponse> payWithCard(PaymentRequest body) async {
    final json = await _request('POST', 'payments', body.toJson());
    return BeGatewayResponse.fromJson(json);
  }

  /// `GET checkouts/{token}` — fetches payment data and status.
  Future<PaymentData> getPaymentData(String token) async {
    final json = await _request('GET', 'checkouts/$token');
    return PaymentData.fromJson(json ?? const {});
  }

  /// `POST google_pay/payment` — pays with a Google Pay token.
  Future<BeGatewayResponse> payWithGooglePay(GooglePayRequest body) async {
    final json = await _request('POST', 'google_pay/payment', body.toJson());
    return BeGatewayResponse.fromJson(json);
  }

  Future<Map<String, Object?>?> _request(
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    final uri = Uri.parse('$_baseUrl$path');
    final http.Response response;
    try {
      response = switch (method) {
        'GET' => await _http.get(uri, headers: _headers),
        _ => await _http.post(
            uri,
            headers: _headers,
            body: jsonEncode(body),
          ),
      };
    } catch (e) {
      throw BeGatewayApiException('Network error: $e', e);
    }

    final decoded = _decode(response.bodyBytes);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    // Error responses carry the same status/message structure.
    throw BeGatewayApiErrorResponse(
      statusCode: response.statusCode,
      response: BeGatewayResponse.fromJson(decoded),
    );
  }

  Map<String, Object?>? _decode(List<int> bytes) {
    if (bytes.isEmpty) return null;
    try {
      final json = jsonDecode(utf8.decode(bytes));
      return json is Map<String, Object?> ? json : null;
    } on FormatException catch (e) {
      throw BeGatewayApiException('Invalid JSON response', e);
    }
  }

  void close() => _http.close();
}

/// Non-2xx response from the gateway, parsed into [BeGatewayResponse].
class BeGatewayApiErrorResponse implements Exception {
  BeGatewayApiErrorResponse({required this.statusCode, required this.response});

  final int statusCode;
  final BeGatewayResponse response;

  @override
  String toString() =>
      'BeGatewayApiErrorResponse($statusCode): ${response.message}';
}
