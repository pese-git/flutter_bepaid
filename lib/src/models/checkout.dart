import 'additional_fields.dart';
import 'enums.dart';
import 'travel.dart';

/// Checkout request: `POST checkouts` body is `{"checkout": {...}}`.
///
/// Port of `Checkout` and related request models from the Android SDK.
class Checkout with AdditionalFields {
  Checkout({
    required this.transactionType,
    required this.order,
    required this.settings,
    this.version = 2.1,
    this.test = false,
    this.attempts,
    this.dynamicBillingDescriptor,
    this.customer,
    this.paymentMethod,
    this.travel,
  });

  final double version;
  final bool test;
  final TransactionType transactionType;
  final int? attempts;
  final String? dynamicBillingDescriptor;
  final Order order;
  final CheckoutSettings settings;
  final Customer? customer;
  final PaymentMethod? paymentMethod;
  final Travel? travel;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'version': version,
        'test': test,
        'transaction_type': transactionType.value,
        'attempts': attempts,
        'dynamic_billing_descriptor': dynamicBillingDescriptor,
        'order': order.toJson(),
        'settings': settings.toJson(),
        'customer': customer?.toJson(),
        'payment_method': paymentMethod?.toJson(),
        'travel': travel?.toJson(),
      }));
}

/// Order details. [amount] is in minor currency units (cents).
class Order with AdditionalFields {
  Order({
    required this.amount,
    required this.currency,
    required this.description,
    this.trackingId,
    this.expiredAt,
    this.additionalData,
  });

  final int amount;
  final String currency;
  final String description;
  final String? trackingId;
  final String? expiredAt;
  final AdditionalData? additionalData;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'amount': amount,
        'currency': currency,
        'description': description,
        'tracking_id': trackingId,
        'expired_at': expiredAt,
        'additional_data': additionalData?.toJson(),
      }));

  factory Order.fromJson(Map<String, Object?> json) => Order(
        amount: (json['amount'] as num?)?.toInt() ?? 0,
        currency: json['currency'] as String? ?? '',
        description: json['description'] as String? ?? '',
        trackingId: json['tracking_id'] as String?,
        expiredAt: json['expired_at'] as String?,
        additionalData: json['additional_data'] is Map<String, Object?>
            ? AdditionalData.fromJson(
                json['additional_data'] as Map<String, Object?>)
            : null,
      );
}

class AdditionalData with AdditionalFields {
  AdditionalData({
    this.receiptText,
    this.contract,
    this.avsCvcVerification,
    this.cardOnFile,
  });

  final List<String>? receiptText;
  final List<Contract>? contract;
  final List<String>? avsCvcVerification;
  final CardOnFile? cardOnFile;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'receipt_text': receiptText,
        'contract': contract?.map((e) => e.value).toList(),
        'avs_cvc_verification': avsCvcVerification,
        'card_on_file': cardOnFile?.toJson(),
      }));

  factory AdditionalData.fromJson(Map<String, Object?> json) => AdditionalData(
        receiptText: (json['receipt_text'] as List?)?.cast<String>(),
        contract: (json['contract'] as List?)
            ?.map((e) => Contract.fromValue(e as String?))
            .whereType<Contract>()
            .toList(),
        avsCvcVerification:
            (json['avs_cvc_verification'] as List?)?.cast<String>(),
      );
}

class CardOnFile with AdditionalFields {
  CardOnFile({
    this.initiator = Initiator.merchant,
    this.type = CardOnFileType.delayedCharge,
  });

  final Initiator initiator;
  final CardOnFileType type;

  Map<String, Object?> toJson() => mergeCustomFields({
        'initiator': initiator.value,
        'type': type.value,
      });
}

/// Checkout settings (return URLs, language, save-card toggle...).
class CheckoutSettings with AdditionalFields {
  CheckoutSettings({
    this.returnUrl,
    this.successUrl,
    this.declineUrl,
    this.failUrl,
    this.cancelUrl,
    this.notificationUrl,
    this.verificationUrl,
    this.autoReturn,
    this.buttonText,
    this.buttonNextText,
    this.language,
    this.customerFields,
    this.saveCardPolicy,
  });

  /// If [returnUrl] is defined, successUrl and declineUrl can be ignored.
  final String? returnUrl;
  final String? successUrl;
  final String? declineUrl;
  final String? failUrl;
  final String? cancelUrl;
  final String? notificationUrl;
  final String? verificationUrl;
  final int? autoReturn;
  final String? buttonText;
  final String? buttonNextText;
  final Language? language;
  final CustomerFields? customerFields;
  final SaveCardPolicy? saveCardPolicy;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'return_url': returnUrl,
        'success_url': successUrl,
        'decline_url': declineUrl,
        'fail_url': failUrl,
        'cancel_url': cancelUrl,
        'notification_url': notificationUrl,
        'verification_url': verificationUrl,
        'auto_return': autoReturn,
        'button_text': buttonText,
        'button_next_text': buttonNextText,
        'language': language?.value,
        'customer_fields': customerFields?.toJson(),
        'save_card_toggle': saveCardPolicy?.toJson(),
      }));

  factory CheckoutSettings.fromJson(Map<String, Object?> json) =>
      CheckoutSettings(
        returnUrl: json['return_url'] as String?,
        successUrl: json['success_url'] as String?,
        declineUrl: json['decline_url'] as String?,
        failUrl: json['fail_url'] as String?,
        cancelUrl: json['cancel_url'] as String?,
        notificationUrl: json['notification_url'] as String?,
        verificationUrl: json['verification_url'] as String?,
        autoReturn: (json['auto_return'] as num?)?.toInt(),
        buttonText: json['button_text'] as String?,
        buttonNextText: json['button_next_text'] as String?,
      );
}

