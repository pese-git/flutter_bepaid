/// Transaction type of a checkout.
enum TransactionType {
  payment('payment'),
  authorization('authorization'),
  tokenization('tokenization');

  const TransactionType(this.value);

  /// Wire value used in JSON.
  final String value;
}

/// Contract types requested for the order (`additional_data.contract`).
enum Contract {
  recurring('recurring'),
  oneClick('oneclick'),
  credit('credit'),

  /// Use only when transactionType is [TransactionType.authorization].
  cardOnFile('card_on_file'),
  saveCard('save_card');

  const Contract(this.value);

  final String value;

  static Contract? fromValue(String? value) =>
      Contract.values.where((e) => e.value == value).firstOrNull;
}

/// Payment method used in a payment request.
enum PaymentMethodType {
  creditCard('credit_card'),
  erip('erip');

  const PaymentMethodType(this.value);

  final String value;
}

/// Initiator of a card-on-file transaction.
enum Initiator {
  merchant('merchant'),
  customer('customer');

  const Initiator(this.value);

  final String value;
}

/// Type of a card-on-file transaction.
enum CardOnFileType {
  delayedCharge('delayed_charge'),
  increment('increment'),
  resubmission('resubmission'),
  reauthorization('reauthorization'),
  noShow('no_show');

  const CardOnFileType(this.value);

  final String value;
}

/// Customer fields that can be marked read-only on the payment page.
enum ReadOnlyField {
  email('email'),
  firstName('first_name'),
  lastName('last_name'),
  address('address'),
  city('city'),
  state('state'),
  zip('zip'),
  phone('phone'),
  country('country');

  const ReadOnlyField(this.value);

  final String value;
}

/// Customer fields that can be shown on the payment page.
enum VisibleField {
  firstName('first_name'),
  lastName('last_name'),
  address('address'),
  city('city'),
  state('state'),
  zip('zip'),
  phone('phone'),
  country('country'),
  birthDate('birth_date');

  const VisibleField(this.value);

  final String value;
}

/// Language of the payment page.
enum Language {
  english('en'),
  spanish('es'),
  turkish('tr'),
  german('de'),
  italian('it'),
  russian('ru'),
  chinese('zh'),
  french('fr'),
  danish('da'),
  swedish('sv'),
  norwegian('no'),
  finnish('fi'),
  polish('pl'),
  japanese('ja'),
  ukrainian('ua'),
  belarusian('be'),
  georgian('ka');

  const Language(this.value);

  final String value;
}

/// Whether an airline ticket can be returned.
enum RestrictedTicketIndicator {
  canReturn('0'),
  cannotReturn('1');

  const RestrictedTicketIndicator(this.value);

  final String value;
}

/// Final or intermediate status of a payment.
enum ResponseStatus {
  success('successful'),
  error('error'),
  canceled('canceled'),
  incomplete('incomplete'),
  failed('failed'),
  timeOut('time_out');

  const ResponseStatus(this.value);

  final String value;

  /// Parses a status string, falling back to [ResponseStatus.error]
  /// like `ResponseStatus.getStatus` in the Android SDK.
  static ResponseStatus fromValue(String? value) => ResponseStatus.values
      .where((e) => e.value.toLowerCase() == value?.toLowerCase())
      .firstOrNull ??
      ResponseStatus.error;
}
