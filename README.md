# 📦 Smart Inventory Management System

\<p align="center">   \<b>A Smart, Offline-First Inventory Management Application Built with Flutter & Dart\</b> \</p>

\<p align="center">   Manage products, track stock, monitor inventory, and keep your business organized — all from one application. \</p>

\<p align="center">   ![Flutter]\([https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge\&logo=flutter\&logoColor=white))   ![Dart]\([https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge\&logo=dart\&logoColor=white))   ![SQLite]\([https://img.shields.io/badge/SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white](https://img.shields.io/badge/SQLite-003B57?style=for-the-badge\&logo=sqlite\&logoColor=white))   ![Provider]\([https://img.shields.io/badge/Provider-State%20Management-10B981?style=for-the-badge](https://img.shields.io/badge/Provider-State%20Management-10B981?style=for-the-badge)) \</p>

---

## 🌟 Overview

**Smart Inventory** is an offline-first inventory management mobile application developed using Flutter and Dart.

It helps businesses manage products, organize categories, monitor stock levels, track inventory transactions, and maintain inventory records.

The application uses SQLite for local database storage, allowing users to manage their inventory without requiring an internet connection or cloud server.

## ✨ Key Features

- 🔐 **Authentication System** – User registration and secure login.
- 👥 **Role Management** – Separate Admin and Staff roles.
- 📦 **Product Management** – Add, update, search, filter, and organize products.
- 🗂️ **Category Management** – Organize products into categories.
- 📊 **Smart Dashboard** – View inventory statistics, stock value, and recent activities.
- 📥 **Stock In** – Record incoming inventory with transaction reasons.
- 📤 **Stock Out** – Track outgoing inventory and stock changes.
- 📦 **Receive Inventory & Cycle Counts** – Record deliveries and confirm count variances through stock history.
- 📈 **Inventory Reports** – Review valuation by category and recent stock movers.
- 📜 **Stock History** – Maintain a history of inventory transactions.
- 🎨 **Emerald UI** – Inter-based styling, stock-health indicators, and live inventory insights.
- 👤 **User Management** – Manage users and update account passwords.
- 🌙 **Theme Customization** – Light, Dark, and System themes.
- 📄 **CSV Export** – Export inventory information.
- 💾 **Backup & Restore** – Backup and restore the local database.
- 📴 **Offline Support** – Manage inventory locally without internet access.

## 🛠️ Technology Stack

| Technology         | Purpose                        |
| ------------------ | ------------------------------ |
| Flutter            | Mobile application development |
| Dart               | Programming language           |
| SQLite             | Local database                 |
| Provider           | State management               |
| Inter              | Application typography         |
| Shared Preferences | Session and theme preferences  |
| Bcrypt             | Password hashing               |
| CSV                | Data export                    |
| Path Provider      | Local file management          |

## 🏗️ Application Architecture

The application follows a layered architecture to keep the code organized and maintainable.

```text
             User Interface
                   |
                Provider
                   |
                 Service
                   |
               Repository
                   |
                 SQLite
```

- **UI Layer:** Screens and reusable widgets.
- **Provider Layer:** Application state management.
- **Service Layer:** Business logic and validation.
- **Repository Layer:** Database queries and data operations.
- **Database Layer:** Local SQLite storage.

## 🗄️ Database Structure

The application uses SQLite with the following main tables:

| Table         | Description                          |
| ------------- | ------------------------------------ |
| Users         | User accounts and roles              |
| Categories    | Product categories                   |
| Products      | Product details and stock quantities |
| Stock History | Incoming and outgoing stock records  |

The database uses foreign keys to maintain relationships between records.

## 📁 Project Structure

```text
lib/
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
├── screens/
├── services/
├── widgets/
└── main.dart

assets/
test/
docs/
android/
```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- Android Emulator or Physical Android Device

### Installation

**1. Clone the repository**

```bash
git clone https://github.com/Jawad-Abdullah/Smart-Inventory.git
```

**2. Open the project**

```bash
cd Smart-Inventory
```

**3. Install dependencies**

```bash
flutter pub get
```

**4. Run the application**

```bash
flutter run
```

## 📱 Screenshots

Add screenshots of your application below to showcase its interface.

| Login Screen         | Dashboard                |
| -------------------- | ------------------------ |
| Add login screenshot | Add dashboard screenshot |

| Products                | Stock Management     |
| ----------------------- | -------------------- |
| Add products screenshot | Add stock screenshot |

| Categories                | Reports                |
| ------------------------- | ---------------------- |
| Add categories screenshot | Add reports screenshot |

## 🧪 Testing

Run the following commands to check the application:

```bash
flutter analyze
```

```bash
flutter test
```

## 🔒 Important Notes

- Inventory data and authentication are stored locally on the device.
- The application does not currently support cloud synchronization or multi-device sharing.
- Back up your database before uninstalling the application or clearing its storage.
- Configure a private release signing key before production distribution.
- Change the initial administrator password after the first login.

## 🔮 Future Improvements

- Cloud synchronization.
- Barcode and QR code scanning.
- Advanced inventory analytics.
- PDF invoice generation.
- Push notifications for low stock.
- Multi-warehouse management.

## 👨‍💻 Developer

**Jawad Abdullah Khan**

Flutter & Dart Developer | Computer Science Student

- GitHub: [@Jawad-Abdullah](https://github.com/Jawad-Abdullah)
- Project: [Smart Inventory Management System](https://github.com/Jawad-Abdullah/Smart-Inventory)

---

\<p align="center">
&#x20; ⭐ If you find this project interesting, consider giving it a star!
\</p>

\<p align="center">
&#x20; \<b>Built with ❤️ using Flutter & Dart\</b>
\</p>