class SaveCardPolicy with AdditionalFields {
  SaveCardPolicy({this.customerContract});

  final bool? customerContract;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'customer_contract': customerContract,
      }));
}

class CustomerFields with AdditionalFields {
  CustomerFields({this.readOnly, this.visible});

  final List<ReadOnlyField>? readOnly;
  final List<VisibleField>? visible;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'read_only': readOnly?.map((e) => e.value).toList(),
        'visible': visible?.map((e) => e.value).toList(),
      }));
}

class Customer with AdditionalFields {
  Customer({
    this.ip,
    this.email,
    this.firstName,
    this.lastName,
    this.address,
    this.city,
    this.state,
    this.zip,
    this.phone,
    this.birthDate,
    this.country,
    this.deviceId,
  });

  final String? ip;
  final String? email;
  final String? firstName;
  final String? lastName;
  final String? address;
  final String? city;
  final String? state;
  final String? zip;
  final String? phone;
  final String? birthDate;
  final String? country;
  final String? deviceId;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'ip': ip,
        'email': email,
        'first_name': firstName,
        'last_name': lastName,
        'address': address,
        'city': city,
        'state': state,
        'zip': zip,
        'phone': phone,
        'birth_date': birthDate,
        'country': country,
        'device_id': deviceId,
      }));
}

class PaymentMethod with AdditionalFields {
  PaymentMethod({
    required this.types,
    required this.creditCard,
    this.erip,
  });

  final List<PaymentMethodType> types;
  final CreditCard creditCard;
  final Erip? erip;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'types': types.map((e) => e.value).toList(),
        'erip': erip?.toJson(),
        'credit_card': creditCard.toJson(),
      }));
}

class Erip with AdditionalFields {
  Erip({
    required this.orderId,
    required this.accountNumber,
    this.serviceNo,
    this.serviceInfo,
  });

  final String orderId;
  final String accountNumber;
  final int? serviceNo;
  final List<String>? serviceInfo;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'order_id': orderId,
        'account_number': accountNumber,
        'service_no': serviceNo,
        'service_info': serviceInfo,
      }));
}

/// Credit card data. Raw fields ([number], [cvc], [holder]) must be
/// RSA-encrypted before sending; alternatively use [token] of a saved card.
class CreditCard with AdditionalFields {
  CreditCard({
    this.number,
    this.cvc,
    this.holder,
    this.expMonth,
    this.expYear,
    this.token,
    this.saveCard,
  });

  final String? number;
  final String? cvc;
  final String? holder;
  final String? expMonth;
  final String? expYear;
  final String? token;
  final bool? saveCard;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'number': number,
        'verification_value': cvc,
        'holder': holder,
        'exp_month': expMonth,
        'exp_year': expYear,
        'token': token,
        'save_card': saveCard,
      }));

  factory CreditCard.fromJson(Map<String, Object?> json) => CreditCard(
        number: json['number'] as String?,
        holder: json['holder'] as String?,
        expMonth: json['exp_month'] as String?,
        expYear: json['exp_year'] as String?,
        token: json['token'] as String?,
        saveCard: json['save_card'] as bool?,
      );
}

/// Browser info required for 3-D Secure.
class BrowserInfo with AdditionalFields {
  BrowserInfo({
    required this.acceptHeader,
    required this.screenWidth,
    required this.screenHeight,
    required this.screenColorDepth,
    required this.windowWidth,
    required this.windowHeight,
    required this.language,
    required this.javaEnabled,
    required this.userAgent,
    required this.timeZone,
    required this.timeZoneName,
  });

  final String acceptHeader;
  final int screenWidth;
  final int screenHeight;
  final int screenColorDepth;
  final int windowWidth;
  final int windowHeight;
  final String language;
  final bool javaEnabled;
  final String userAgent;
  final int timeZone;
  final String timeZoneName;

  Map<String, Object?> toJson() => mergeCustomFields({
        'accept_header': acceptHeader,
        'screen_width': screenWidth,
        'screen_height': screenHeight,
        'screen_color_depth': screenColorDepth,
        'window_width': windowWidth,
        'window_height': windowHeight,
        'language': language,
        'java_enabled': javaEnabled,
        'user_agent': userAgent,
        'time_zone': timeZone,
        'time_zone_name': timeZoneName,
      });
}

/// Body of `POST checkouts`.
class TokenCheckoutData with AdditionalFields {
  TokenCheckoutData({required this.checkout});

  final Checkout checkout;

  Map<String, Object?> toJson() => mergeCustomFields({
        'checkout': checkout.toJson(),
      });
}

/// Body of `POST payments`.
class PaymentRequest with AdditionalFields {
  PaymentRequest({required this.request});

  final PaymentRequestData request;

  Map<String, Object?> toJson() => mergeCustomFields({
        'request': request.toJson(),
      });
}

class PaymentRequestData with AdditionalFields {
  PaymentRequestData({
    required this.token,
    this.paymentMethod = PaymentMethodType.creditCard,
    this.creditCard,
    this.browserInfo,
  });

  final String token;
  final PaymentMethodType paymentMethod;
  final CreditCard? creditCard;
  final BrowserInfo? browserInfo;

  Map<String, Object?> toJson() => mergeCustomFields(compact({
        'token': token,
        'payment_method': paymentMethod.value,
        'credit_card': creditCard?.toJson(),
        'browser': browserInfo?.toJson(),
      }));
}
