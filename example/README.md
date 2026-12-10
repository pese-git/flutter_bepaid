# flutter_bepaid example

Manual test app for the `flutter_bepaid` SDK.

## Run

```sh
cd example
flutter run
```

Requires a connected Android device/emulator or iOS simulator.

## What it does

- Configures the SDK: endpoint, demo public store keys (with/without
  3-D Secure), test mode, amount/currency/description.
- **Get token & pay with card** — creates a checkout token and opens
  the card form; handles 3-D Secure in a WebView and polls the status.
- **Pay with saved card** — lists locally saved cards (a card is saved
  after a successful payment with the "Save card" toggle on) and pays
  with the selected card token.
- Shows the checkout token and a live event log
  (`TokenReadyEvent` / `PaymentFinishedEvent`).

## Test cards (demo stores)

| Card | Key | Result |
|---|---|---|
| 4200 0000 0000 0000 | 3DS off | success |
| 4005 5500 0000 0019 | 3DS off | declined |
| 4012 0010 3714 1112 | 3DS on | 3-D Secure challenge* |

\* The 3DS demo store currently finalizes this card as
`failed — Unable to verify` inside the gateway's own widget page
(the SDK correctly opens the page, detects the result URL and reports
the final status). Use your own 3DS-enabled store to test a successful
challenge.

CVC `123`, any future expiry, holder `IVAN IVANOV`.

> Demo keys are taken from the public
> [begateway-android-sdk](https://github.com/begateway/begateway-android-sdk)
> sample. Replace endpoint and public key with your own store values
> for real integration testing.
