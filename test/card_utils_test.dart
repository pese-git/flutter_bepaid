import 'package:flutter_bepaid/flutter_bepaid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CardType.byPan', () {
    test('detects major brands by prefix', () {
      expect(CardType.byPan('4111111111111111'), CardType.visa);
      expect(CardType.byPan('4026'), CardType.visaElectron);
      expect(CardType.byPan('5555555555554444'), CardType.mastercard);
      expect(CardType.byPan('2221000000000009'), CardType.mastercard);
      expect(CardType.byPan('378282246310005'), CardType.amex);
      expect(CardType.byPan('6011111111111117'), CardType.discover);
      expect(CardType.byPan('3530111333300000'), CardType.jcb);
      expect(CardType.byPan('6759649826438453'), CardType.maestro);
      expect(CardType.byPan('2200000000000004'), CardType.mir);
      expect(CardType.byPan('9112000000000000'), CardType.belkart);
      expect(CardType.byPan('5019000000000000'), CardType.dankort);
    });

    test('empty and unknown PANs', () {
      expect(CardType.byPan(''), CardType.empty);
      expect(CardType.byPan('   '), CardType.empty);
      expect(CardType.byPan('9999999999999999'), CardType.unknown);
    });

    test('works with formatted input', () {
      expect(CardType.byPan('4111 1111 1111 1111'), CardType.visa);
    });

    test('byName resolves stored brand names', () {
      expect(CardType.byName('VISA'), CardType.visa);
      expect(CardType.byName('some_mastercard'), CardType.mastercard);
      expect(CardType.byName(null), CardType.unknown);
    });
  });

  group('Luhn', () {
    test('valid numbers pass', () {
      expect(CardUtils.isValidLuhn('4111111111111111'), isTrue);
      expect(CardUtils.isValidLuhn('5555555555554444'), isTrue);
      expect(CardUtils.isValidLuhn('378282246310005'), isTrue);
      expect(CardUtils.isValidLuhn('4111 1111 1111 1111'), isTrue);
    });

    test('invalid numbers fail', () {
      expect(CardUtils.isValidLuhn('4111111111111112'), isFalse);
      expect(CardUtils.isValidLuhn(''), isFalse);
    });
  });

  group('isValidCardNumber', () {
    test('length and Luhn rules per brand', () {
      expect(CardUtils.isValidCardNumber('4111111111111111'), isTrue);
      expect(CardUtils.isValidCardNumber('4111111111111112'), isFalse);
      expect(CardUtils.isValidCardNumber('411111111111'), isFalse); // 12 digits
      expect(CardUtils.isValidCardNumber('378282246310005'), isTrue); // amex 15
      // UnionPay: no Luhn required, length 16-19
      expect(CardUtils.isValidCardNumber('6200000000000005'), isTrue);
    });
  });

  group('security code', () {
    test('3 digits for visa, 3-4 for amex, optional for maestro', () {
      expect(CardUtils.isValidSecurityCode('123', CardType.visa), isTrue);
      expect(CardUtils.isValidSecurityCode('12', CardType.visa), isFalse);
      expect(CardUtils.isValidSecurityCode('1234', CardType.visa), isFalse);
      expect(CardUtils.isValidSecurityCode('1234', CardType.amex), isTrue);
      expect(CardUtils.isValidSecurityCode('', CardType.maestro), isTrue);
      expect(CardUtils.isValidSecurityCode('123', CardType.maestro), isTrue);
      expect(CardUtils.isValidSecurityCode('12a', CardType.visa), isFalse);
    });
  });

  group('formatCardNumber', () {
    test('groups 4-4-4-4 for regular cards', () {
      expect(CardUtils.formatCardNumber('4111111111111111'),
          '4111 1111 1111 1111');
      expect(CardUtils.formatCardNumber('411111'), '4111 11');
    });

    test('groups 4-6-5 for amex', () {
      expect(CardUtils.formatCardNumber('378282246310005'),
          '3782 822463 10005');
    });
  });

  group('expiry', () {
    test('formatExpiry pads and inserts separator', () {
      expect(CardUtils.formatExpiry('1'), '1');
      expect(CardUtils.formatExpiry('2'), '02');
      expect(CardUtils.formatExpiry('12'), '12');
      expect(CardUtils.formatExpiry('13'), '1');
      expect(CardUtils.formatExpiry('00'), '0');
      expect(CardUtils.formatExpiry('122'), '12/2');
      expect(CardUtils.formatExpiry('1230'), '12/30');
      expect(CardUtils.formatExpiry('12/30'), '12/30');
      expect(CardUtils.formatExpiry('123099'), '12/30');
    });

    test('isValidExpiry checks month and past dates', () {
      final now = DateTime(2026, 12, 10);
      expect(CardUtils.isValidExpiry('12/26', now: now), isTrue);
      expect(CardUtils.isValidExpiry('11/26', now: now), isFalse);
      expect(CardUtils.isValidExpiry('01/27', now: now), isTrue);
      expect(CardUtils.isValidExpiry('12/2026', now: now), isTrue);
      expect(CardUtils.isValidExpiry('13/27', now: now), isFalse);
      expect(CardUtils.isValidExpiry('00/27', now: now), isFalse);
      expect(CardUtils.isValidExpiry('1/27', now: now), isFalse);
    });

    test('parseExpiry returns two-digit year like the Android SDK', () {
      final parsed = CardUtils.parseExpiry('02/30');
      expect(parsed?.month, '02');
      expect(parsed?.year, '30');
      expect(CardUtils.parseExpiry('02/2030')?.year, '30');
      expect(CardUtils.parseExpiry('garbage'), isNull);
    });
  });

  group('holder', () {
    test('accepts letters including non-latin', () {
      expect(CardUtils.isValidHolder('IVAN IVANOV'), isTrue);
      expect(CardUtils.isValidHolder('ИВАН ИВАНОВ'), isTrue);
      expect(CardUtils.isValidHolder("O'BRIEN-SMITH"), isTrue);
    });

    test('rejects empty and digits', () {
      expect(CardUtils.isValidHolder(''), isFalse);
      expect(CardUtils.isValidHolder('   '), isFalse);
      expect(CardUtils.isValidHolder('IVAN 123'), isFalse);
    });
  });
}
