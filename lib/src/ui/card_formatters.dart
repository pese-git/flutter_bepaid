import 'package:flutter/services.dart';

import 'card_type.dart';
import 'card_utils.dart';

/// Formats the card number with brand-specific grouping while typing.
class CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final type = CardType.byPan(digits);
    if (digits.length > type.maxCardLength) {
      digits = digits.substring(0, type.maxCardLength);
    }
    final formatted = CardUtils.formatCardNumber(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Formats expiry as `MM/YY` while typing.
class ExpiryDateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Allow deleting the separator naturally.
    if (newValue.text.length < oldValue.text.length &&
        oldValue.text.endsWith('/') &&
        !newValue.text.contains('/')) {
      final text = newValue.text.replaceAll(RegExp(r'\D'), '');
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    final formatted = CardUtils.formatExpiry(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Digits only, with a max length (for the security code).
class SecurityCodeInputFormatter extends TextInputFormatter {
  SecurityCodeInputFormatter(this.maxLength);

  final int maxLength;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > maxLength) digits = digits.substring(0, maxLength);
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
