# 📦 Smart Inventory Management System

\<p align="center">   \<img src="[https://img.shields.io/badge/Flutter-Framework-02569B?style=for-the-badge&logo=flutter&logoColor=white](https://img.shields.io/badge/Flutter-Framework-02569B?style=for-the-badge\&logo=flutter\&logoColor=white)" />   \<img src="[https://img.shields.io/badge/Dart-Language-0175C2?style=for-the-badge&logo=dart&logoColor=white](https://img.shields.io/badge/Dart-Language-0175C2?style=for-the-badge\&logo=dart\&logoColor=white)" />   \<img src="[https://img.shields.io/badge/SQLite-Database-003B57?style=for-the-badge&logo=sqlite&logoColor=white](https://img.shields.io/badge/SQLite-Database-003B57?style=for-the-badge\&logo=sqlite\&logoColor=white)" />   \<img src="[https://img.shields.io/badge/Provider-State%20Management-7B1FA2?style=for-the-badge](https://img.shields.io/badge/Provider-State%20Management-7B1FA2?style=for-the-badge)" /> \</p>

\<p align="center">   \<strong>Manage Smarter. Track Better. Stay Organized.\</strong> \</p>

\<p align="center">
&#x20; A modern, offline-first inventory management application designed to simplify product management, stock tracking, and inventory operations.
\</p>

---

## ✨ Overview

**Smart Inventory** is a Flutter-based mobile application that provides an organized and efficient way to manage inventory without requiring an internet connection or cloud server.

The application uses SQLite for local data storage and Provider for state management, offering a smooth inventory management experience with separate Admin and Staff roles.

## 🚀 Key Features

| Feature                | Description                                                              |
| ---------------------- | ------------------------------------------------------------------------ |
| 🔐 Authentication      | Local registration and login with Admin and Staff roles                  |
| 📊 Dashboard           | Inventory statistics, stock value, low-stock alerts, and recent activity |
| 📦 Product Management  | Add, update, delete, search, and manage products                         |
| 🗂️ Categories         | Organize inventory using product categories                              |
| 📥 Stock In            | Record incoming stock with reasons                                       |
| 📤 Stock Out           | Track outgoing stock and maintain stock history                          |
| 📈 Stock History       | View previous inventory movements                                        |
| 👥 User Management     | Manage users and account permissions                                     |
| 🌙 Theme Customization | Light, Dark, and System themes                                           |
| 📄 CSV Export          | Export inventory records                                                 |
| 💾 Backup & Restore    | Create and restore local database backups                                |
| 📵 Offline Support     | Access inventory data without an internet connection                     |

## 🛠️ Tech Stack

| Technology         | Purpose                                |
| ------------------ | -------------------------------------- |
| Flutter            | Cross-platform application development |
| Dart               | Programming language                   |
| SQLite             | Local database management              |
| Provider           | State management                       |
| Material 3         | Modern user interface                  |
| Shared Preferences | Session and theme preferences          |
| bcrypt             | Password hashing                       |
| CSV                | Inventory data export                  |
| File Picker        | Backup file selection                  |
| Path Provider      | Local file management                  |

## 🏗️ Application Architecture

The application follows a layered architecture to maintain clean, organized, and manageable code.

```text
             USER INTERFACE
                    |
                    ▼
                 PROVIDER
                    |
                    ▼
                  SERVICE
                    |
                    ▼
                REPOSITORY
                    |
                    ▼
                  SQLITE
```

**Architecture Components:**

- **UI:** Screens and reusable interface components.
- **Provider:** Manages application state and user interactions.
- **Service:** Handles business logic and validation.
- **Repository:** Manages database queries and data operations.
- **SQLite:** Stores inventory and user information locally.

## 📂 Project Structure

```text
lib/
│
├── core/
│   ├── theme/
│   ├── constants/
│   └── validators/
│
├── data/
│   ├── database/
│   ├── models/
│   └── repositories/
│
├── providers/
│
├── screens/
│
├── services/
│
├── widgets/
│
└── main.dart

assets/
docs/
test/
android/
ios/
web/
```

## ⚙️ Installation & Setup

### 1. Clone the Repository

```bash
git clone https://github.com/Jawad-Abdullah/Smart-Inventory.git
```

### 2. Open Project Directory

```bash
cd Smart-Inventory
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Check Connected Devices

```bash
flutter devices
```

### 5. Run the Application

```bash
flutter run
```

## 📱 Build APK

Generate a release APK using:

```bash
flutter build apk --release
```

Find the generated APK at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## 🧪 Testing

Run application tests:

```bash
flutter test
```

Check code quality:

```bash
flutter analyze
```

## ⚠️ Important Notes

- Application data is stored locally on the device.
- There is no cloud synchronization or multi-device database sharing.
- Uninstalling the application or clearing its storage can delete local data.
- Create database backups before removing application data.
- Configure a private release signing key before production distribution.

## 🔮 Future Improvements

- Cloud database synchronization.
- Multi-device inventory management.
- Advanced inventory analytics.
- Barcode and QR code scanning.
- Automated low-stock notifications.
- PDF invoice generation.

## 👨‍💻 Developer

**Jawad Abdullah Khan**

Flutter Developer | Computer Science Student

GitHub: [@Jawad-Abdullah](https://github.com/Jawad-Abdullah)

---

\<p align="center">
&#x20; \<strong>Built with ❤️ using Flutter & Dart\</strong>
\</p>

\<p align="center">
&#x20; ⭐ If you find this project interesting, consider giving it a star!
\</p>
