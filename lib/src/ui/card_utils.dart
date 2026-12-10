import 'card_type.dart';

/// Card number / expiry / CVC validation and formatting helpers.
///
/// Port of `utils/BankCardUtils.kt` and `ExpiryDateTextWatcher.kt`.
abstract final class CardUtils {
  /// Luhn checksum validation.
  static bool isValidLuhn(String pan) {
    final digits = pan.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return false;
    var sum = 0;
    final reversed = digits.split('').reversed.toList();
    for (var i = 0; i < reversed.length; i++) {
      var digit = int.parse(reversed[i]);
      if (i % 2 == 1) {
        digit = digit < 5 ? digit * 2 : digit * 2 - 9;
      }
      sum += digit;
    }
    return sum % 10 == 0;
  }

  /// Validates the card number: allowed length for the brand and,
  /// when required, the Luhn check.
  static bool isValidCardNumber(String pan) {
    final digits = pan.replaceAll(RegExp(r'\D'), '');
    final type = CardType.byPan(digits);
    if (!type.cardNumberLengths.contains(digits.length)) return false;
    return type.luhnRequired ? isValidLuhn(digits) : true;
  }

  /// Validates the security code for the given card brand.
  static bool isValidSecurityCode(String code, CardType type) {
    if (!RegExp(r'^\d*$').hasMatch(code)) return false;
    return type.securityCodeLengths.contains(code.length);
  }

  /// Formats a PAN with brand-specific grouping:
  /// `4111 1111 1111 1111`, Amex `3782 822463 10005`.
  static String formatCardNumber(String pan) {
    final digits = pan.replaceAll(RegExp(r'\D'), '');
    final type = CardType.byPan(digits);
    final buffer = StringBuffer();
    var offset = 0;
    for (final size in type.groupSizes) {
      if (offset >= digits.length) break;
      if (buffer.isNotEmpty) buffer.write(' ');
      final end = offset + size > digits.length ? digits.length : offset + size;
      buffer.write(digits.substring(offset, end));
      offset = end;
    }
    if (offset < digits.length) {
      buffer.write(digits.substring(offset));
    }
    return buffer.toString();
  }

  /// Formats expiry input as `MM/YY`, auto-padding single digits
  /// greater than 1 with a leading zero (like ExpiryDateTextWatcher).
  static String formatExpiry(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 4) digits = digits.substring(0, 4);
    if (digits.isEmpty) return '';
    var month = digits.length >= 2 ? digits.substring(0, 2) : digits;
    if (month.length == 1) {
      final d = int.parse(month);
      if (d > 1) {
        month = '0$month';
        digits = month + digits.substring(1);
      }
    } else {
      final m = int.tryParse(month) ?? 0;
      if (m == 0) {
        month = '0';
        digits = '0';
      } else if (m > 12) {
        month = month[0];
        digits = month;
      }
    }
    final rest =
        digits.length > month.length ? digits.substring(month.length) : '';
    return rest.isEmpty ? month : '$month/$rest';
  }

  /// Validates `MM/YY` or `MM/YYYY` expiry: valid month, not in the past.
  static bool isValidExpiry(String expiry, {DateTime? now}) {
    final match = RegExp(r'^(\d{2})/(\d{2}|\d{4})$').firstMatch(expiry);
    if (match == null) return false;
    final month = int.parse(match.group(1)!);
    if (month < 1 || month > 12) return false;
    var year = int.parse(match.group(2)!);
    if (year < 100) year += 2000;
    final current = now ?? DateTime.now();
    if (year < current.year) return false;
    if (year == current.year && month < current.month) return false;
    return true;
  }

  /// Splits a formatted expiry into month (`01`) and two-digit year
  /// (`30`), matching `CardData.getYear()` (`yy`) in the Android SDK.
  static ({String month, String year})? parseExpiry(String expiry) {
    final match = RegExp(r'^(\d{2})/(\d{2}|\d{4})$').firstMatch(expiry);
    if (match == null) return null;
    final year = int.parse(match.group(2)!) % 100;
    return (
      month: match.group(1)!,
      year: year.toString().padLeft(2, '0'),
    );
  }

  /// Validates the cardholder name: non-empty, letters/spaces allowed.
  static bool isValidHolder(String holder) {
    final trimmed = holder.trim();
    if (trimmed.isEmpty) return false;
    return RegExp(r"^[\p{L} .'-]+$", unicode: true).hasMatch(trimmed);
  }
}
