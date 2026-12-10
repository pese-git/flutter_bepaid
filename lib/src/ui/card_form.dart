import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/checkout.dart';
import '../sdk.dart';
import 'card_formatters.dart';
import 'card_type.dart';
import 'card_utils.dart';

/// Localizable labels of the card form.
class CardFormLabels {
  const CardFormLabels({
    this.cardNumber = 'Card number',
    this.expiration = 'Expiration date',
    this.holder = 'Name on card',
    this.saveCard = 'Save card',
    this.pay = 'Pay',
    this.cardNumberRequired = 'Card number is required',
    this.cardNumberInvalid = 'Card number is invalid',
    this.securityCodeRequired = '%s is required',
    this.securityCodeInvalid = '%s is invalid',
    this.expirationRequired = 'Expiration date is required',
    this.expirationInvalid = 'Expiration date is invalid',
    this.holderRequired = 'Name on card is required',
  });

  final String cardNumber;
  final String expiration;
  final String holder;
  final String saveCard;
  final String pay;
  final String cardNumberRequired;
  final String cardNumberInvalid;
  final String securityCodeRequired;
  final String securityCodeInvalid;
  final String expirationRequired;
  final String expirationInvalid;
  final String holderRequired;
}

/// Raw card data entered by the user.
class CardFormResult {
  const CardFormResult({
    required this.number,
    required this.holder,
    required this.expMonth,
    required this.expYear,
    this.cvc,
    this.saveCard = false,
  });

  /// Raw digits, no spaces.
  final String number;
  final String holder;
  final String expMonth;
  final String expYear;
  final String? cvc;
  final bool saveCard;
}

/// Card entry form: number, holder, expiry, security code.
///
/// Flutter replacement of the native `CheckoutActivity` card form:
/// field visibility follows [BepaidSettings], brand detection,
/// input masks and validation follow the Android SDK rules.
class CardForm extends StatefulWidget {
  const CardForm({
    super.key,
    this.settings,
    required this.onSubmit,
    this.showSaveCardToggle = false,
    this.labels = const CardFormLabels(),
    this.isProcessing = false,
    this.submitButton,
  });

  /// Controls field visibility; defaults to all fields visible.
  final BepaidSettings? settings;

  /// Called with validated card data when the user submits the form.
  final ValueChanged<CardFormResult> onSubmit;

  /// Whether to show the "Save card" switch.
  final bool showSaveCardToggle;
  final CardFormLabels labels;

  /// Disables the submit button and shows a progress indicator.
  final bool isProcessing;

  /// Optional custom submit button builder.
  final Widget Function(BuildContext context, VoidCallback? onPressed)?
      submitButton;

  @override
  State<CardForm> createState() => _CardFormState();
}

class _CardFormState extends State<CardForm> {
  final _formKey = GlobalKey<FormState>();
  final _numberController = TextEditingController();
  final _holderController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvcController = TextEditingController();

  CardType _cardType = CardType.empty;
  bool _saveCard = false;

  bool get _showNumber => widget.settings?.isCardNumberFieldVisible ?? true;
  bool get _showHolder => widget.settings?.isCardHolderFieldVisible ?? true;
  bool get _showDate => widget.settings?.isCardDateFieldVisible ?? true;
  bool get _showCvc => widget.settings?.isCardCVCFieldVisible ?? true;

  @override
  void initState() {
    super.initState();
    _numberController.addListener(() {
      final type = CardType.byPan(_numberController.text);
      if (type != _cardType) {
        setState(() => _cardType = type);
        // Re-validate CVC length rules when the brand changes.
        if (_cvcController.text.isNotEmpty) {
          _formKey.currentState?.validate();
        }
      }
    });
  }

  @override
  void dispose() {
    _numberController.dispose();
    _holderController.dispose();
    _expiryController.dispose();
    _cvcController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final expiry = CardUtils.parseExpiry(_expiryController.text);
    widget.onSubmit(CardFormResult(
      number: _numberController.text.replaceAll(RegExp(r'\D'), ''),
      holder: _holderController.text.trim(),
      expMonth: expiry?.month ?? '',
      expYear: expiry?.year ?? '',
      cvc: _showCvc && _cvcController.text.isNotEmpty
          ? _cvcController.text
          : null,
      saveCard: _saveCard,
    ));
  }

