# flutter_bepaid

Flutter/Dart SDK для приёма платежей через платёжный шлюз **beGateway (bePaid)**.

Пакет — порт ядра официального [begateway-android-sdk](https://github.com/begateway/begateway-android-sdk)
на чистый Dart + Flutter: клиент checkout API, форма банковской карты,
3-D Secure в WebView, сохранённые карты и RSA-шифрование данных карты.
Собственного нативного кода нет — вся логика реализована средствами Dart и Flutter.

> Разработано с помощью **CodeLab + qwen4**.

## Возможности

- ✅ Checkout API: создание токена платежа, оплата картой, статус платежа, Google Pay endpoint
- ✅ Форма карты на Flutter: маски ввода, определение бренда по PAN (Visa, Mastercard,
  Мир, Белкарт, Amex, Maestro и др. — 20 брендов), Luhn-валидация, настройка видимости полей
- ✅ 3-D Secure: страница WebView, автоматическое определение возврата, поллинг статуса
- ✅ Сохранённые карты: локальное хранение (SharedPreferences), список карт, оплата в один тап
- ✅ RSA-шифрование данных карты публичным ключом магазина (RSA/ECB/PKCS1Padding)
- ✅ Кастомные поля запросов (`addCustomField`) — как `AdditionalFields` в Android SDK
- ✅ События платежа через `Stream` (`TokenReadyEvent`, `PaymentFinishedEvent`)
- 🚧 Google Pay (через плагин `pay`) и NFC-сканирование — в планах

## Установка

Добавьте в `pubspec.yaml`:

```yaml
dependencies:
  flutter_bepaid:
    git:
      url: https://github.com/pese-git/flutter_bepaid.git
```

Для Android добавьте разрешение в `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

## Быстрый старт

### 1. Инициализация SDK

```dart
import 'package:flutter_bepaid/flutter_bepaid.dart';

final sdk = BepaidSdk(BepaidSettings(
  endpoint: 'https://checkout.bepaid.by/ctp/api/', // endpoint вашего магазина
  publicKey: '<публичный ключ магазина>',           // Base64 X509 RSA
  isDebugMode: true,
  // видимость полей формы карты:
  isCardNumberFieldVisible: true,
  isCardHolderFieldVisible: true,
  isCardDateFieldVisible: true,
  isCardCVCFieldVisible: true,
));
```

### 2. Получение токена платежа

```dart
final tokenData = await sdk.getPaymentToken(TokenCheckoutData(
  checkout: Checkout(
    test: true, // true только для тестового режима
    transactionType: TransactionType.payment,
    order: Order(
      amount: 100,               // в минорных единицах (копейки/центы)
      currency: 'USD',
      description: 'Описание платежа',
      trackingId: 'order-123',
    ),
    settings: CheckoutSettings(
      returnUrl: 'https://your-site.com/return',
      autoReturn: 0,
      saveCardPolicy: SaveCardPolicy(customerContract: true), // показать "Сохранить карту"
    ),
  ),
));

final token = tokenData.checkout.token;
```

Токен можно получить и на своём сервере, тогда передайте его в SDK:

```dart
sdk.setCheckoutToken(token);
```

### 3. Оплата картой (полный поток с формой и 3DS)

```dart
final result = await runCardPaymentFlow(
  context,
  sdk: sdk,
  paymentToken: token,
  showSaveCardToggle: true,
);

if (result != null) {
  switch (result.status) {
    case ResponseStatus.success:
      // оплата прошла; result.cardToken — токен сохранённой карты (если сохраняли)
    case ResponseStatus.failed:
    case ResponseStatus.error:
      // отказ: result.message
    case ResponseStatus.canceled:
      // пользователь отменил 3-D Secure
    default:
      // incomplete / timeOut — проверьте статус позже
  }
}
```

`runCardPaymentFlow` сам: показывает форму карты → отправляет платёж →
при необходимости открывает 3-D Secure в WebView → дожидается финального статуса.

### 4. Оплата сохранённой картой

Карта сохраняется автоматически после успешной оплаты с включённым
переключателем «Сохранить карту».

```dart
final card = await showSavedCardsSheet(
  context,
  storage: sdk.savedCardStorage,
);
if (card != null) {
  final result = await payWithSavedCard(
    context,
    sdk: sdk,
    paymentToken: token,
    card: card,
    cvc: '123', // если бренд требует CVC
  );
}
```

### 5. События платежа

```dart
sdk.events.listen((event) {
  switch (event) {
    case TokenReadyEvent(:final token):
      print('Токен получен: $token');
    case PaymentFinishedEvent(:final response, :final cardToken):
      print('Платёж завершён: ${response.status.value} — ${response.message}');
  }
});
```

### Низкоуровневый API

Можно работать без UI, напрямую:

```dart
// своя форма/данные карты:
final response = await sdk.payWithCard(PaymentRequest(
  request: PaymentRequestData(
    token: token,
    creditCard: CreditCard(
      number: '4200000000000000',
      holder: 'IVAN IVANOV',
      expMonth: '12',
      expYear: '30',
      cvc: '123',
    ),
    browserInfo: browserInfoFromContext(context), // нужен для 3DS
  ),
));

if (response.requiresThreeDS) {
  final outcome = await ThreeDSPage.show(
    context,
    threeDSUrl: response.threeDSUrl!,
    resultUrl: response.resultUrl!,
  );
  if (outcome == ThreeDSOutcome.completed) {
    final status = await sdk.checkPaymentStatus(); // поллинг 60с / 5с
  }
}

// RSA-шифрование (для серверных сценариев, где шлюз ждёт шифрованные поля):
final encrypted = sdk.encryptData('4200000000000000');
```

### Кастомные поля запроса

Любая модель запроса поддерживает произвольные поля, как в Android SDK:

```dart
final checkout = Checkout(...)
  ..addCustomField('customField', 'value');
checkout.order.addCustomField('orderCustomKey', true);
```

### Локализация формы

```dart
runCardPaymentFlow(
  context,
  sdk: sdk,
  paymentToken: token,
  labels: const CardFormLabels(
    cardNumber: 'Номер карты',
    expiration: 'Срок действия',
    holder: 'Имя на карте',
    saveCard: 'Сохранить карту',
    pay: 'Оплатить',
  ),
);
```

## Example-приложение

В каталоге [`example/`](example/) — приложение для ручной проверки:

```sh
cd example
flutter run
```

Позволяет получить токен, оплатить картой, пройти 3DS и оплатить
сохранённой картой на демо-магазине bePaid. Тестовые карты:

| Карта | Ключ магазина | Результат |
|---|---|---|
| 4200 0000 0000 0000 | без 3DS | успешная оплата |
| 4005 5500 0000 0019 | без 3DS | отказ |
| 4012 0010 3714 1112 | с 3DS | страница 3-D Secure* |

CVC `123`, любой будущий срок, держатель `IVAN IVANOV`.

\* Публичный демо-магазин с 3DS сейчас завершает эту карту статусом
`failed — Unable to verify` на стороне шлюза; для успешного 3DS-челленджа
используйте собственный магазин с включённым 3DS.

## Структура пакета

```
lib/
  flutter_bepaid.dart            # публичный API
  src/
    api/api_client.dart          # HTTP-клиент: checkouts, payments, google_pay
    crypto/rsa.dart              # RSA-шифрование (pointycastle)
    models/                      # модели запросов/ответов, enums, custom fields
    sdk.dart                     # BepaidSdk: фасад, события, поллинг статуса
    storage/saved_cards.dart     # хранилище сохранённых карт
    ui/
      card_form.dart             # форма карты
      card_type.dart             # 20 брендов: паттерны, длины, маски, Luhn
      card_utils.dart            # валидация и форматирование
      card_formatters.dart       # input formatters
      three_ds_page.dart         # 3-D Secure WebView
      payment_flow.dart          # runCardPaymentFlow
      saved_cards_sheet.dart     # список сохранённых карт + оплата
      browser_info.dart          # BrowserInfo для 3DS
test/                            # 59 юнит/виджет-тестов
example/                         # демо-приложение (Android/iOS)
```

## Зависимости

| Пакет | Назначение |
|---|---|
| `http` | HTTP-клиент |
| `pointycastle` | RSA-шифрование (чистый Dart) |
| `webview_flutter` | страница 3-D Secure |
| `shared_preferences` | хранение сохранённых карт |

## Тесты

```sh
flutter analyze
flutter test          # 59 тестов
cd example && flutter test
```

## Инструменты разработки

Проект разработан с помощью **CodeLab + qwen4** — AI-агента для разработки:
изучение референсного Android SDK, проектирование API, реализация на Dart/Flutter,
написание тестов, сборка и живой прогон example-приложения на Android-эмуляторе
(включая реальные платежи через демо-магазин bePaid) выполнялись агентом
в диалоговом режиме с проверками анализатором, тестами и UI-автоматизацией.

- Flutter 3.47 / Dart 3.13
- Референс: [begateway-android-sdk](https://github.com/begateway/begateway-android-sdk) (MIT)

## Лицензия

MIT
