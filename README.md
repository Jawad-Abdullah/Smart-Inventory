# Smart Inventory Management System

Smart Inventory is an offline-first Flutter mobile app for managing products,
categories, stock changes, and inventory history. Application data is stored
locally in SQLite on the device; there is no separate server or cloud account.

## Features

- Local account registration and sign-in, with Admin and Staff roles.
- Product and category management, including product search, filters, sorting,
  and paginated lists.
- Stock-in and stock-out operations with reasons and a stock-history log.
- Dashboard summaries for inventory, value, low stock, and recent activity.
- User management for administrators and password changes for signed-in users.
- Light, dark, and system theme choices.
- CSV export and local database backup/restore.
- Works offline after installation; authentication and inventory records are
  stored on the device.

## Technology

- Flutter with Dart and Material 3.
- Provider (`ChangeNotifier`) for UI state.
- SQLite via `sqflite` and `path`.
- `shared_preferences` for the login session and theme preference.
- `bcrypt` for password hashes.
- `csv`, `path_provider`, `share_plus`, and `file_picker` for export and backup
  workflows.

## Architecture

UI -> Provider -> Service -> Repository -> SQLite

- **UI:** Screens and reusable widgets render state and collect user input.
- **Provider:** ChangeNotifier classes expose state and user actions to the UI.
- **Service:** Applies business rules and validation.
- **Repository:** Owns parameterized SQL queries and database persistence.
- **SQLite:** Stores all users, categories, products, and stock history on the
  device.

## Database

The local database is created and upgraded by the database helper. Foreign-key
checks are enabled when the connection is configured.

| Table | Stored data |
|---|---|
| `users` | `id`, `name`, unique `email`, `password_hash`, `role` (`Admin` or `Staff`), and `created_at` |
| `categories` | `id` and unique `name` |
| `products` | `id`, `name`, unique `sku`, non-negative `quantity`, positive `price`, `category_id`, soft-delete flag `is_deleted`, `created_at`, and `updated_at` |
| `stock_history` | `id`, `product_id`, `user_id`, `change_amount`, non-negative `quantity_after`, `reason`, and `created_at` |

Product category and stock-history product/user references use foreign keys.
Password values are stored as bcrypt hashes, not plain text.

## Project structure

```text
lib/
  main.dart
  core/           Theme, constants, and validators
  data/
    database/     SQLite initialization, schema, seed, and migrations
    models/       User, Category, Product, and StockHistory models
    repositories/ SQL queries and local persistence
  providers/      ChangeNotifier state providers
  screens/        Login, dashboard, products, categories, profile, and more
  services/       Authentication, inventory, backup, export, and business rules
  widgets/        Shared UI components
test/             Unit and widget tests
docs/             Manual Android test checklist
android/          Android application and build configuration
```

## Run on an Android phone

1. Install Flutter and Android Studio with the Android SDK.
2. On the phone, enable **Developer options** and **USB debugging**, connect it
   by USB, and approve the computer's debugging prompt.
3. From the project root, check that Flutter sees the phone:

   ```shell
   flutter devices
   ```

4. Fetch packages and launch the app, replacing `<device-id>` with the Android
   device ID shown above:

   ```shell
   flutter pub get
   flutter run -d <device-id>
   ```

For an emulator, start an Android Virtual Device in Android Studio and run
`flutter run -d <emulator-id>`.

## Default administrator

The initial local database seeds this administrator:

- Email: `admin@inventory.com`
- Password: `Admin@123`

Change the default password after the first sign-in. Registration and all
inventory data are local to the installed app on that device.

## Tests and analysis

```shell
flutter test
flutter analyze
```

See [docs/test_cases.md](docs/test_cases.md) for the manual device checklist.

## Build an Android APK

From the project root:

```shell
flutter build apk --release
```

APK output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

The current Android Gradle configuration signs release builds with the debug
signing key so the APK can be sideloaded for testing. This is not a suitable
signing configuration for Play Store publication; configure a private release
keystore before distributing a production release.

## Known limitations

- There is no network synchronization or multi-device sharing; each device has
  its own database.
- Uninstalling or clearing app storage removes the local database. Use the
  backup workflow to preserve data before doing so.
- Restoring a backup replaces the current local database and signs the user
  out.
- Android release builds use the debug key until a release keystore is
  configured.

## Screenshots

Add screenshots from the running app here:

- Login: `<!-- screenshot placeholder -->`
- Dashboard: `<!-- screenshot placeholder -->`
- Products: `<!-- screenshot placeholder -->`
- Stock history: `<!-- screenshot placeholder -->`
