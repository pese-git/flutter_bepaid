import 'package:flutter_bepaid/flutter_bepaid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SavedCard.fromPaymentResponse', () {
    test('extracts brand/last4/token/stamp from response wrapper', () {
      final card = SavedCard.fromPaymentResponse({
        'response': {
          'status': 'successful',
          'credit_card': {
            'token': 'card-token',
            'brand': 'visa',
            'last_4': '1111',
            'stamp': 'stamp-1',
          },
        },
      });
      expect(card?.token, 'card-token');
      expect(card?.brand, 'visa');
      expect(card?.last4, '1111');
      expect(card?.stamp, 'stamp-1');
      expect(card?.cardType, CardType.visa);
    });

    test('returns null without credit_card or token', () {
      expect(SavedCard.fromPaymentResponse(null), isNull);
      expect(SavedCard.fromPaymentResponse({'response': {}}), isNull);
      expect(
        SavedCard.fromPaymentResponse({
          'response': {
            'credit_card': {'brand': 'visa'},
          },
        }),
        isNull,
      );
    });
  });

  group('SavedCardStorage', () {
    const card = SavedCard(
        token: 't1', brand: 'visa', last4: '1111', stamp: 'stamp-1');

    test('save and load', () async {
      final storage = SavedCardStorage();
      await storage.save(card);
      final cards = await storage.load();
      expect(cards, hasLength(1));
      expect(cards.single.token, 't1');
      expect(cards.single.last4, '1111');
    });

    test('deduplicates by stamp', () async {
      final storage = SavedCardStorage();
      await storage.save(card);
      await storage.save(const SavedCard(
          token: 't2', brand: 'visa', last4: '1111', stamp: 'stamp-1'));
      expect(await storage.load(), hasLength(1));
    });

    test('different stamps are both stored', () async {
      final storage = SavedCardStorage();
      await storage.save(card);
      await storage.save(const SavedCard(
          token: 't2', brand: 'mastercard', last4: '4444', stamp: 'stamp-2'));
      expect(await storage.load(), hasLength(2));
    });

    test('remove by token', () async {
      final storage = SavedCardStorage();
      await storage.save(card);
      await storage.remove('t1');
      expect(await storage.load(), isEmpty);
    });

    test('corrupted storage yields empty list', () async {
      SharedPreferences.setMockInitialValues(
          {'flutter_bepaid.saved_cards': 'not-json'});
      final storage = SavedCardStorage();
      expect(await storage.load(), isEmpty);
    });
  });

  group('BeGatewayResponse.savedCard', () {
    test('parses full saved card info', () {
      final response = BeGatewayResponse.fromJson({
        'response': {
          'status': 'successful',
          'credit_card': {
            'token': 'tok',
            'brand': 'mastercard',
            'last_4': '4444',
            'stamp': 's',
          },
        },
      });
      expect(response.cardToken, 'tok');
      expect(response.savedCard?.brand, 'mastercard');
      expect(response.savedCard?.last4, '4444');
    });
  });
}
