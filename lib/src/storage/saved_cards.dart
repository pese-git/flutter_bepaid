import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../ui/card_type.dart';

/// A saved card, port of `SaveCardToken` from the Android SDK.
class SavedCard {
  const SavedCard({
    required this.token,
    this.brand,
    this.last4,
    this.stamp,
  });

  final String token;
  final String? brand;
  final String? last4;
  final String? stamp;

  CardType get cardType => CardType.byName(brand);

  Map<String, Object?> toJson() => {
        'token': token,
        'brand': brand,
        'last4': last4,
        'stamp': stamp,
      };

  factory SavedCard.fromJson(Map<String, Object?> json) => SavedCard(
        token: json['token'] as String? ?? '',
        brand: json['brand'] as String?,
        last4: json['last4'] as String?,
        stamp: json['stamp'] as String?,
      );

  /// Extracts saved card info from a payment response body
  /// (`response.credit_card`), port of `extractCreditCardInfo`.
  static SavedCard? fromPaymentResponse(Map<String, Object?>? json) {
    if (json == null) return null;
    final body = json['response'] is Map<String, Object?>
        ? json['response'] as Map<String, Object?>
        : json;
    final card = body['credit_card'];
    if (card is! Map<String, Object?>) return null;
    final token = card['token'] as String?;
    if (token == null || token.isEmpty) return null;
    return SavedCard(
      token: token,
      brand: card['brand'] as String?,
      last4: card['last_4'] as String?,
      stamp: card['stamp'] as String?,
    );
  }
}

/// Local storage of saved cards, port of `saveCreditCardData` /
/// `CreditCardAdapter` persistence (SharedPreferences).
///
/// Cards are deduplicated by [SavedCard.stamp].
class SavedCardStorage {
  SavedCardStorage({this.prefsKey = 'flutter_bepaid.saved_cards'});

  final String prefsKey;

  Future<List<SavedCard>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return list
          .whereType<Map<String, Object?>>()
          .map(SavedCard.fromJson)
          .where((card) => card.token.isNotEmpty)
          .toList();
    } on FormatException {
      return [];
    }
  }

  /// Adds a card unless one with the same stamp is already stored.
  Future<void> save(SavedCard card) async {
    final cards = await load();
    final exists = cards.any(
        (c) => c.stamp != null && card.stamp != null && c.stamp == card.stamp);
    if (exists) return;
    await _persist([...cards, card]);
  }

  Future<void> remove(String token) async {
    final cards = await load();
    await _persist(cards.where((c) => c.token != token).toList());
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey);
  }

  Future<void> _persist(List<SavedCard> cards) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      prefsKey,
      jsonEncode(cards.map((c) => c.toJson()).toList()),
    );
  }
}
