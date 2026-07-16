# Akmal Currency Exchange

A bilingual Flutter application for managing currency-exchange transactions on Android. The app works offline and stores accounts, customers, and transaction records locally in SQLite.

## Features

- English and Spanish interface with the selected language remembered between launches
- Branded application drawer with workspace navigation, account identity, backup management, and About page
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
- Manual backups to `Documents/Akmal Currency Exchange`
- Daily scheduled local backups that survive application uninstall
- Automatic local-backup detection and restoration after reinstall
- Android cloud backup and device-transfer support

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

## Backup and restore

Use the app-bar menu after signing in to create a backup immediately or view the latest backup status. Daily backup is scheduled automatically through Android WorkManager.

The dedicated **Backup & Restore** page in the application drawer provides:

- Latest local-backup timestamp, size, and folder status
- Manual local backup and confirmed local restore
- Off, daily, and weekly local scheduling
- Manual Android cloud-backup requests
- Explanations of Android Auto Backup, device transfer, and platform timing limits

The local backup archive is stored at:

```text
Documents/Akmal Currency Exchange/akmal_exchange_latest.backup.zip
```

This public Documents file remains after the app is uninstalled. On a fresh installation, the app checks for this archive before opening SQLite and restores it automatically when the private database does not exist.

Android 11+ requires the user to grant “all files access” once per installation so a newly installed copy can discover a backup created by the previous installation. The app displays this setup step before opening its database and limits its own file operations to the backup folder. Google Play restricts use of `MANAGE_EXTERNAL_STORAGE`; a Play Store release may require policy approval or a user-driven Storage Access Framework restore flow instead.

Android Auto Backup is also enabled for the database on supported devices. Android 11 and older use `backup_rules.xml`; Android 12 and newer use `data_extraction_rules.xml` for cloud backup and device transfer. Android controls cloud-backup timing and normally runs it while the device is idle, charging, and connected to Wi-Fi.

The backup contains customer identity data and transaction history. Protect access to the device and exported backup file accordingly.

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