  String? _validateNumber(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return widget.labels.cardNumberRequired;
    if (!CardUtils.isValidCardNumber(digits)) {
      return widget.labels.cardNumberInvalid;
    }
    return null;
  }

  String? _validateExpiry(String? value) {
    if ((value ?? '').isEmpty) return widget.labels.expirationRequired;
    if (!CardUtils.isValidExpiry(value!)) {
      return widget.labels.expirationInvalid;
    }
    return null;
  }

  String? _validateCvc(String? value) {
    final code = value ?? '';
    final name = _cardType.securityCodeName;
    if (code.isEmpty) {
      // 0-length allowed (e.g. Maestro).
      if (_cardType.securityCodeLengths.contains(0)) return null;
      return widget.labels.securityCodeRequired.replaceFirst('%s', name);
    }
    if (!CardUtils.isValidSecurityCode(code, _cardType)) {
      return widget.labels.securityCodeInvalid.replaceFirst('%s', name);
    }
    return null;
  }

  String? _validateHolder(String? value) {
    if (!CardUtils.isValidHolder(value ?? '')) {
      return widget.labels.holderRequired;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.isProcessing ? null : _submit;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_showNumber)
            TextFormField(
              controller: _numberController,
              decoration: InputDecoration(
                labelText: widget.labels.cardNumber,
                hintText: '0000 0000 0000 0000',
                suffixIcon: _cardType == CardType.empty ||
                        _cardType == CardType.unknown
                    ? null
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          _cardType.cardName.toUpperCase(),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                suffixIconConstraints: const BoxConstraints(),
              ),
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.creditCardNumber],
              inputFormatters: [CardNumberInputFormatter()],
              validator: _validateNumber,
              textInputAction: TextInputAction.next,
            ),
          if (_showHolder) ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: _holderController,
              decoration: InputDecoration(labelText: widget.labels.holder),
              textCapitalization: TextCapitalization.characters,
              autofillHints: const [AutofillHints.creditCardName],
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r"[\p{L} .'-]",
                    unicode: true)),
              ],
              validator: _validateHolder,
              textInputAction: TextInputAction.next,
            ),
          ],
          if (_showDate || _showCvc) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_showDate)
                  Expanded(
                    child: TextFormField(
                      controller: _expiryController,
                      decoration: InputDecoration(
                        labelText: widget.labels.expiration,
                        hintText: 'MM/YY',
                      ),
                      keyboardType: TextInputType.number,
                      autofillHints: const [
                        AutofillHints.creditCardExpirationDate
                      ],
                      inputFormatters: [ExpiryDateInputFormatter()],
                      validator: _validateExpiry,
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                if (_showDate && _showCvc) const SizedBox(width: 16),
                if (_showCvc)
                  Expanded(
                    child: TextFormField(
                      controller: _cvcController,
                      decoration: InputDecoration(
                        labelText: _cardType.securityCodeName,
                      ),
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      autofillHints: const [
                        AutofillHints.creditCardSecurityCode
                      ],
                      inputFormatters: [
                        SecurityCodeInputFormatter(
                            _cardType.maxSecurityCodeLength),
                      ],
                      validator: _validateCvc,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                  ),
              ],
            ),
          ],
          if (widget.showSaveCardToggle) ...[
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(widget.labels.saveCard),
              value: _saveCard,
              onChanged: widget.isProcessing
                  ? null
                  : (value) => setState(() => _saveCard = value),
            ),
          ],
          const SizedBox(height: 24),
          if (widget.submitButton != null)
            widget.submitButton!(context, onPressed)
          else
            FilledButton(
              onPressed: onPressed,
              child: widget.isProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.labels.pay),
            ),
        ],
      ),
    );
  }
}

/// Extension: converts [CardFormResult] into a sendable [CreditCard].
///
/// The gateway expects raw card data in `POST payments` (the native
/// Android SDK sends it unencrypted too); RSA via `sdk.encryptCard()`
/// is only needed for server-side flows that require encrypted fields.
extension CardFormResultCard on CardFormResult {
  CreditCard toCreditCard() => CreditCard(
        number: number,
        holder: holder,
        expMonth: expMonth,
        expYear: expYear,
        cvc: cvc,
        saveCard: saveCard ? true : null,
      );
}
