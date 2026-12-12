<div align="center">

<img src="logo_with_name.png" alt="Smart Inventory" width="420">

### Manage your shop stock easily, even without internet.

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![SQLite](https://img.shields.io/badge/SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white)
![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)
![Offline](https://img.shields.io/badge/Works-Offline-1F8068?style=for-the-badge)

</div>

---

## About

**Smart Inventory** is a mobile app that helps shop owners keep track of their products, stock levels and stock history. Everything is stored **on the phone** using SQLite, so it works fully **offline** and needs no server or internet connection.

## Features

| | Feature | Description |
|---|---|---|
| 🔐 | **Secure login** | Passwords are hashed with bcrypt, and the session is remembered |
| 🗂️ | **Categories** | Group products into categories |
| 📦 | **Products** | Add, edit and remove products with SKU, price, quantity and category |
| 🔎 | **Search and filters** | Search by name or SKU, filter by category, sort by price or quantity |
| ➕➖ | **Stock in / out** | Update stock with a reason. Quantity can never go below zero |
| 🕘 | **Stock history** | Every change is saved with the user, amount and time |
| ⚠️ | **Low-stock alerts** | Warning badge, banner and phone notification when stock is low |
| 📊 | **Dashboard** | Total products, stock value, low and out-of-stock items, recent activity |
| 📤 | **CSV export** | Export inventory and history reports and share them |
| 🌗 | **Dark mode** | Light, Dark or System theme |
| 💾 | **Backup and restore** | Save and restore your data safely |

## Screenshots

<div align="center">

| Login | Dashboard | Products |
|:---:|:---:|:---:|
| <img src="docs/screenshots/login.png" width="220"> | <img src="docs/screenshots/dashboard.png" width="220"> | <img src="docs/screenshots/products.png" width="220"> |

| Product details | Stock in / out | History |
|:---:|:---:|:---:|
| <img src="docs/screenshots/details.png" width="220"> | <img src="docs/screenshots/stock.png" width="220"> | <img src="docs/screenshots/history.png" width="220"> |

</div>

> Add your screenshots to `docs/screenshots/` with the names above.

## Tech stack

| Part | Technology |
|---|---|
| Language | Dart |
| Framework | Flutter (Material 3) |
| State management | Provider |
| Local database | SQLite (`sqflite`) |
| Session and theme storage | `shared_preferences` |
| Password hashing | `bcrypt` |
| Export and sharing | `csv`, `path_provider`, `share_plus` |

## Architecture

```text
UI (screens, widgets)
   -> Providers (state)
      -> Services (business rules: auth, stock)
         -> Repositories (SQL queries)
            -> SQLite database (on the phone)
```

The code follows a few simple rules: parameterized SQL only, no SQL inside widgets, passwords are never stored in plain text, stock quantity changes only through the stock service (inside one database transaction), and every screen handles loading, error and empty states.

## Project structure

```text
lib/
├── main.dart
├── core/            theme, constants, validators
├── data/
│   ├── database/    database setup, tables, seed data
│   ├── models/      User, Category, Product, StockHistory
│   └── repositories/ SQL queries
├── services/        auth, stock, export
├── providers/       app state
├── screens/         one folder per feature
└── widgets/         reusable widgets
test/                unit and widget tests
docs/                screenshots and test cases
```

## Database

| Table | Main columns |
|---|---|
| `users` | id, name, email, password_hash, role, created_at |
| `categories` | id, name |
| `products` | id, name, sku, quantity, price, category_id, is_deleted, created_at, updated_at |
| `stock_history` | id, product_id, user_id, change_amount, quantity_after, reason, created_at |

## Getting started

**Requirements:** [Flutter SDK](https://docs.flutter.dev/get-started/install), VS Code or Android Studio, and an Android phone with USB debugging (or an emulator).

**Run on your phone**

1. On the phone open **Settings > About phone** and tap **Build number** 7 times.
2. Open **Developer options** and turn on **USB debugging**.
3. Connect the phone with a USB cable, choose **File transfer**, and tap **Allow**.
4. In the project folder run:

```bash
flutter pub get
flutter devices
flutter run
```

**Default login**

| Email | Password |
|---|---|
| `admin@inventory.com` | `Admin@123` |

Please change the password after your first login.

**Build an APK**

```bash
flutter build apk --release
```

The APK is created at `build/app/outputs/flutter-apk/app-release.apk`.

**Run tests**

```bash
flutter analyze
flutter test
```

## Roadmap

- [x] Project setup and database
- [ ] Login and register
- [ ] Categories and products
- [ ] Search, filter, sort and pagination
- [ ] Stock management and history
- [ ] Dashboard and CSV export
- [ ] Dark mode, backup and restore
- [ ] Final tests and release APK

## Developer

<div align="center">

**Jawad Abdullah Khan**

Flutter and Dart developer

[![GitHub](https://img.shields.io/badge/GitHub-Jawad--Abdullah-181717?style=for-the-badge&logo=github)](https://github.com/Jawad-Abdullah)

</div>
