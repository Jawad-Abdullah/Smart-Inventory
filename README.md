# Smart Inventory

An offline-first Flutter app that stores inventory data locally on the device.

## Run

Install Flutter and Android Studio, enable USB debugging (or start an Android
emulator), then run:

```shell
flutter pub get
flutter run
```

The local SQLite database is created on first launch. It seeds an administrator
account (`admin@inventory.com` / `Admin@123`) and four sample categories. The
password is stored as a bcrypt hash. This default password is for development
and should be changed when authentication is implemented.
