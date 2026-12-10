/// Bank card brand detection and validation rules.
///
/// Port of `models/ui/CardType.kt` from begateway-android-sdk:
/// brand patterns, allowed card number / security code lengths,
/// grouping mask and Luhn check requirement.
enum CardType {
  belkart('belkart', r'^9112\d*$', [16], [3], 'CVV'),
  prostir('prostir', r'^9804\d*$', [16], [3], 'CVV'),
  solo('solo', r'^(6334|6767)\d*$', [16, 18, 19], [3], 'CVV'),
  switchCard(
      'switch',
      r'^(633110|633312|633304|633303|633301|633300)\d*$',
      [16, 18, 19],
      [3],
      'CVV'),
  hipercard(
      'hipercard',
      r'^(384|606282|637095|637568|637599|637609|637612)\d*$',
      [19],
      [3],
      'CVV'),
  jcb('jcb', r'^(35[2-8]|1800|2131)\d*$', [15, 16, 19], [3], 'CVV'),
  elo(
      'elo',
      r'^(401178|401179|431274|438935|451416|457393|457631|457632|504175|506699'
      r'|5067[0-7]|5090[0-8]|636297|636368|650[04579]|651652|6550[0-4])\d*$',
      [16],
      [3],
      'CVV',
      luhnRequired: false),
  amex('amex', r'^3[47]\d*$', [15], [3, 4], 'CID',
      groupSizes: [4, 6, 5]),
  discover(
      'discover',
      r'^(30[0-5]|3095|3[689]|6011[0234789]?|65|64[4-9])\d*$',
      [14, 16, 19],
      [3],
      'CID'),
  dinersClub('dinersclub', r'^(30[0-5]|36|38)\d*$', [14], [3], 'CVV'),
  mastercard(
      'mastercard', r'^(5[1-5]|2[3-6]|22[3-9]|222[1-9]|27[1-2])\d*$', [16], [3], 'CVC'),
  maestro(
      'maestro',
      r'^(500|50[2-9]|501[0-8]|5[6-9]|60[2-5]|6010|601[2-9]'
      r'|6060|616788|62709601|6218[368]|6219[89]|622110|6220|627[1-9]|627089'
      r'|628[0-1]|6294|6301|630490|633857|63609|6361|636392|636708|637043|637102|637118'
      r'|637187|637529|639|64[0-3]|67[0123457]|676[0-9]|679|6771)\d*$',
      [12, 13, 14, 15, 16, 17, 18, 19],
      [0, 3],
      'CVC'),
  dankort('dankort', r'^5019\d*$', [16], [3], 'CVV'),
  mir('mir', r'^220[0-4]\d*$', [16], [3], 'CVV'),
  unionPay(
      'unionpay',
      r'^(620|621[0234567]|621977|62212[6-9]|6221[3-8]'
      r'|6222[0-9]|622[3-9]|62[3-6]|6270[2467]|628[2-4]|629[1-2]|632062|685800|69075)\d*$',
      [16, 17, 18, 19],
      [3],
      'CVN',
      luhnRequired: false),
  ruPay('rupay', r'^(606[1-9]|607|608|81|82|508)\d*$', [16], [3], 'CVV',
      luhnRequired: false),
  forbrugsforeningen('forbrugsforeningen', r'^600\d*$', [16], [3], 'CVV'),
  visaElectron('visaelectron', r'^4(026|17500|405|508|844|91[37])\d*$',
      [16, 19], [3], 'CVV'),
  visa('visa', r'^4\d*$', [13, 16, 19], [3], 'CVV'),
  unknown('unknown', r'^\d+$', [14, 15, 16, 17, 18, 19], [3], 'CVV',
      luhnRequired: false),
  empty('empty', r'^$', [14, 15, 16, 17, 18, 19], [3], 'CVV');

  const CardType(
    this.cardName,
    this.pattern,
    this.cardNumberLengths,
    this.securityCodeLengths,
    this.securityCodeName, {
    this.luhnRequired = true,
    this.groupSizes = const [4, 4, 4, 4, 3],
  });

  /// Brand name, e.g. `visa`, `mastercard`.
  final String cardName;
  final String pattern;

  /// Allowed raw digit counts of the card number.
  final List<int> cardNumberLengths;

  /// Allowed security code lengths (0 means optional, e.g. Maestro).
  final List<int> securityCodeLengths;

  /// Display name of the security code: CVV / CVC / CID / CVN.
  final String securityCodeName;
  final bool luhnRequired;

  /// Digit grouping for the input mask, e.g. [4, 6, 5] for Amex.
  final List<int> groupSizes;

  int get maxCardLength => cardNumberLengths.last;
  int get maxSecurityCodeLength => securityCodeLengths.last;

  /// Detects the card brand by PAN prefix.
  /// Port of `CardType.getCardTypeByPan` (first matching pattern wins).
  static CardType byPan(String pan) {
    final digits = pan.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return CardType.empty;
    for (final type in CardType.values) {
      if (type == CardType.empty) continue;
      if (RegExp(type.pattern).hasMatch(digits)) return type;
    }
    return CardType.unknown;
  }

  /// Detects the card brand by name (as stored with saved cards).
  static CardType byName(String? name) {
    final normalized = name?.split('_').last.toLowerCase();
    for (final type in CardType.values) {
      if (type.cardName == normalized) return type;
    }
    return CardType.unknown;
  }
}
