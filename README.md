# Khata Split

An offline Flutter app for splitting shared expenses with flatmates, on trips or at dinners, in Pakistani rupees. Add who paid for what, and it shows who owes whom and the fewest payments that settle the group.

**Live demo:** [umair935.github.io/khata-split/](https://umair935.github.io/khata-split/)

[![Flutter CI](https://github.com/umair935/khata-split/actions/workflows/flutter.yml/badge.svg)](https://github.com/umair935/khata-split/actions/workflows/flutter.yml)
![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3-0175C2?style=flat&logo=dart&logoColor=white)
![Material 3](https://img.shields.io/badge/Material-3-757575?style=flat&logo=materialdesign&logoColor=white)
![Offline](https://img.shields.io/badge/works-offline-1B7F5B?style=flat)

<p align="center"><img src="docs/images/poster.jpg" alt="Khata Split overview" width="460"></p>

## Screenshots

<p>
  <img src="docs/images/01-a-group-for-every-shared-bill.jpg" alt="A group for every shared bill" width="49%">
  <img src="docs/images/02-add-an-expense-in-seconds.jpg" alt="Add an expense in seconds" width="49%">
  <img src="docs/images/03-every-expense-in-one-list.jpg" alt="Every expense in one list" width="49%">
  <img src="docs/images/04-who-owes-and-who-gets-money-back.jpg" alt="Who owes and who gets money back" width="49%">
  <img src="docs/images/05-settle-up-with-the-fewest-payments.jpg" alt="Settle up with the fewest payments" width="49%">
</p>

## Features

- Groups with their own members, for example "Flat 4B" or "Murree trip"
- Three ways to split an expense: equally between selected people, by exact amounts, or by percentage
- Live hint while adding an expense: each person's share, or how much is still left to assign
- Balances: who gets money back and who owes, per person
- Settle up: the fewest payments that clear every balance, with a button to record each payment once it is made
- Swipe an expense away to delete it, with undo
- Members who appear in an expense or payment cannot be removed by accident
- Everything is stored on the device; no account or internet needed
- Light and dark theme following the system setting

## How the money works

- Amounts are stored as whole paisa (`int`), never as `double`, so 0.1 + 0.2 problems cannot happen.
- **Equal split:** Rs 10 between three people is Rs 3.34, 3.33 and 3.33. The leftover paisa go one each to the first people, so the shares always add up to the total.
- **Percentage split:** percentages are stored as basis points (100% = 10000) and divided with the largest-remainder method, again adding up exactly.
- **Settle up:** each member's net balance is what they paid minus what they owe. The app repeatedly matches the person who owes the most with the person owed the most, which never needs more than n - 1 payments for n people.

The logic lives in `lib/src/ledger.dart` and has no Flutter dependency, so it is covered by plain unit tests, including 500 randomly generated groups that must always balance to zero.

## Project structure

```
lib/
  main.dart                      loads saved data and starts the app
  src/
    app.dart                     MaterialApp and themes
    ledger.dart                  splitting, balances and settle-up
    money.dart                   rupee formatting and input parsing
    models/group.dart            Group, Member, Expense, Settlement (JSON)
    data/khata_store.dart        ChangeNotifier state, saved with shared_preferences
    screens/                     groups, group detail, add expense, members
    widgets/dialogs.dart         text input and confirmation dialogs
test/
  ledger_test.dart  money_test.dart  store_test.dart  widget_test.dart
```

State is a single `ChangeNotifier` (`KhataStore`) listened to with `ListenableBuilder`, so there is no state-management package to learn. Storage sits behind a small interface, which the tests replace with an in-memory version.

## Getting started

Requires Flutter 3.47 or newer. Material widgets come from the standalone [`material_ui`](https://pub.dev/packages/material_ui) package rather than the deprecated `package:flutter/material.dart`.

```bash
git clone https://github.com/umair935/khata-split.git
cd khata-split
flutter create . --platforms=android,ios,web   # generates the platform folders
flutter pub get
flutter run
```

`flutter create .` only adds files that are missing; it does not touch `lib/` or `test/`.

## Tests

```bash
flutter test
```

GitHub Actions runs `flutter analyze` and `flutter test` on every push and pull request, then builds the web app and a release APK and uploads both as workflow artifacts.

## Author

**Umair Aslam** · [GitHub](https://github.com/umair935) · [Portfolio](https://umair935-portfolio.vercel.app)
