# Mini Shop

Mini Shop is an Android Flutter take-home project. It uses the public DummyJSON products API for the catalog and product details, and stores the cart and theme locally.

## Run on Android

Verified with **Flutter 3.50.1 stable** and **Dart 3.14.0**. Start an Android emulator or connect an Android device. From the directory containing `pubspec.yaml`, run:

```sh
flutter pub get
flutter run
```

Internet access is needed for live products. DummyJSON requires no API key or environment configuration.

## Screenshots

Captured from the release APK on an Android 36 emulator.

| Catalog | Product details | Cart |
| --- | --- | --- |
| <img src="docs/screenshots/01-catalog.png" width="220" alt="Mini Shop catalog with search, category chips, and a two-column grid of products"> | <img src="docs/screenshots/02-product-details.png" width="220" alt="Product details with a swipeable gallery, stock, and discounted and original prices"> | <img src="docs/screenshots/03-cart.png" width="220" alt="Cart with quantity controls, a remove action, line totals, and the grand total"> |

| Checkout | Order confirmation |
| --- | --- |
| <img src="docs/screenshots/04-checkout.png" width="220" alt="Checkout summary showing subtotal, five-dollar delivery, and the order total"> | <img src="docs/screenshots/05-order-success.png" width="220" alt="Order placed confirmation with a Back to shop button"> |

## Features

- Browse a two-column grid with thumbnails, titles, USD prices, and ratings. Pagination loads 10 products per request.
- Search the API with a 400 ms debounce, filter with API-supplied category chips, and pull to refresh. The catalog has loading, empty, offline, and retry states.
- Swipe through product images and see the brand, rating, stock, description, and discount with the original price struck through.
- Add to the cart, change quantities within stock limits, and remove items. The app-bar badge counts units, and the cart survives restarts.
- Review the subtotal, fixed **$5.00** delivery charge, and total. The simulated order clears the saved cart before confirmation.
- Switch between light and dark themes. Product images use a shared Hero transition, disk caching on Android, and reduced-motion-aware shimmer placeholders.

## State and project structure

**Riverpod** keeps state and dependencies outside widgets. Tests replace the API and local storage through provider overrides, so they can exercise retries, stale responses, and failed saves without relying on the network or device storage. Dio handles product requests. Shared Preferences stores cart snapshots and the selected theme.

```text
lib/
  app/                   App entry widget and theme selection
  core/                  Material 3 theme and USD formatting
  shared/widgets/        Reusable buttons, cards, and price rows
  features/
    products/            Catalog and details domain, data, and presentation
    cart/                Cart rules, persistence, state, and UI
    checkout/            Checkout and confirmation screens
    settings/            Theme preference storage and UI
test/                    Unit and widget tests with controlled dependencies
docs/screenshots/        Android release screenshots
```

The catalog ignores stale responses when the search or category changes. The catalog, details, and cart share the same rounded unit price in cents, so line totals and checkout use the price the shopper sees.

## Checks and release APK

```sh
flutter analyze
flutter test
flutter build apk --release
```

The APK is generated at `build/app/outputs/flutter-apk/app-release.apk`. It requires Android 7.0 or later and uses the scaffold's debug signing certificate for installation and evaluation. Store-distribution signing and iOS testing are outside this submission.

To install the built APK on a connected Android emulator or device, run:

```sh
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## Scope

Checkout is a local simulation that uses the saved stock snapshot. Android is the verified platform.
