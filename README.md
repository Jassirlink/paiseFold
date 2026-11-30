# PaisaFold

PaisaFold is an Android expense manager for one personal INR ledger. Record income and expenses, review monthly totals and recent entries, and use date groups, filters, and search to find and update transactions. The app opens with an empty ledger and works offline from the first launch.

## Set up and run

The project was initialized with Flutter 3.47.8 stable and Dart 3.13.7. Use an Android SDK, an emulator or connected device, and the Android toolchain reported by `flutter doctor -v`. First-time development setup can download build dependencies. The installed app uses bundled fonts, artwork, and SQLite.

```sh
flutter doctor -v
flutter pub get
dart run build_runner build
flutter run -d <android-device-id>
```

Get the device ID with `flutter devices`. The Android application ID is `app.paisafold` and the current package version is `0.1.0+1`.

## Check and build

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

The debug APK is generated at `build/app/outputs/flutter-apk/app-debug.apk`. To smoke-test a fresh install, add a salary and a food expense, compare the saved amounts with the monthly totals and history, edit and delete an entry, then force-stop and relaunch to check the remaining entry and theme.

## Project layout

| Path | Responsibility |
| --- | --- |
| `lib/app/` | Theme selection, navigation, and editor routes |
| `lib/core/database/ledger.drift` | SQLite tables, constraints, indices, and reactive read queries |
| `lib/core/database/ledger_database.dart` | Database version, category seeding, and migration policy |
| `lib/core/di/` | GetIt registrations |
| `lib/features/` | Dashboard, transaction, and settings domain interfaces, Drift repositories, and Cubit-backed screens |
| `drift_schemas/ledger/` | Checked-in Drift schema snapshots |
| `test/` | Money, calendar, database, Cubit, widget, and app-flow checks |

Drift compiles the SQL and generates the database bindings. Dashboard totals and the five most recent entries come from one reactive query, and history filters use bound query parameters. [Drift setup guide](https://drift.simonbinder.eu/setup/)

## Ledger rules

- The editor starts with Expense selected and the device’s current calendar date. After adding an entry, the originating tab shows its month. Each tab keeps its month and scroll state when switching destinations.
- Amount entry accepts plain digits with up to two decimal places, such as `125.50`. The per-entry range is ₹0.01 to ₹9,99,99,999.99. The app displays Indian digit grouping and calculates totals using integer paise.
- A transaction date is a Gregorian calendar key from 1900 through 9999. Month queries use an inclusive start and an exclusive end. Creation and update timestamps are UTC epoch milliseconds.
- Notes can contain up to 250 characters. Optional payment methods are Cash, UPI, Card, Bank transfer, and Other.
- Entries and the theme preference live in a SQLite file in Android’s app-private storage. Android backup and device-transfer rules exclude the ledger. Clearing app data or uninstalling removes the local ledger. [Android backup documentation](https://developer.android.com/identity/data/autobackup)
- Manrope is bundled under the SIL Open Font License. The license is in `assets/fonts/Manrope-OFL.txt`. [Manrope project](https://github.com/google/fonts/tree/main/ofl/manrope)

## Schema changes

The current schema is version 1. `dart run drift_dev make-migrations` generates snapshots using `build.yaml`. Commit the generated Dart bindings and keep each released snapshot, including `drift_schemas/ledger/drift_schema_v1.json`.

For a future schema change, increment `schemaVersion`, regenerate the bindings and snapshots, and implement the generated step-by-step migrations. Preserve IDs, category references, dates, timestamps, and exact minor units when altering tables or backfilling columns. Run each upgrade in a transaction and verify foreign keys and retained entries against fixtures from every supported prior version. An unsupported schema version fails to open with the existing file intact. [Drift migration guide](https://drift.simonbinder.eu/migrations/)

## Roadmap

### Stage 2

Monthly/category budgets and spending insights.

### Stage 3

CSV export and versioned local backup/restore, including validation and safe failure handling.

### Stage 4

Recurring transactions, optional local reminders, and Play Store release preparation.
