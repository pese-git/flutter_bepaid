import 'package:flutter_bepaid/flutter_bepaid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ThreeDSPage.matchesResultUrl', () {
    test('matches result url as case-insensitive substring', () {
      expect(
        ThreeDSPage.matchesResultUrl(
          'https://checkout.example.com/result?status=ok',
          'https://checkout.example.com/result',
        ),
        isTrue,
      );
      expect(
        ThreeDSPage.matchesResultUrl(
          'https://CHECKOUT.EXAMPLE.COM/RESULT',
          'https://checkout.example.com/result',
        ),
        isTrue,
      );
    });

    test('does not match intermediate 3DS pages', () {
      expect(
        ThreeDSPage.matchesResultUrl(
          'https://acs.bank.com/challenge',
          'https://checkout.example.com/result',
        ),
        isFalse,
      );
    });
  });
}
