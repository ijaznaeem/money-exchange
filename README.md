# Akmal Currency Exchange

A bilingual Flutter application for managing currency-exchange transactions on Android. The app works offline and stores accounts, customers, and transaction records locally in SQLite.

## Features

- English and Spanish interface with the selected language remembered between launches
- Local account registration and sign-in with SHA-256 password hashing
- Dashboard with daily activity, exchanged EUR, historical totals, and recent transactions
- Currency exchange form with editable exchange rates, fees, notes, and automatic payout calculation
- Local customer directory with search, exchange count, and total volume
- Transaction reports with customer, identity number, receipt, and currency search
- Dedicated receipt page after each transaction
- Receipt access from transaction reports
- Android receipt printing using an 80 mm PDF layout
- Receipt sharing as a high-resolution PNG through the Android share sheet
- Offline SQLite persistence

## Demo account

```text
Username: admin
Password: admin123
```

The demo account is created automatically the first time the local database is initialized. Additional local accounts can be created from the login screen.

## Requirements

- Flutter 3.38 or later
- Dart 3.10 or later
- Android SDK and a connected Android device, emulator, or Windows Subsystem for Android

Check the development environment with:

```bash
flutter doctor
flutter devices
```

## Run the application

Install dependencies:

```bash
flutter pub get
```

Run on the default connected device:

```bash
flutter run
```

Run on a specific device:

```bash
flutter run -d <device-id>
```

For WSA, use the device ID displayed by `flutter devices`, for example:

```bash
flutter run -d 127.0.0.1:58526
```

## Build for Android

Create a debug APK:

```bash
flutter build apk --debug
```

Create a release APK:

```bash
flutter build apk --release
```

Generated APK files are written to:

```text
build/app/outputs/flutter-apk/
```

A production release must be configured with an Android signing key before distribution.

## Local data

The SQLite database is named `akmal_exchange.db` and is stored in the application's private Android data directory. It contains:

- `users` — local application accounts
- `customers` — customer identity and address details
- `transactions` — exchange amounts, rates, fees, receipt numbers, notes, and timestamps

The selected language is stored separately in local application preferences. Uninstalling the app or clearing its Android storage removes this local data.

## Project structure

```text
lib/
  main.dart                 Application startup and root configuration
  src/
    database.dart           SQLite schema and data access
    localization.dart       English/Spanish selection and persistence
    login_screen.dart       Authentication and account creation
    shell.dart              Dashboard, exchanges, reports, receipts, printing and sharing
    theme.dart              Application colors and Material theme
android/                    Android platform project
test/                       Flutter widget tests
```

## Validation

Run static analysis and tests before building:

```bash
flutter analyze
flutter test
```
